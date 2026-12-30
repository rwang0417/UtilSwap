-- UtilSwap: one click / one key to put on a gear set (riding, skinning, fishing, fire
-- resistance, a backup weapon...) and one click back to the gear you had on.
-- WoW 1.12 client (Turtle WoW and other vanilla servers), Lua 5.0.
--
-- Set up in game: /us config  (or /us help). Everything is stored per character.
--
--   /us <set>           toggle that set: off -> on; on -> back to combat gear
--   /us on <set>        put the set on (no toggling)
--   /us back            put the remembered combat gear back on
--   /us                 status: sets, what is remembered
--   /us new <set> | delete <set>
--   /us add <set> <item name | shift-clicked link | slot word like feet, hands, trinket2>
--   /us del <set> <same>
--   /us strip <set> [ranged] [main] [off]   a set that takes weapons off instead
--   /us icon <set> [item]   /us auto <set>|off   /us bar [reset]   /us reset
--
-- Safety rules:
--   * Armor and trinkets cannot be changed in combat on 1.12: the request is queued
--     and done as soon as combat ends (a newer request replaces the queued one).
--     Weapon-only sets swap in combat. In combat the server allows one weapon change
--     every 1.5 s, so several weapons go on one after another (ranged first for hunters).
--   * Swaps are bag slot <-> equipment slot exchanges, so full bags rarely matter.
--     Only a slot that was empty before needs a free bag slot on the way back.
--   * The original item is remembered per slot (SavedVariablesPerCharacter, with its
--     exact item string so the enchanted copy is found). It is only forgotten after
--     the game shows it equipped again. Pressing a set twice never overwrites the
--     remembered item with a utility item.
--   * For trinkets the slot whose trinket has no "Use:" effect is replaced, so an
--     on-use trinket does not get a 30 s equip cooldown.

UtilSwap = {}
local US = UtilSwap

local DEFAULT_FARM = { "skin", "ride" } -- "farm" = union of these sets unless the user defines farm

local SLOTS = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
  INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
  INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
  INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_TABARD = { 19 },
  -- weapons: one-hand items go to the main hand (a 2H weapon there is swapped straight
  -- into the bag slot the one-hander came from, so no free space is needed)
  INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_2HWEAPON = { 16 },
  INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
  INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
  INVTYPE_RELIC = { 18 }, -- librams, idols, totems
}
local SLOT_NAMES = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist",
  "Hands", "Finger1", "Finger2", "Trinket1", "Trinket2", "Back", "MainHand", "OffHand", "Ranged", "Tabard" }
local EMPTY = "empty"
local VERIFY_DELAY = 1.0

local DB
local pending        -- action queued for after combat
local checks         -- swaps waiting to be verified
local checkAt = 0
local frame = CreateFrame("Frame", "UtilSwapFrame")
local tip = CreateFrame("GameTooltip", "UtilSwapTip", nil, "GameTooltipTemplate")

-- status messages for swaps that worked or were queued: only with "/us messages on"
-- (the bar already shows the state). Problems are always printed.
local Info
local function Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffUtilSwap:|r " .. msg)
end
function Info(msg) if DB and DB.verbose then Print(msg) end end

-- "|cff...|Hitem:22715:1843:0:0|h[Name]|h|r" -> "item:22715:1843:0:0", 22715, "Name"
local function Parse(link)
  if not link then return nil end
  local _, _, istr = string.find(link, "(item:%d+:%d+:%d+:%d+)")
  local _, _, id = string.find(link, "item:(%d+)")
  local _, _, name = string.find(link, "%[(.+)%]")
  return istr, tonumber(id), name
end

local function lower(s) return s and string.lower(s) or "" end

local function SetItems(set)
  if DB.sets[set] then return DB.sets[set] end
  if set == "farm" then
    local all = {}
    for _, s in ipairs(DEFAULT_FARM) do
      for _, n in ipairs(DB.sets[s] or {}) do table.insert(all, n) end
    end
    return all
  end
  return nil
end

local function IsUtility(name)
  if not name then return false end
  -- items that used to be in a set still count, so a swap never remembers them as real gear
  if DB.retired and DB.retired[lower(name)] then return true end
  for _, list in pairs(DB.sets) do
    for _, n in ipairs(list) do
      if lower(n) == lower(name) then return true end
    end
  end
  return false
end

-- first unlocked bag slot holding an item; match is "name", "istr" or "id"
-- skip: optional table of "bag:slot" keys already taken this round (two copies of one
-- item, e.g. two identical one-hand weapons). An unlocked copy is preferred over a locked one.
local function FindInBags(how, value, skip)
  local lb, ls, ll
  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      local link = GetContainerItemLink(bag, slot)
      if link and not (skip and skip[bag .. ":" .. slot]) then
        local istr, id, name = Parse(link)
        local hit = (how == "name" and lower(name) == lower(value)) or
                    (how == "istr" and istr == value) or (how == "id" and id == value)
        if hit then
          local _, _, locked = GetContainerItemInfo(bag, slot)
          if not locked then return bag, slot, link, nil end
          if not lb then lb, ls, ll = bag, slot, link end
        end
      end
    end
  end
  if lb then return lb, ls, ll, 1 end
  return nil
end

local function CountInBags(name)
  local n = 0
  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      local _, _, nm = Parse(GetContainerItemLink(bag, slot))
      if nm and lower(nm) == lower(name) then n = n + 1 end
    end
  end
  return n
end

local function HasUseEffect(slot)
  tip:SetOwner(UIParent, "ANCHOR_NONE")
  tip:ClearLines()
  tip:SetInventoryItem("player", slot)
  for i = 1, tip:NumLines() do
    local fs = getglobal("UtilSwapTipTextLeft" .. i)
    local t = fs and fs:GetText()
    if t and string.find(t, "^Use:") then return true end
  end
  return false
end

-- which equipment slot an item from the bags should go into
local function TargetSlot(link, used)
  local _, id = Parse(link)
  local _, _, _, _, _, _, _, equipLoc = GetItemInfo(id)
  local slots = equipLoc and SLOTS[equipLoc]
  if not slots then return nil, equipLoc end
  if table.getn(slots) == 1 then
    if used[slots[1]] then return nil, "slot taken" end
    return slots[1]
  end
  -- two slot items: a slot that already holds this utility item wins, then one we
  -- already swapped earlier, then (trinkets) the one without a Use effect, else the second
  local a, b = slots[1], slots[2]
  -- one-hand weapons: main hand first, off hand only if this set already filled the main hand
  if equipLoc == "INVTYPE_WEAPON" then
    if not used[a] then return a end
    if not used[b] then return b end
    return nil, "slot taken"
  end
  for _, s in ipairs(slots) do
    if not used[s] and DB.saved[s] then return s end
  end
  local order = { b, a }
  if equipLoc == "INVTYPE_TRINKET" and HasUseEffect(b) and not HasUseEffect(a) then order = { a, b } end
  for _, s in ipairs(order) do
    if not used[s] then return s end
  end
  return nil
end

local function Busy()
  if checks and GetTime() < checkAt then
    Info("previous swap still in progress, press again in a moment.")
    return true
  end
  return false
end

-- weapons (main hand, off hand, ranged) may be swapped in combat on 1.12; armor may not
local WEAPON_SLOT = { [16] = true, [17] = true, [18] = true }

-- in combat every weapon put on starts a 1.5 s weapon-change cooldown on the server;
-- a second weapon sent before it ends is refused. Weapons then go on one per round.
local WEAPON_CD = 1.8 -- 1.5 s plus latency margin
local weaponNext = 0
local function WeaponReady() return not UnitAffectingCombat("player") or GetTime() >= weaponNext end
local function WeaponUsed(slot)
  if WEAPON_SLOT[slot] and UnitAffectingCombat("player") then weaponNext = GetTime() + WEAPON_CD end
end
local followBack     -- Back() has more weapons to put on after the cooldown
local followTries = 0

local function select2(a, b) return b end

local function ItemLinkByName(name)
  local bag, bslot, link = FindInBags("name", name)
  if link then return link end
  for s = 1, 19 do
    local l = GetInventoryItemLink("player", s)
    local _, _, n = Parse(l)
    if n and lower(n) == lower(name) then return l end
  end
  return nil
end

-- true if every owned item of the set goes into a weapon slot
function US.WeaponOnly(set)
  local items = SetItems(set)
  if not items then return false end
  local any = false
  for _, name in ipairs(items) do
    local link = ItemLinkByName(name)
    if link then
      local _, id = Parse(link)
      local _, _, _, _, _, _, _, loc = GetItemInfo(id)
      local slots = loc and SLOTS[loc]
      if not slots or not WEAPON_SLOT[slots[1]] then return false end
      any = true
    end
  end
  return any
end

local function CanSwapNow(action, weaponsOk)
  if UnitIsDeadOrGhost("player") then
    Print("cannot change gear while dead.")
    return false
  end
  if UnitAffectingCombat("player") and not weaponsOk then
    if pending ~= action then Info("in combat: will do '" .. action .. "' as soon as combat ends.") end
    pending = action
    return false
  end
  if CursorHasItem() then
    Print("you are holding an item on the cursor; put it down and press again.")
    return false
  end
  return not Busy()
end

-- "Binds when equipped" items of our sets: the game asks to confirm binding the first
-- time they are put on. They are in a set because you want to wear them, so the
-- confirmation for exactly that slot is accepted automatically (see EQUIP_BIND_CONFIRM).
local bindOK = {}

local function IsBoE(bag, bslot)
  tip:SetOwner(UIParent, "ANCHOR_NONE")
  tip:ClearLines()
  tip:SetBagItem(bag, bslot)
  for i = 1, tip:NumLines() do
    local fs = getglobal("UtilSwapTipTextLeft" .. i)
    local t = fs and fs:GetText()
    if t == "Binds when equipped" then return true end
  end
  return false
end

local function Swap(bag, bslot, slot)
  local boe = IsBoE(bag, bslot)
  if boe then bindOK[slot] = GetTime() + 5 end
  PickupContainerItem(bag, bslot)
  PickupInventoryItem(slot)
  WeaponUsed(slot)
  -- for a BoE item the cursor may still hold it until the bind is confirmed: keep it
  if CursorHasItem() and not boe then ClearCursor() end
  return boe
end
local deferSet -- set to finish after a bind confirmation (one unbound item per round)

local Restore

local quietNext = false -- automatic swaps: report only failures

local function StartChecks(list)
  list.quiet = quietNext
  quietNext = false
  local follow = followBack or deferSet
  if table.getn(list) == 0 and not follow then return end
  checks = list
  checkAt = GetTime() + VERIFY_DELAY
  -- a follow-up round with weapons waits for the weapon-change cooldown
  if follow and weaponNext > checkAt and UnitAffectingCombat("player") then checkAt = weaponNext end
  frame:Show()
end

function US.Equip(set)
  if DB.strip and DB.strip[set] then US.Strip(set) return end
  local items = SetItems(set)
  if items and table.getn(items) == 0 and set ~= "farm" then
    Print("set '" .. set .. "' has no items yet: add some with /us config.")
    return
  end
  if not items or table.getn(items) == 0 then
    Print("no set '" .. tostring(set) .. "'. Sets: " .. US.SetList() .. ". /us config to make one.")
    return
  end
  local inCombat = UnitAffectingCombat("player")
  if not CanSwapNow("on " .. set, US.WeaponOnly(set)) then return end
  pending = nil
  local used, list, done, missing, found = {}, {}, 0, {}, false
  local boeDone, deferred = false, false
  local taken = {} -- bag slots already used this round
  -- items with one possible slot first, so e.g. a main-hand-only dagger is placed
  -- before a one-hand dagger that can also go to the off hand
  local ordered, later = {}, {}
  for _, name in ipairs(items) do
    local link = ItemLinkByName(name)
    local loc = link and ({ GetItemInfo((select2(Parse(link)))) })[8]
    if loc and SLOTS[loc] and table.getn(SLOTS[loc]) == 2 then table.insert(later, name)
    else table.insert(ordered, name) end
  end
  for _, name in ipairs(later) do table.insert(ordered, name) end

  -- a two-hander of this set needs an empty off hand
  local offDone = false
  for _, name in ipairs(ordered) do
    local link = ItemLinkByName(name)
    local loc = link and ({ GetItemInfo((select2(Parse(link)))) })[8]
    local c17 = GetInventoryItemLink("player", 17)
    if loc == "INVTYPE_2HWEAPON" and c17 then
      -- the off hand must be empty for a two-hander: put whatever is there in the bags.
      -- A real off-hand weapon is remembered; another set's item keeps the old memory.
      local i17, id17, n17 = Parse(c17)
      local hadSaved = DB.saved[17]
      if not IsUtility(n17) then
        DB.saved[17] = { istr = i17, id = id17, name = n17 }
      elseif not DB.saved[17] then
        DB.saved[17] = EMPTY
      end
      PickupInventoryItem(17)
      local placed = false
      for bag = 0, 4 do
        for bs = 1, GetContainerNumSlots(bag) do
          if not placed and not GetContainerItemLink(bag, bs) and CursorHasItem() then
            PickupContainerItem(bag, bs)
            if not CursorHasItem() then placed = true taken[bag .. ":" .. bs] = true end
          end
        end
      end
      if CursorHasItem() then ClearCursor() end
      if placed then
        table.insert(list, { kind = "off", slot = 17, name = n17 })
      else
        DB.saved[17] = hadSaved
        Print("no free bag slot for " .. n17 .. "; the two-hander cannot go on.")
      end
      offDone = true
      break
    end
  end

  -- a one-hand item of this set sits in the main hand that a main-hand-only item of
  -- this set needs (e.g. after the set changed): move it to the off hand first, and
  -- finish the set in the next round
  local inSet = {}
  for _, n in ipairs(items) do inSet[lower(n)] = true end
  for _, name in ipairs(ordered) do
    local link = ItemLinkByName(name)
    local loc = link and ({ GetItemInfo((select2(Parse(link)))) })[8]
    if loc == "INVTYPE_WEAPONMAINHAND" or loc == "INVTYPE_2HWEAPON" then
      local _, _, n16 = Parse(GetInventoryItemLink("player", 16))
      local l16 = GetInventoryItemLink("player", 16)
      local loc16 = l16 and ({ GetItemInfo((select2(Parse(l16)))) })[8]
      if n16 and lower(n16) ~= lower(name) and inSet[lower(n16)] and loc16 == "INVTYPE_WEAPON"
         and loc == "INVTYPE_WEAPONMAINHAND" then
        local c17 = GetInventoryItemLink("player", 17)
        local i17, id17, n17 = Parse(c17)
        if c17 and not IsUtility(n17) then DB.saved[17] = { istr = i17, id = id17, name = n17 }
        elseif not c17 and not DB.saved[17] then DB.saved[17] = EMPTY end
        PickupInventoryItem(16)
        PickupInventoryItem(17)
        WeaponUsed(17)
        if CursorHasItem() then ClearCursor() end
        deferSet = set
        DB.state = set
        StartChecks({ { kind = "equip", slot = 17, name = n16 } })
        return
      end
      break
    end
  end
  for _, name in ipairs(ordered) do
    -- already worn?
    local worn
    for s = 1, 19 do
      local _, _, n = Parse(GetInventoryItemLink("player", s))
      if n and lower(n) == lower(name) and not used[s] then worn = s break end
    end
    if worn then
      used[worn] = true
      found = true
    else
      local bag, bslot, link, locked = FindInBags("name", name, taken)
      if not bag then
        table.insert(missing, name)
      elseif locked then
        found = true
        Print(name .. " is locked (trade/mail/moving); try again.")
      else
        local slot, loc = TargetSlot(link, used)
        if not slot and loc == "slot taken" then
          Print(name .. ": another item of this set already went into that slot; skipped.")
        elseif not slot then
          Print(name .. ": cannot swap this kind of item (" .. tostring(loc) .. ").")
        elseif WEAPON_SLOT[slot] and not WeaponReady() then
          -- weapon-change cooldown in combat: this one goes on next round
          used[slot] = true
          found = true
          deferred = true
        elseif boeDone and IsBoE(bag, bslot) then
          -- the game shows one bind confirmation at a time: do this one next round
          used[slot] = true
          found = true
          deferred = true
        else
          used[slot] = true
          found = true
          local cur = GetInventoryItemLink("player", slot)
          local cistr, cid, cname = Parse(cur)
          if cur and not IsUtility(cname) then
            -- remember the real gear; never overwrite it with a utility item
            DB.saved[slot] = { istr = cistr, id = cid, name = cname }
          elseif not cur and not DB.saved[slot] then
            DB.saved[slot] = EMPTY -- (an empty slot never replaces a remembered item)
          end
          taken[bag .. ":" .. bslot] = true
          if Swap(bag, bslot, slot) then boeDone = true end
          table.insert(list, { kind = "equip", slot = slot, name = name })
          done = done + 1
        end
      end
    end
  end
  -- a set may list items only some characters own: only complain if none was found
  if not found and table.getn(missing) > 0 then
    Print(table.concat(missing, ", ") .. ": not in your bags or equipped (bank?).")
  end
  -- utility items of another set in slots this set does not use: put the real gear back
  if offDone then used[17] = true end
  local restored, _, more = Restore(list, used, inCombat)
  if more then deferred = true end
  if done == 0 and not restored then
    local any = false
    for _ in pairs(used) do any = true end
    if any then Info("'" .. set .. "' gear is already on.") end
  end
  if next(used) then DB.state = set end
  deferSet = deferred and set or nil
  StartChecks(list)
end

local function FreeBagSlot()
  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      if not GetContainerItemLink(bag, slot) then return bag, slot end
    end
  end
  return nil
end

-- put remembered gear back in every remembered slot except those in keep
function Restore(list, keep, weaponsOnly)
  local any, left, more = false, false, false
  -- off hand first: a two-hander cannot go back while an off-hand item is still worn
  local slots = {}
  for slot in pairs(DB.saved) do table.insert(slots, slot) end
  -- ...but if a two-hander is worn now, the main hand must go back before the off hand
  local l16 = GetInventoryItemLink("player", 16)
  local twoNow = l16 and ({ GetItemInfo((select2(Parse(l16)))) })[8] == "INVTYPE_2HWEAPON"
  local first = twoNow and 16 or 17
  -- main hand empty (weapons taken off): main hand first, unless a two-hander goes there
  local s16 = DB.saved[16]
  if not l16 and type(s16) == "table" and ({ GetItemInfo(s16.id) })[8] ~= "INVTYPE_2HWEAPON" then first = 16 end
  -- hunters: in combat the ranged weapon matters most, so it goes back first
  local _, class = UnitClass("player")
  local hunter = class == "HUNTER"
  table.sort(slots, function(x, y)
    if hunter and x == 18 then return y ~= 18 end
    if hunter and y == 18 then return false end
    if x == first then return y ~= first end
    if y == first then return false end
    return x < y
  end)
  for _, slot in ipairs(slots) do
   local orig = DB.saved[slot]
   if weaponsOnly and not WEAPON_SLOT[slot] then
    left = true
   elseif not (keep and keep[slot]) then
    any = true
    local cur = GetInventoryItemLink("player", slot)
    local cistr, cid, cname = Parse(cur)
    if orig == EMPTY then
      if not cur then
        DB.saved[slot] = nil
      elseif not IsUtility(cname) then
        DB.saved[slot] = nil -- user put something else there; leave it
      else
        -- put the utility item into a free bag slot (bags may hold it or not: try each)
        PickupInventoryItem(slot)
        local placed = false
        for bag = 0, 4 do
          for bs = 1, GetContainerNumSlots(bag) do
            if not placed and not GetContainerItemLink(bag, bs) and CursorHasItem() then
              PickupContainerItem(bag, bs)
              if not CursorHasItem() then placed = true end
            end
          end
        end
        if CursorHasItem() then ClearCursor() end
        if placed then
          table.insert(list, { kind = "back", slot = slot, empty = true, name = cname })
        else
          Print("no free bag slot to take off " .. cname .. ".")
        end
      end
    elseif cid == orig.id and (cistr == orig.istr or not FindInBags("istr", orig.istr)) then
      DB.saved[slot] = nil -- already wearing it
    else
      local bag, bslot, _, locked = FindInBags("istr", orig.istr)
      if not bag then bag, bslot, _, locked = FindInBags("id", orig.id) end
      if not bag then
        Print(orig.name .. " (" .. SLOT_NAMES[slot] .. ") is not in your bags (bank? sold?). Will try again next time; /us reset to forget it.")
      elseif locked then
        Print(orig.name .. " is locked; try again.")
      elseif WEAPON_SLOT[slot] and not WeaponReady() then
        more = true -- weapon-change cooldown in combat: next round
      else
        Swap(bag, bslot, slot)
        table.insert(list, { kind = "back", slot = slot, id = orig.id, name = orig.name })
      end
    end
   end
  end
  return any, left, more
end

function US.Back()
  local inCombat = UnitAffectingCombat("player")
  if not CanSwapNow("back", true) then return end
  pending = nil
  local list = {}
  local any, left, more = Restore(list, nil, inCombat)
  followBack = more or nil
  if left then
    -- weapons are back now; armor and trinkets have to wait for the end of combat
    if table.getn(list) > 0 then
      Info("in combat: weapons back now, the rest as soon as combat ends.")
    else
      Info("in combat: gear goes back as soon as combat ends.")
    end
    pending = "back"
  elseif not any then
    Info("nothing to swap back; your combat gear is on.")
  end
  if not left and not more then DB.state, DB.prev = nil, nil end
  StartChecks(list)
end

function US.Active()
  for _ in pairs(DB.saved) do return true end
  return false
end

-- a set is on when every item of it that you own is worn (and at least one is)
function US.IsOn(set)
  if DB.strip and DB.strip[set] then return US.StripIsOn(set) end
  local items = SetItems(set)
  if not items then return false end
  -- count copies: a set may list the same item twice (dual wield)
  local worn, need = {}, {}
  for s = 1, 19 do
    local _, _, n = Parse(GetInventoryItemLink("player", s))
    if n then worn[lower(n)] = (worn[lower(n)] or 0) + 1 end
  end
  for _, name in ipairs(items) do need[lower(name)] = (need[lower(name)] or 0) + 1 end
  local anyWorn = false
  for key, cnt in pairs(need) do
    local w = worn[key] or 0
    if w > 0 then anyWorn = true end
    if w < cnt and CountInBags(key) > 0 then return false end
  end
  return anyWorn
end

-- "strip" sets take weapons off instead of putting items on (Nefarian's hunter call
-- breaks the equipped ranged weapon; an empty slot has nothing to break).
-- DB.strip[set] = list of slots, most important first (ranged, main hand, off hand).
local STRIP_ICON = "Interface\\Icons\\Ability_Warrior_Disarm"

-- a bag that takes any item (not a quiver, ammo pouch, soul/herb/enchanting bag)
local function NormalBag(bag)
  if bag == 0 or not ContainerIDToInventoryID then return true end
  local link = GetInventoryItemLink("player", ContainerIDToInventoryID(bag))
  if not link then return true end
  local _, id = Parse(link)
  local _, _, _, _, itype, stype = GetItemInfo(id)
  if not itype then return true end
  return itype ~= "Quiver" and (not stype or stype == "Bag")
end

function US.FreeNormalSlots()
  local free = {}
  for bag = 0, 4 do
    if NormalBag(bag) then
      for slot = 1, GetContainerNumSlots(bag) do
        if not GetContainerItemLink(bag, slot) then table.insert(free, { bag, slot }) end
      end
    end
  end
  return free
end

function US.StripIsOn(set)
  if DB.state and DB.state ~= set then return false end
  for _, slot in ipairs(DB.strip[set]) do
    if DB.saved[slot] and not GetInventoryItemLink("player", slot) then return true end
  end
  return false
end

function US.Strip(set)
  if not CanSwapNow(set, true) then return end
  pending = nil
  local free = US.FreeNormalSlots()
  local list, off, skipped, fi = {}, {}, {}, 1
  for _, slot in ipairs(DB.strip[set]) do
    local cur = GetInventoryItemLink("player", slot)
    if cur then
      local cistr, cid, cname = Parse(cur)
      local f = free[fi]
      if not f then
        table.insert(skipped, cname)
      else
        local had = DB.saved[slot]
        if not IsUtility(cname) then
          DB.saved[slot] = { istr = cistr, id = cid, name = cname }
        elseif not had then
          DB.saved[slot] = EMPTY
        end
        PickupInventoryItem(slot)
        if CursorHasItem() then PickupContainerItem(f[1], f[2]) end
        if CursorHasItem() then
          ClearCursor()
          DB.saved[slot] = had
          table.insert(skipped, cname)
        else
          fi = fi + 1
          table.insert(list, { kind = "off", slot = slot, name = cname })
          table.insert(off, cname)
        end
      end
    end
  end
  if table.getn(off) > 0 then
    DB.state = set
    Info("weapons off: " .. table.concat(off, ", ") .. ". Press again to put them back.")
  end
  if table.getn(skipped) > 0 then
    Print("|cffff6666bags full:|r " .. table.concat(skipped, ", ") .. " stayed on. Free " ..
      table.getn(skipped) .. " more bag slot(s) (not the quiver).")
  elseif table.getn(off) == 0 then
    Print("no weapons on to take off.")
  end
  StartChecks(list)
end

-- key for one set: off -> on (remembering the state you came from);
-- on -> back to that earlier state (another set, or combat gear)
function US.ToggleSet(set)
  if DB.strip and DB.strip[set] then
    if US.IsOn(set) then US.Back() else US.Strip(set) end
    return
  end
  if not SetItems(set) then US.Equip(set) return end
  if UnitAffectingCombat("player") and not US.WeaponOnly(set) then
    if pending ~= set then Info("in combat: will toggle '" .. set .. "' as soon as combat ends.") end
    pending = set
    return
  end
  if US.IsOn(set) then
    local prev = DB.prev
    DB.prev = nil
    -- turning any set off always goes straight back to combat gear
    US.Back()
  else
    if Busy() then return end
    if DB.state ~= set and DB.state and US.IsOn(DB.state) then DB.prev = DB.state else DB.prev = nil end
    US.Equip(set)
  end
end

function US.Toggle(set)
  if US.Active() then US.Back() else US.Equip(set or "farm") end
end

function US.SetList()
  local names = US.SetNames and US.SetNames() or {}
  if table.getn(names) == 0 then return "(none yet)" end
  return table.concat(names, ", ")
end

local VerifyList
local function Verify()
  if US.BarDirty then US.BarDirty() end
  local list = checks
  checks = nil
  frame:Hide()
  local d, b = deferSet, followBack
  deferSet, followBack = nil, nil
  if list then VerifyList(list) end -- may ask for one more round (weapon refused in combat)
  d, b = d or deferSet, b or followBack
  deferSet, followBack = nil, nil
  -- finish the set after the previous bind / weapon cooldown went through
  if (d or b) and followTries < 6 then
    followTries = followTries + 1
    if d then US.Equip(d) else US.Back() end
  else
    followTries = 0
  end
end

function VerifyList(list)
  local ok, bad = {}, {}
  for _, c in ipairs(list) do
    local cur = GetInventoryItemLink("player", c.slot)
    local _, cid, cname = Parse(cur)
    local good
    if c.kind == "equip" then
      good = cname and lower(cname) == lower(c.name)
    elseif c.kind == "off" then
      good = not cur
    elseif c.empty then
      good = not cur
      if good then DB.saved[c.slot] = nil end
    else
      good = cid == c.id
      if good then DB.saved[c.slot] = nil end
    end
    if good then table.insert(ok, c.name)
    elseif WEAPON_SLOT[c.slot] and c.kind ~= "off" and UnitAffectingCombat("player") and followTries < 6 then
      -- probably refused by the weapon-change cooldown: try again next round
      weaponNext = GetTime() + WEAPON_CD
      if c.kind == "equip" then deferSet = deferSet or DB.state else followBack = true end
    else table.insert(bad, c.name) end
  end
  local on, back = {}, {}
  for _, c in ipairs(list) do
    for _, n in ipairs(ok) do
      if n == c.name and c.kind ~= "off" then table.insert(c.kind == "equip" and on or back, n) break end
    end
  end
  if not list.quiet then
    if table.getn(on) > 0 then Info("on: " .. table.concat(on, ", ")) end
    if table.getn(back) > 0 then Info("back on: " .. table.concat(back, ", ")) end
  end
  if table.getn(bad) > 0 then
    Print("|cffff6666did not swap:|r " .. table.concat(bad, ", ") ..
      ". If a 'bind this item' popup appeared, accept it and press again.")
  end
end

-- manual press (button, key, macro): takes over from the automatic riding swap
function UtilSwap_Run(action)
  if not DB then return end
  if US.AutoCancel then US.AutoCancel() end
  US.RunAction(action)
end

function US.RunAction(action)
  local _, _, onset = string.find(action, "^on (.+)$")
  if onset then US.Equip(onset)
  elseif action == "back" then US.Back()
  elseif action == "toggle" then US.Toggle("farm")
  else US.ToggleSet(action) end
  if US.BarDirty then US.BarDirty() end
end

local SLOT_ALIASES = { hands = 10, gloves = 10, feet = 8, boots = 8, trinket1 = 13, trinket2 = 14,
  ring1 = 11, ring2 = 12, finger1 = 11, finger2 = 12, back = 15, cloak = 15, neck = 2, head = 1,
  shoulder = 3, chest = 5, waist = 6, belt = 6, legs = 7, wrist = 9, shirt = 4, tabard = 19,
  mainhand = 16, weapon = 16, offhand = 17, ranged = 18 }
local function SlotIndex(word)
  return SLOT_ALIASES[lower(word)]
end

local function Status()
  Print("sets: " .. US.SetList() .. "   (/us config to edit)")
  for k, list in pairs(DB.sets) do
    if not DB.strip[k] then Print("  " .. k .. ": " .. (table.getn(list) > 0 and table.concat(list, ", ") or "(no items)")) end
  end
  for k, slots in pairs(DB.strip or {}) do
    local n = {}
    for _, sl in ipairs(slots) do table.insert(n, SLOT_NAMES[sl]) end
    Print("  " .. k .. ": takes off " .. table.concat(n, ", ") .. " (" .. table.getn(US.FreeNormalSlots()) .. " free bag slots)")
  end
  local any = false
  for slot, orig in pairs(DB.saved) do
    any = true
    Print("  remembered " .. SLOT_NAMES[slot] .. ": " .. (orig == EMPTY and "(empty)" or orig.name))
  end
  if not any then Print("  wearing combat gear (nothing remembered).") end
  if pending then Print("  queued after combat: " .. pending) end
end

-- ===== editing sets (used by the slash commands and the /us config window) =====
local RESERVED = { back = 1, toggle = 1, on = 1, add = 1, del = 1, icon = 1, bar = 1, auto = 1,
  reset = 1, config = 1, messages = 1, options = 1, help = 1, new = 1, delete = 1, strip = 1, farm = 1 }

function US.Print(msg) Print(msg) end
function US.DB() return DB end
US.SLOT_NAMES = SLOT_NAMES

-- all set names in bar order: DB.order first, then ride, skin, nef, then a-z
function US.SetNames()
  local seen, out = {}, {}
  local function add(k)
    if k and not seen[k] and (DB.sets[k] or DB.strip[k]) then seen[k] = true table.insert(out, k) end
  end
  for _, k in ipairs(DB.order) do add(k) end
  for _, k in ipairs({ "ride", "skin", "nef" }) do add(k) end
  local rest = {}
  for k in pairs(DB.sets) do if not seen[k] then table.insert(rest, k) end end
  for k in pairs(DB.strip) do if not seen[k] and not DB.sets[k] then table.insert(rest, k) end end
  table.sort(rest)
  for _, k in ipairs(rest) do add(k) end
  return out
end

local function Changed() if US.BarRebuild then US.BarRebuild() end if US.ConfigRefresh then US.ConfigRefresh() end end
US.Changed = Changed

-- set names are one lowercase word (used in /us <set> and macros)
function US.CleanName(name)
  name = lower(name or "")
  name = string.gsub(name, "[^%w_%-]", "")
  if name == "" then return nil, "a set name needs letters or numbers (one word, e.g. fishing)." end
  if RESERVED[name] then return nil, "'" .. name .. "' is a command word; pick another name." end
  if string.len(name) > 16 then return nil, "set name too long (max 16 letters)." end
  return name
end

function US.NewSet(name, strip)
  local n, err = US.CleanName(name)
  if not n then Print(err) return nil end
  if DB.sets[n] or DB.strip[n] then Print("set '" .. n .. "' already exists.") return n end
  if strip then DB.strip[n] = { 18, 16, 17 } else DB.sets[n] = {} end
  table.insert(DB.order, n)
  Print("new set '" .. n .. "'." .. (strip and " It takes your weapons off." or " Add items with /us config or /us add " .. n .. " <item>."))
  Changed()
  return n
end

function US.DeleteSet(set)
  if not (DB.sets[set] or DB.strip[set]) then Print("no set '" .. tostring(set) .. "'.") return end
  if US.IsOn(set) then Print("'" .. set .. "' is on: going back to combat gear first.") US.Back() end
  DB.sets[set], DB.strip[set], DB.icons[set] = nil, nil, nil
  for i = table.getn(DB.order), 1, -1 do if DB.order[i] == set then table.remove(DB.order, i) end end
  if DB.autoSet == set then DB.autoSet = nil end
  if DB.state == set then DB.state = nil end
  Print("deleted set '" .. set .. "'. Remembered combat gear is kept.")
  Changed()
end

-- text: item name, shift-clicked link, or a slot word meaning "what I wear there now"
function US.ResolveItem(text)
  text = text or ""
  text = string.gsub(text, "^%s+", "")
  text = string.gsub(text, "%s+$", "")
  local _, _, lname = Parse(text)
  if lname then return lname end
  local sidx = SlotIndex(text)
  if sidx then
    local _, _, wname = Parse(GetInventoryItemLink("player", sidx))
    if not wname then return nil, "nothing equipped in " .. SLOT_NAMES[sidx] .. "." end
    return wname
  end
  if text == "" then return nil, "no item given." end
  return text
end

function US.AddItem(set, text, allowDouble)
  local item, err = US.ResolveItem(text)
  if not item then Print(err) return end
  if DB.strip[set] then Print("'" .. set .. "' takes weapons off; it has no items.") return end
  if not DB.sets[set] then
    local n = US.NewSet(set)
    if not n then return end
    set = n
  end
  local count = 0
  for _, n in ipairs(DB.sets[set]) do if lower(n) == lower(item) then count = count + 1 end end
  -- the same item twice is allowed when you own two (e.g. two one-hand weapons)
  local owned = CountInBags(item)
  for sl = 1, 19 do
    local _, _, wn = Parse(GetInventoryItemLink("player", sl))
    if wn and lower(wn) == lower(item) then owned = owned + 1 end
  end
  if count > 0 and not (allowDouble and count == 1 and owned >= 2) then
    Print(item .. " is already in " .. set .. ".")
    return
  end
  local link = ItemLinkByName(item)
  if link then
    local _, id = Parse(link)
    local iname, _, _, _, _, _, _, loc = GetItemInfo(id)
    if iname and not SLOTS[loc or ""] then Print(item .. " cannot be worn; not added.") return end
  end
  table.insert(DB.sets[set], item)
  if DB.retired then DB.retired[lower(item)] = nil end
  Print("added " .. item .. " to " .. set .. "." .. (link and "" or " (not in your bags right now; check the spelling)"))
  Changed()
  return true
end

function US.DelItem(set, text)
  local list = DB.sets[set]
  if not list then Print("no set '" .. tostring(set) .. "'.") return end
  local item = tonumber(text) and list[tonumber(text)] or US.ResolveItem(text)
  if not item then return end
  local removed = false
  for i = table.getn(list), 1, -1 do
    if not removed and lower(list[i]) == lower(item) then table.remove(list, i) removed = true end
  end
  if removed then
    -- still worn as utility gear (combat item remembered for that slot): keep treating it
    -- as utility so it is never remembered as combat gear; otherwise it is normal gear again
    local wornAsUtility = false
    for sl = 1, 19 do
      local _, _, wn = Parse(GetInventoryItemLink("player", sl))
      if wn and lower(wn) == lower(item) and DB.saved[sl] then wornAsUtility = true end
    end
    if wornAsUtility then DB.retired[lower(item)] = true else DB.retired[lower(item)] = nil end
    Print("removed " .. item .. " from " .. set .. ".")
  else
    Print(item .. " is not in " .. set .. ".")
  end
  Changed()
end

-- slots: list like { 18, 16, 17 }; nil turns a strip set back into a normal item set
function US.SetStrip(set, slots)
  if slots and table.getn(slots) > 0 then
    DB.strip[set] = slots
  else
    DB.strip[set] = nil
    if not DB.sets[set] then DB.sets[set] = {} end
  end
  Changed()
end

function US.AutoSet() return DB.autoSet or "ride" end
function US.SetAuto(set)
  if set then DB.auto, DB.autoSet = true, set
  else DB.auto = false end
  Print(set and ("'" .. set .. "' goes on when you mount and off when you dismount.") or "automatic riding gear off.")
  Changed()
end

function US.SetIconItem(set, item)
  DB.icons[set] = (item and item ~= "") and item or nil
  Changed()
end

local function Help()
  Print("|cffffff00/us config|r opens the settings window. Bar: left click = set on/off, right click = combat gear, Alt+drag = move.")
  Print("/us <set>  /us back  /us new <set>  /us add <set> <item|link|slot>  /us del <set> <item>")
  Print("/us strip <set> [ranged] [main] [off]  /us auto <set>|off  /us icon <set> [item]  /us bar [reset]  /us messages on|off  /us reset")
end

SLASH_UTILSWAP1 = "/us"
SLASH_UTILSWAP2 = "/utilswap"
SlashCmdList["UTILSWAP"] = function(msg)
  if not DB then return end
  msg = msg or ""
  local _, _, cmd, rest = string.find(msg, "^%s*(%S*)%s*(.-)%s*$")
  cmd = lower(cmd)
  if cmd == "" then Status()
  elseif cmd == "help" then Help()
  elseif cmd == "config" or cmd == "options" then
    if US.ConfigToggle then US.ConfigToggle() else Print("settings window not loaded.") end
  elseif cmd == "back" then US.Back()
  elseif cmd == "toggle" then US.Toggle(rest ~= "" and lower(rest) or "farm")
  elseif cmd == "bar" then US.BarCommand(rest)
  elseif cmd == "auto" then
    local r = lower(rest)
    if r == "off" then US.SetAuto(nil)
    elseif r == "on" or r == "" then US.SetAuto(US.AutoSet())
    elseif DB.sets[r] then US.SetAuto(r)
    else Print("usage: /us auto <set> | off   (now: " .. (DB.auto and US.AutoSet() or "off") .. ")") end
  elseif cmd == "icon" then
    local _, _, set, item = string.find(rest, "^(%S+)%s*(.-)$")
    if not set then Print("usage: /us icon <set> <item name or shift-click link>  (no item = first item of the set)") return end
    set = lower(set)
    local _, _, lname = Parse(item)
    if lname then item = lname end
    US.SetIconItem(set, item)
    Print("icon for " .. set .. ": " .. (DB.icons[set] or "first item of the set") .. ".")
  elseif cmd == "reset" then DB.saved = {} pending = nil Print("forgot remembered gear.")
  elseif cmd == "messages" then
    local r = lower(rest)
    if r == "on" then DB.verbose = true elseif r == "off" then DB.verbose = nil else DB.verbose = not DB.verbose or nil end
    Print("chat message for every swap: " .. (DB.verbose and "on" or "off (problems are still shown)") .. ".")
    if US.ConfigRefresh then US.ConfigRefresh() end
  elseif cmd == "new" then US.NewSet(rest)
  elseif cmd == "delete" then US.DeleteSet(lower(rest))
  elseif cmd == "strip" then
    local _, _, set, words = string.find(rest, "^(%S+)%s*(.-)$")
    if not set then Print("usage: /us strip <set> [ranged] [main] [off]  (default: all three)") return end
    set = lower(set)
    local slots = {}
    for w in string.gfind(lower(words), "%S+") do
      if w == "ranged" then table.insert(slots, 18)
      elseif w == "main" or w == "mainhand" then table.insert(slots, 16)
      elseif w == "off" or w == "offhand" then table.insert(slots, 17) end
    end
    if table.getn(slots) == 0 then slots = { 18, 16, 17 } end
    if not (DB.sets[set] or DB.strip[set]) then
      if not US.NewSet(set, true) then return end
      set = US.CleanName(set)
    end
    US.SetStrip(set, slots)
    Print("'" .. set .. "' takes off your weapons; press it again to put them back.")
  elseif cmd == "add" or cmd == "del" then
    local _, _, set, item = string.find(rest, "^(%S+)%s+(.+)$")
    if not set then Print("usage: /us " .. cmd .. " <set> <item name, shift-click link, or slot: hands feet trinket1 trinket2 ...>") return end
    set = lower(set)
    if cmd == "add" then US.AddItem(set, item, true) else US.DelItem(set, item) end
  elseif cmd == "on" then US.Equip(rest ~= "" and lower(rest) or "farm")
  else US.ToggleSet(cmd) end
  if US.BarDirty then US.BarDirty() end
end

frame:Hide()
frame:SetScript("OnUpdate", function()
  if checks and GetTime() >= checkAt then Verify() end
end)
frame:RegisterEvent("VARIABLES_LOADED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("EQUIP_BIND_CONFIRM")
frame:RegisterEvent("AUTOEQUIP_BIND_CONFIRM")
frame:SetScript("OnEvent", function()
  if event == "VARIABLES_LOADED" then
    local fresh = type(UtilSwapDB) ~= "table"
    if fresh then UtilSwapDB = {} end
    DB = UtilSwapDB
    if type(DB.sets) ~= "table" then DB.sets = {} end
    if type(DB.saved) ~= "table" then DB.saved = {} end
    if type(DB.strip) ~= "table" then DB.strip = {} end
    if type(DB.icons) ~= "table" then DB.icons = {} end
    if type(DB.retired) ~= "table" then DB.retired = {} end
    if type(DB.order) ~= "table" then DB.order = {} end
    -- new characters: nothing goes on by itself until a set is ticked "on mount"
    if DB.auto == nil then DB.auto = not fresh end
    if fresh or (next(DB.sets) == nil and next(DB.strip) == nil) then
      Print("type |cffffff00/us config|r to make your first gear set.")
    end
    US.BarInit()
  elseif event == "EQUIP_BIND_CONFIRM" or event == "AUTOEQUIP_BIND_CONFIRM" then
    local slot = tonumber(arg1)
    if slot and bindOK[slot] and GetTime() <= bindOK[slot] then
      bindOK[slot] = nil
      if event == "EQUIP_BIND_CONFIRM" then
        EquipPendingItem(slot)
        StaticPopup_Hide("EQUIP_BIND")
      else
        EquipPendingItem(slot)
        StaticPopup_Hide("AUTOEQUIP_BIND")
      end
      if checks then checkAt = GetTime() + VERIFY_DELAY end
    end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if pending then
      local a = pending
      pending = nil
      US.RunAction(a) -- a queued action is not a new manual press
    end
  end
end)

BINDING_HEADER_UTILSWAP = "UtilSwap"
BINDING_NAME_UTILSWAP_BACK = "Back to combat gear"
for i = 1, 8 do setglobal("BINDING_NAME_UTILSWAP_BUTTON" .. i, "Bar button " .. i .. " on / off") end
BINDING_NAME_UTILSWAP_RIDE = "Set 'ride' on / off"
BINDING_NAME_UTILSWAP_SKIN = "Set 'skin' on / off"
BINDING_NAME_UTILSWAP_NEF = "Set 'nef' on / off"

-- key binding "Bar button N": the Nth set in bar order
function UtilSwap_RunButton(i)
  if not DB then return end
  local set = US.SetNames()[i]
  if set then UtilSwap_Run(set) else Print("no set on bar button " .. i .. ". /us config to make one.") end
end

-- ===== state buttons =====
-- A small movable bar with one button per toggle set (default: ride, skin).
-- Left click = toggle that set (same as /us ride, /us skin). Right click = back to combat gear.
-- A set that is ON shows its icon greyed out with a green "ON"; queued in combat = yellow.
-- Alt + drag moves the bar. /us bar = show/hide, /us bar reset = back to screen centre.
local BTN = 36
local bar, buttons, dirty, dirtyAt = nil, {}, true, 0

function US.Pending() return pending end

local function SetIcon(set)
  if DB.strip and DB.strip[set] and not (DB.icons and DB.icons[set]) then return STRIP_ICON end
  local items = SetItems(set)
  if items then
    local order = {}
    if DB.icons and DB.icons[set] then table.insert(order, DB.icons[set]) end
    for _, name in ipairs(items) do table.insert(order, name) end
    for _, name in ipairs(order) do
      local bag, bslot = FindInBags("name", name)
      local link = bag and GetContainerItemLink(bag, bslot)
      if not link then
        for s = 1, 19 do
          local l = GetInventoryItemLink("player", s)
          local _, _, n = Parse(l)
          if n and lower(n) == lower(name) then link = l break end
        end
      end
      if link then
        local _, id = Parse(link)
        local tex = id and ({ GetItemInfo(id) })[9]
        if tex then return tex end
      end
    end
  end
  return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function US.BarRefresh()
  if not bar or not DB then return end
  dirty = false
  for _, b in ipairs(buttons) do
   if b.set then
    b.icon:SetTexture(SetIcon(b.set))
    local on = US.IsOn(b.set)
    b.on = on
    if pending == b.set or pending == "on " .. b.set then
      b.icon:SetVertexColor(1, 0.85, 0.2) b.label:SetText("...") b.label:SetTextColor(1, 0.85, 0.2)
    elseif on then
      b.icon:SetVertexColor(0.35, 0.35, 0.35) b.label:SetText("ON") b.label:SetTextColor(0.2, 1, 0.2)
    else
      b.icon:SetVertexColor(1, 1, 1) b.label:SetText("")
    end
   end
  end
end

local function MarkDirty() dirty = true dirtyAt = GetTime() + 0.3 end
US.BarDirty = MarkDirty

local function SavePos()
  local point, _, rel, x, y = bar:GetPoint()
  DB.bar.point, DB.bar.rel, DB.bar.x, DB.bar.y = point, rel, x, y
end

local function PlaceBar()
  if type(DB.bar) ~= "table" then DB.bar = {} end
  bar:ClearAllPoints()
  bar:SetPoint(DB.bar.point or "CENTER", UIParent, DB.bar.rel or "CENTER", DB.bar.x or 0, DB.bar.y or -150)
  if DB.bar.hidden then bar:Hide() else bar:Show() end
  -- unlocked: a visible frame around the buttons, and plain drag moves it
  if DB.bar.unlocked then
    bar:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 12,
      insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    bar:SetBackdropColor(0.1, 0.6, 0.1, 0.6)
  else
    bar:SetBackdrop(nil)
  end
end

local function MakeButton(i)
  local b = CreateFrame("Button", "UtilSwapBarButton" .. i, bar)
  b:SetWidth(BTN) b:SetHeight(BTN)
  b:SetPoint("LEFT", bar, "LEFT", 4 + (i - 1) * (BTN + 4), 0)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints(b)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.label:SetPoint("BOTTOM", b, "BOTTOM", 0, 2)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnClick", function()
    if arg1 == "RightButton" then UtilSwap_Run("back") else UtilSwap_Run(this.set) end
    MarkDirty()
  end)
  b:SetScript("OnDragStart", function() if IsAltKeyDown() or DB.bar.unlocked then bar:StartMoving() end end)
  b:SetScript("OnDragStop", function() bar:StopMovingOrSizing() SavePos() end)
  b:SetScript("OnEnter", function()
    GameTooltip:SetOwner(this, "ANCHOR_TOP")
    GameTooltip:AddLine("UtilSwap: " .. this.set .. (this.on and "  |cff33ff33ON|r" or "  off"))
    local items = SetItems(this.set) or {}
    if DB.strip[this.set] then
      items = {}
      local n = {}
      for _, sl in ipairs(DB.strip[this.set]) do table.insert(n, SLOT_NAMES[sl]) end
      GameTooltip:AddLine("takes off: " .. table.concat(n, ", ") .. " (" .. table.getn(US.FreeNormalSlots()) .. " free bag slots)", 1, 1, 1)
    end
    for _, n in ipairs(items) do GameTooltip:AddLine(n, 1, 1, 1) end
    if table.getn(items) == 0 and not DB.strip[this.set] then GameTooltip:AddLine("no items yet: /us config", 1, 0.4, 0.4) end
    GameTooltip:AddLine("Left click: on / off   Right click: combat gear", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Alt + drag: move   /us config: settings", 0.7, 0.7, 0.7)
    if DB.bar.unlocked then GameTooltip:AddLine("Bar unlocked: drag to move, lock it in /us config", 0.2, 1, 0.2) end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  buttons[i] = b
  return b
end

-- one button per set, in bar order; called again whenever sets change
function US.BarRebuild()
  if not bar then return end
  local names = US.SetNames()
  for i, set in ipairs(names) do
    local b = buttons[i] or MakeButton(i)
    b.set = set
    b:Show()
  end
  for i = table.getn(names) + 1, table.getn(buttons) do buttons[i]:Hide() buttons[i].set = false end
  bar:SetWidth(math.max(1, table.getn(names)) * (BTN + 4) + 4)
  PlaceBar()
  if table.getn(names) == 0 then bar:Hide() end
  MarkDirty()
end

function US.BarInit()
  if bar then US.BarRebuild() return end
  if type(DB.bar) ~= "table" then DB.bar = {} end
  bar = CreateFrame("Frame", "UtilSwapBar", UIParent)
  bar:SetHeight(BTN + 8)
  bar:SetMovable(true)
  bar:SetClampedToScreen(true)
  bar:RegisterEvent("UNIT_INVENTORY_CHANGED")
  bar:RegisterEvent("BAG_UPDATE")
  bar:RegisterEvent("PLAYER_ENTERING_WORLD")
  bar:RegisterEvent("PLAYER_REGEN_ENABLED")
  bar:RegisterEvent("PLAYER_REGEN_DISABLED")
  bar:SetScript("OnEvent", MarkDirty)
  bar:SetScript("OnUpdate", function()
    if dirty and GetTime() >= dirtyAt then US.BarRefresh() end
  end)
  US.BarRebuild()
end

function US.BarCommand(rest)
  rest = lower(rest)
  if rest == "reset" then
    DB.bar = { hidden = false }
    US.BarRebuild()
    Print("bar moved to the screen centre.")
  else
    DB.bar.hidden = not DB.bar.hidden
    US.BarRebuild()
    Print(DB.bar.hidden and "bar hidden (/us bar to show)." or "bar shown. Alt + drag to move.")
  end
end

-- ===== auto riding gear =====
-- Mounting puts the riding set (DB.autoSet, default "ride") on; losing the mount buff for any reason (dismount,
-- going indoors, getting knocked off, taxi) puts the combat gear back. Armor cannot
-- change in combat, so a dismount in combat swaps as soon as combat ends.
-- /us auto <set>|off. Any manual press cancels a pending automatic swap.
local MOUNT_TEXTS = {
  "^Increases speed by (.+)%%", "speed based on", "Slow and steady...", "Riding",
}
local auto = CreateFrame("Frame", "UtilSwapAuto")
local autoWant, lastMounted, autoDirty, autoNext = nil, nil, true, 0

function US.IsMounted()
  for i = 0, 31 do
    local index = GetPlayerBuff(i, "HELPFUL")
    if not index or index < 0 then break end
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:ClearLines()
    tip:SetPlayerBuff(index)
    local fs = getglobal("UtilSwapTipTextLeft2")
    local t = fs and fs:GetText()
    if t then
      for _, pat in ipairs(MOUNT_TEXTS) do
        if string.find(t, pat) then return true end
      end
    end
  end
  return false
end

local autoTries, autoRetryAt = 0, 0

function US.AutoCancel() autoWant = nil DB.autoRide = nil end

local function AutoBusy() return checks and GetTime() < checkAt end

function US.AutoCheck()
  if not DB or not DB.auto then return end
  local rset = US.AutoSet()
  if not DB.sets[rset] or DB.strip[rset] or table.getn(DB.sets[rset]) == 0 then return end
  local m = US.IsMounted()
  if m ~= lastMounted then
    lastMounted = m
    autoWant = m and "ride" or "back"
    autoTries = 0
  end
  -- safety net: riding gear we put on is still worn while not mounted (dismounted in
  -- combat, Feign Death ended combat early, a swap was refused, ...): keep trying out
  -- of combat, a few times per combat-free period
  if not autoWant and DB.autoRide and not m then
    if not US.IsOn(rset) then
      if not AutoBusy() then DB.autoRide = nil end
      return
    end
    if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or AutoBusy()
       or CursorHasItem() or GetTime() < autoRetryAt or autoTries >= 3 then return end
    autoTries = autoTries + 1
    autoRetryAt = GetTime() + 3
    quietNext = true
    US.Back()
    if US.BarDirty then US.BarDirty() end
    return
  end
  if not autoWant then return end
  if UnitIsDeadOrGhost("player") or AutoBusy() or CursorHasItem() then return end -- try again shortly
  if autoWant == "ride" then
    if US.IsOn(rset) then autoWant = nil return end
    if UnitOnTaxi("player") then autoWant = nil return end
    if UnitAffectingCombat("player") then return end -- wait: maybe combat ends while still mounted
    autoWant = nil
    quietNext = true
    US.Equip(rset)
    DB.autoRide = true
  else
    autoWant = nil
    if not US.IsOn(rset) then return end
    quietNext = true
    US.Back()
  end
  if US.BarDirty then US.BarDirty() end
end

auto:RegisterEvent("PLAYER_AURAS_CHANGED")
auto:RegisterEvent("PLAYER_ENTERING_WORLD")
auto:RegisterEvent("PLAYER_REGEN_ENABLED")
auto:SetScript("OnEvent", function()
  autoDirty = true
  if event == "PLAYER_REGEN_ENABLED" then autoTries = 0 autoRetryAt = GetTime() + 0.5 end
end)
auto:SetScript("OnUpdate", function()
  if (autoDirty or autoWant or (DB and DB.autoRide)) and GetTime() >= autoNext then
    autoDirty = false
    autoNext = GetTime() + 0.25
    US.AutoCheck()
  end
end)

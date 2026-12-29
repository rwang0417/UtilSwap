-- UtilSwap settings window: /us config
-- Make sets, drag items into them, remove items, choose the bar icon, make a
-- "weapons off" set, pick the set that goes on automatically when you mount.
-- WoW 1.12 (Lua 5.0): handlers use the globals this / arg1.

local US = UtilSwap
local ROWS = 10      -- set list rows
local ITEM_ROWS = 8  -- item rows
local selected
local cfg

local function lower(s) return s and string.lower(s) or "" end
local function ItemId(link)
  local _, _, id = string.find(link or "", "item:(%d+)")
  return tonumber(id)
end
local function ItemName(link)
  local _, _, name = string.find(link or "", "%[(.+)%]")
  return name
end

-- ===== what is on the cursor =====
-- 1.12 has no GetCursorInfo, so remember the item link whenever an item is picked up.
local cursorLink
local origPickupContainerItem = PickupContainerItem
function PickupContainerItem(bag, slot)
  local had = CursorHasItem()
  local link = GetContainerItemLink(bag, slot)
  origPickupContainerItem(bag, slot)
  if CursorHasItem() then
    if not had then cursorLink = link end
  else
    cursorLink = nil
  end
end
local origPickupInventoryItem = PickupInventoryItem
function PickupInventoryItem(slot)
  local had = CursorHasItem()
  local link = GetInventoryItemLink("player", slot)
  origPickupInventoryItem(slot)
  if CursorHasItem() then
    if not had then cursorLink = link end
  else
    cursorLink = nil
  end
end

function US.CursorItemName()
  if CursorHasItem() and cursorLink then return ItemName(cursorLink) end
  return nil
end

-- item dropped on the "drag an item here" box
function US.ConfigDrop()
  if not selected then return end
  local name = US.CursorItemName()
  if not name then
    if CursorHasItem() then US.Print("could not tell which item that is; type its name instead.") end
    return
  end
  ClearCursor() -- the item goes back where it came from
  US.AddItem(selected, name, true)
end

-- ===== window =====
local function Text(parent, size, x, y, w)
  local fs = parent:CreateFontString(nil, "OVERLAY", size or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  if w then fs:SetWidth(w) fs:SetJustifyH("LEFT") end
  return fs
end

local function Button(name, parent, label, w, h, x, y, onclick)
  local b = CreateFrame("Button", name, parent, "UIPanelButtonTemplate")
  b:SetWidth(w) b:SetHeight(h or 22)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  b:SetText(label)
  b:SetScript("OnClick", onclick)
  return b
end

local function Check(name, parent, label, x, y, onclick)
  local c = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
  c:SetWidth(24) c:SetHeight(24)
  c:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  local t = getglobal(name .. "Text")
  if t then t:SetText(label) end
  c:SetScript("OnClick", onclick)
  return c
end

local STRIP_SLOTS = { { 18, "Ranged" }, { 16, "Main hand" }, { 17, "Off hand" } }

local function Build()
  cfg = CreateFrame("Frame", "UtilSwapConfig", UIParent)
  cfg:SetWidth(500) cfg:SetHeight(440)
  cfg:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  cfg:SetFrameStrata("DIALOG")
  cfg:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 } })
  cfg:EnableMouse(true)
  cfg:SetMovable(true)
  cfg:RegisterForDrag("LeftButton")
  cfg:SetScript("OnDragStart", function() this:StartMoving() end)
  cfg:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
  cfg:Hide()
  table.insert(UISpecialFrames, "UtilSwapConfig") -- Escape closes it

  local title = Text(cfg, "GameFontNormal", 20, -18)
  title:SetText("UtilSwap")
  local tip = Text(cfg, "GameFontHighlightSmall", 22, -378)
  tip:SetText("Bar buttons: left click = on / off, right click = back to normal gear")
  local close = CreateFrame("Button", "UtilSwapConfigClose", cfg, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", cfg, "TOPRIGHT", -6, -6)

  -- left: set list
  local l = Text(cfg, "GameFontNormalSmall", 20, -44) l:SetText("Sets (bar order)")
  cfg.setButtons = {}
  for i = 1, ROWS do
    local b = CreateFrame("Button", "UtilSwapConfigSet" .. i, cfg)
    b:SetWidth(120) b:SetHeight(18)
    b:SetPoint("TOPLEFT", cfg, "TOPLEFT", 20, -60 - (i - 1) * 19)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.sel = b:CreateTexture(nil, "BACKGROUND")
    b.sel:SetAllPoints(b)
    b.sel:SetTexture(0.3, 0.5, 1, 0.35)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b:SetScript("OnClick", function() selected = this.set US.ConfigRefresh() end)
    cfg.setButtons[i] = b
  end
  Button("UtilSwapConfigNew", cfg, "New set", 120, 22, 20, -60 - ROWS * 19 - 4, function()
    StaticPopup_Show("UTILSWAP_NEWSET")
  end)
  Button("UtilSwapConfigDelete", cfg, "Delete set", 120, 22, 20, -60 - ROWS * 19 - 28, function()
    if selected then StaticPopup_Show("UTILSWAP_DELSET", selected) end
  end)
  Button("UtilSwapConfigUp", cfg, "Move up", 58, 20, 20, -60 - ROWS * 19 - 52, function() US.ConfigMove(-1) end)
  Button("UtilSwapConfigDown", cfg, "Down", 58, 20, 82, -60 - ROWS * 19 - 52, function() US.ConfigMove(1) end)

  -- right: the selected set
  local X = 160
  cfg.head = Text(cfg, "GameFontNormal", X, -44, 320)
  cfg.stripCheck = Check("UtilSwapConfigStrip", cfg, "Take weapons off instead", X, -62, function()
    if not selected then return end
    if this:GetChecked() then US.SetStrip(selected, { 18, 16, 17 }) else US.SetStrip(selected, nil) end
  end)

  -- strip options
  cfg.stripSlots = {}
  for i, def in ipairs(STRIP_SLOTS) do
    local slot = def[1]
    local c = Check("UtilSwapConfigStripSlot" .. i, cfg, def[2], X + 10, -92 - (i - 1) * 24, function()
      if not selected or not US.DB().strip[selected] then return end
      local now = {}
      for _, d in ipairs(STRIP_SLOTS) do
        local on
        if d[1] == slot then on = this:GetChecked() else
          for _, s in ipairs(US.DB().strip[selected]) do if s == d[1] then on = true end end
        end
        if on then table.insert(now, d[1]) end
      end
      if table.getn(now) == 0 then US.Print("pick at least one slot.") US.ConfigRefresh() return end
      US.SetStrip(selected, now)
    end)
    cfg.stripSlots[i] = c
  end
  cfg.stripHelp = Text(cfg, "GameFontHighlightSmall", X + 10, -170, 310)
  cfg.stripHelp:SetText("Needs a free bag slot for each. Press again to put them back.")

  -- item list
  cfg.itemRows = {}
  for i = 1, ITEM_ROWS do
    local r = CreateFrame("Frame", "UtilSwapConfigItem" .. i, cfg)
    r:SetWidth(320) r:SetHeight(22)
    r:SetPoint("TOPLEFT", cfg, "TOPLEFT", X, -92 - (i - 1) * 24)
    r.icon = CreateFrame("Button", "UtilSwapConfigItem" .. i .. "Icon", r)
    r.icon:SetWidth(20) r.icon:SetHeight(20)
    r.icon:SetPoint("LEFT", r, "LEFT", 0, 0)
    r.icon.tex = r.icon:CreateTexture(nil, "ARTWORK")
    r.icon.tex:SetAllPoints(r.icon)
    r.icon.row = r
    r.icon:SetScript("OnClick", function()
      local row = this.row
      if selected and row.item then US.SetIconItem(selected, row.item) US.Print("bar icon for " .. selected .. ": " .. row.item .. ".") end
    end)
    r.icon:SetScript("OnEnter", function()
      GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
      GameTooltip:AddLine("Click: use as the bar icon")
      GameTooltip:Show()
    end)
    r.icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.text:SetPoint("LEFT", r, "LEFT", 26, 0)
    r.text:SetWidth(250) r.text:SetJustifyH("LEFT")
    r.del = Button("UtilSwapConfigItem" .. i .. "Del", r, "X", 24, 20, 290, -1, function()
      local row = this.row
      if selected and row.index then US.DelItem(selected, row.index) end
    end)
    r.del.row = r
    cfg.itemRows[i] = r
  end

  -- drop box
  local drop = CreateFrame("Button", "UtilSwapConfigDrop", cfg)
  drop:SetWidth(320) drop:SetHeight(34)
  drop:SetPoint("TOPLEFT", cfg, "TOPLEFT", X, -92 - ITEM_ROWS * 24 - 4)
  drop:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  drop:SetBackdropColor(0.1, 0.3, 0.1, 0.8)
  drop.text = drop:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  drop.text:SetPoint("CENTER", drop, "CENTER", 0, 0)
  drop.text:SetText("Drag items here")
  drop:SetScript("OnReceiveDrag", function() US.ConfigDrop() end)
  drop:SetScript("OnClick", function() US.ConfigDrop() end)
  cfg.drop = drop

  -- type a name
  local Y = -92 - ITEM_ROWS * 24
  local orl = Text(cfg, "GameFontHighlightSmall", X, Y - 47) orl:SetText("or type:")
  local eb = CreateFrame("EditBox", "UtilSwapConfigEdit", cfg, "InputBoxTemplate")
  eb:SetWidth(180) eb:SetHeight(20)
  eb:SetPoint("TOPLEFT", cfg, "TOPLEFT", X + 58, Y - 42)
  eb:SetAutoFocus(false)
  eb:SetScript("OnEnterPressed", function() US.ConfigAddTyped() end)
  eb:SetScript("OnEscapePressed", function() this:ClearFocus() end)
  eb:SetScript("OnEditFocusGained", function() cfg.editFocus = true end)
  eb:SetScript("OnEditFocusLost", function() cfg.editFocus = false end)
  eb:SetScript("OnEnter", function()
    GameTooltip:SetOwner(this, "ANCHOR_TOP")
    GameTooltip:AddLine("Item name, or shift-click an item")
    GameTooltip:AddLine("A slot (hands, feet, trinket1, mainhand) adds what you wear there", 1, 1, 1)
    GameTooltip:Show()
  end)
  eb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  cfg.edit = eb
  cfg.orLabel = orl
  cfg.addBtn = Button("UtilSwapConfigAdd", cfg, "Add", 70, 22, X + 250, Y - 41, function() US.ConfigAddTyped() end)

  cfg.autoCheck = Check("UtilSwapConfigAuto", cfg, "Wear while mounted", X, Y - 68, function()
    if not selected then return end
    if this:GetChecked() then US.SetAuto(selected) else US.SetAuto(nil) end
  end)

  -- bottom: bar
  cfg.barCheck = Check("UtilSwapConfigBar", cfg, "Show bar", 20, -400, function()
    US.DB().bar.hidden = not this:GetChecked()
    US.BarRebuild()
  end)
  cfg.msgCheck = Check("UtilSwapConfigMessages", cfg, "Swap messages", 20, -350, function()
    US.DB().verbose = this:GetChecked() and true or nil
  end)
  cfg.unlockCheck = Check("UtilSwapConfigUnlock", cfg, "Unlock bar (drag to move)", 130, -400, function()
    US.DB().bar.unlocked = this:GetChecked() and true or nil
    US.BarRebuild()
  end)
  Button("UtilSwapConfigBarReset", cfg, "Reset position", 110, 22, 370, -401, function() US.BarCommand("reset") end)

  StaticPopupDialogs["UTILSWAP_NEWSET"] = {
    text = "Name of the new set (one word, e.g. fishing, fire, ride):",
    button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel",
    hasEditBox = 1, maxLetters = 16, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnShow = function()
      local eb2 = getglobal(this:GetName() .. "EditBox")
      if eb2 then eb2:SetText("") end
    end,
    OnAccept = function()
      local eb2 = getglobal(this:GetParent():GetName() .. "EditBox")
      local n = US.NewSet(eb2 and eb2:GetText())
      if n then selected = n US.ConfigRefresh() end
    end,
    EditBoxOnEnterPressed = function()
      local eb2 = getglobal(this:GetParent():GetName() .. "EditBox")
      local n = US.NewSet(eb2 and eb2:GetText())
      if n then selected = n US.ConfigRefresh() end
      this:GetParent():Hide()
    end,
    EditBoxOnEscapePressed = function() this:GetParent():Hide() end,
  }
  StaticPopupDialogs["UTILSWAP_DELSET"] = {
    text = "Delete the set '%s'? (your items are not touched)",
    button1 = YES or "Yes", button2 = NO or "No",
    timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function() if selected then US.DeleteSet(selected) selected = nil US.ConfigRefresh() end end,
  }
end

-- shift-click an item in the bags / character window while the name box has focus
local origContainerClick = ContainerFrameItemButton_OnClick
if origContainerClick then
  ContainerFrameItemButton_OnClick = function(button, ignoreShift)
    if cfg and cfg.editFocus and cfg:IsVisible() and button == "LeftButton" and IsShiftKeyDown() and not ignoreShift then
      local link = GetContainerItemLink(this:GetParent():GetID(), this:GetID())
      if link then cfg.edit:SetText(link) return end
    end
    return origContainerClick(button, ignoreShift)
  end
end
local origPaperClick = PaperDollItemSlotButton_OnClick
if origPaperClick then
  PaperDollItemSlotButton_OnClick = function(button, ignoreModifiers)
    if cfg and cfg.editFocus and cfg:IsVisible() and button == "LeftButton" and IsShiftKeyDown() then
      local link = GetInventoryItemLink("player", this:GetID())
      if link then cfg.edit:SetText(link) return end
    end
    return origPaperClick(button, ignoreModifiers)
  end
end

function US.ConfigAddTyped()
  if not cfg or not selected then return end
  local t = cfg.edit:GetText()
  if t and t ~= "" then
    if US.AddItem(selected, t, true) then cfg.edit:SetText("") end
  end
  cfg.edit:ClearFocus()
end

function US.ConfigMove(dir)
  if not selected then return end
  local names = US.SetNames()
  local pos
  for i, n in ipairs(names) do if n == selected then pos = i end end
  local to = pos and pos + dir
  if not to or to < 1 or to > table.getn(names) then return end
  names[pos], names[to] = names[to], names[pos]
  US.DB().order = names
  US.Changed()
end

local function Texture(name)
  local found
  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      local l = GetContainerItemLink(bag, slot)
      if l and lower(ItemName(l)) == lower(name) then found = l end
    end
  end
  if not found then
    for s = 1, 19 do
      local l = GetInventoryItemLink("player", s)
      if l and lower(ItemName(l)) == lower(name) then found = l end
    end
  end
  if found then
    local tex = ({ GetItemInfo(ItemId(found)) })[9]
    if tex then return tex, true end
  end
  return "Interface\\Icons\\INV_Misc_QuestionMark", false
end

local function Show(f, on) if on then f:Show() else f:Hide() end end

function US.ConfigRefresh()
  if not cfg or not cfg:IsVisible() then return end
  local DB = US.DB()
  local names = US.SetNames()
  if selected and not (DB.sets[selected] or DB.strip[selected]) then selected = nil end
  if not selected then selected = names[1] end
  for i = 1, ROWS do
    local b = cfg.setButtons[i]
    local n = names[i]
    b.set = n
    if n then
      local tag = DB.strip[n] and " (weapons off)" or ""
      if DB.auto and US.AutoSet() == n and not DB.strip[n] then tag = tag .. " (mount)" end
      b.text:SetText(i .. ". " .. n .. tag)
      b:Show()
      Show(b.sel, n == selected)
    else
      b:Hide()
    end
  end
  cfg.barCheck:SetChecked(not DB.bar.hidden)
  cfg.unlockCheck:SetChecked(DB.bar.unlocked and 1 or nil)
  cfg.msgCheck:SetChecked(DB.verbose and 1 or nil)

  local strip = selected and DB.strip[selected]
  local has = selected ~= nil
  Show(cfg.stripCheck, has)
  if not has then
    cfg.head:SetText("No sets yet. Click 'New set' to make one.")
  else
    cfg.head:SetText("Set: " .. selected)
    cfg.stripCheck:SetChecked(strip and 1 or nil)
  end
  for i, c in ipairs(cfg.stripSlots) do
    Show(c, strip)
    if strip then
      local on
      for _, s in ipairs(strip) do if s == STRIP_SLOTS[i][1] then on = true end end
      c:SetChecked(on and 1 or nil)
    end
  end
  Show(cfg.stripHelp, strip)

  local items = (has and not strip) and (DB.sets[selected] or {}) or nil
  for i = 1, ITEM_ROWS do
    local r = cfg.itemRows[i]
    local item = items and items[i]
    r.item, r.index = item, i
    if item then
      local tex, owned = Texture(item)
      r.icon.tex:SetTexture(tex)
      local isIcon = DB.icons[selected] and lower(DB.icons[selected]) == lower(item)
      r.text:SetText(item .. (owned and "" or "  |cffff6666(not in bags)|r") .. (isIcon and "  |cff33ff33[icon]|r" or ""))
      r:Show()
    else
      r:Hide()
    end
  end
  if items and table.getn(items) > ITEM_ROWS then
    cfg.itemRows[ITEM_ROWS].text:SetText("... " .. (table.getn(items) - ITEM_ROWS + 1) .. " more (see /us)")
  end
  local showItems = items ~= nil
  Show(cfg.drop, showItems)
  Show(cfg.edit, showItems)
  Show(cfg.addBtn, showItems)
  Show(cfg.orLabel, showItems)
  Show(cfg.autoCheck, showItems)
  if showItems then
    cfg.autoCheck:SetChecked((DB.auto and US.AutoSet() == selected) and 1 or nil)
  end
end

function US.ConfigToggle()
  if not cfg then Build() end
  if cfg:IsVisible() then cfg:Hide() else cfg:Show() US.ConfigRefresh() end
end

-- keep the window current while it is open (items moving between bags and body)
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("BAG_UPDATE")
watcher:RegisterEvent("UNIT_INVENTORY_CHANGED")
watcher:SetScript("OnEvent", function() if cfg and cfg:IsVisible() then US.ConfigRefresh() end end)

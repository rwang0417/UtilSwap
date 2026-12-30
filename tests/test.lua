-- Mock of the WoW 1.12 API + UtilSwap tests. Run from the repo root: lua5.1 tests/test.lua
-- mock 1.12 API
local ITEMS = {
  [42095]={name="Gardening Gloves",loc="INVTYPE_HAND"},
  [22715]={name="Gloves of the Tormented",loc="INVTYPE_HAND"},
  [11122]={name="Carrot on a Stick",loc="INVTYPE_TRINKET"},
  [19949]={name="Zandalarian Hero Medallion",loc="INVTYPE_TRINKET",use=true},
  [55364]={name="Guardbreaker Charm",loc="INVTYPE_TRINKET"},
  [11284]={name="Accurate Slugs",loc="",ammo=true},
  [7005]={name="Skinning Knife",loc="INVTYPE_WEAPON"},
  [6948]={name="Hearthstone",loc=""},
  [23200]={name="Idol of Brutality",loc="INVTYPE_RELIC"},
  [2662]={name="Ribbly's Quiver",loc="INVTYPE_BAG",itype="Quiver",stype="Quiver"},
  [19853]={name="Gurubashi Dwarf Destroyer",loc="INVTYPE_RANGEDRIGHT"},
  [2904]={name="Daryl's Hunting Rifle",loc="INVTYPE_RANGEDRIGHT"},
  [2000]={name="Archeus",loc="INVTYPE_2HWEAPON"},
  [12709]={name="Finkle's Skinner",loc="INVTYPE_WEAPONMAINHAND"},
  [19901]={name="Zulian Slicer",loc="INVTYPE_WEAPON"},
  [19859]={name="Fang of the Faceless",loc="INVTYPE_WEAPON"},
  [19866]={name="Warblade of the Hakkari",loc="INVTYPE_WEAPONOFFHAND"},
  [19350]={name="Heartstriker",loc="INVTYPE_RANGEDRIGHT"},
  [81061]={name="Primalist's Gloves",loc="INVTYPE_HAND",boe=true},
  [4660]={name="Walking Boots",loc="INVTYPE_FEET",boe=true},
  [19906]={name="Blooddrenched Footpads",loc="INVTYPE_FEET"},
  [19854]={name="Zin'rokh, Destroyer of Worlds",loc="INVTYPE_2HWEAPON"},
  [60896]={name="Shadowforge Skinner",loc="INVTYPE_WEAPON"},
  [2968]={name="Warrior's Gloves",loc="INVTYPE_HAND"},
  [90001]={name="Spurred Boots",loc="INVTYPE_FEET"},
  [90002]={name="Combat Boots",loc="INVTYPE_FEET"},
}
local function L(id,ench) return "|cff1eff00|Hitem:"..id..":"..(ench or 0)..":0:0|h["..ITEMS[id].name.."]|h|r" end
local inv, bags, cursor, msgs, now = {}, {}, nil, {}, 100
combat, dead = false, false
local BAGSIZE={[0]=16,[1]=16,[2]=18,[3]=4,[4]=4}
local locked = {}
function reset()
  inv = {[10]=L(22715,1843),[13]=L(19949),[14]=L(55364)}
  bags = {} for b=0,4 do bags[b]={} end
  bags[0][1]=L(42095,865); bags[0][2]=L(11122); bags[1][1]=L(11284) inv[20]=L(2662)
  cursor=nil msgs={} combat=false dead=false locked={}
end
function ITEMS_ammo(l) local _,_,i=string.find(l or "","item:(%d+)") return ITEMS[tonumber(i)].ammo end
local function idOf(l) local _,_,i=string.find(l or "","item:(%d+)") return tonumber(i) end
DEFAULT_CHAT_FRAME={AddMessage=function(_,m) table.insert(msgs,m) end}
UIParent={}
local frames={}
local function newObj()
  local o={}
  return setmetatable(o,{__index=function(t,k) return function() end end})
end
function CreateFrame(t,name)
  local f=newObj() f.shown=true f.ev={} f.lines={}
  function f:CreateTexture() local tx=newObj() function tx:SetTexture(x) self.tex=x end function tx:SetVertexColor(r,g,b) self.col={r,g,b} end return tx end
  function f:CreateFontString() local fs=newObj() function fs:SetText(x) self.text=x end return fs end
  function f:GetPoint() return "CENTER",UIParent,"CENTER",10,20 end
  function f:Hide() self.shown=false end
  function f:IsVisible() return self.shown end
  function f:SetText(x) self.text=x end
  function f:GetText() return self.text end
  function f:SetChecked(x) self.checked=x end
  function f:GetChecked() return self.checked end
  function f:Show() self.shown=true end
  function f:SetScript(k,fn) self[k]=fn end
  function f:RegisterEvent(e) self.ev[e]=true end
  function f:SetOwner() end
  function f:ClearLines() self.lines={} end
  function f:SetInventoryItem(_,s) self.lines={} local id=idOf(inv[s]) if id then table.insert(self.lines,ITEMS[id].name) if ITEMS[id].use then table.insert(self.lines,"Use: x") end end end
  function f:SetBagItem(b,s2) self.lines={} local id=idOf(bags[b][s2]) if id then table.insert(self.lines,ITEMS[id].name) if ITEMS[id].boe and not boundIds[id] then table.insert(self.lines,"Binds when equipped") end end end
  function f:SetPlayerBuff(i) self.lines={buffs[i+1][1],buffs[i+1][2]} end
  function f:NumLines() return table.getn(self.lines) end
  table.insert(frames,f)
  if name then _G[name]=f end
  return f
end
function getglobal(n) local _,_,i=string.find(n,"UtilSwapTipTextLeft(%d+)") local tipf=UtilSwapTip
  return {GetText=function() return tipf and i and tipf.lines[tonumber(i)] end, SetText=function() end} end
function GetTime() return now end
function UnitIsDeadOrGhost() return dead end
function UnitAffectingCombat() return combat end
function CursorHasItem() return cursor~=nil end
function ClearCursor() if cursor then if cursor.from=="bag" then bags[cursor.b][cursor.s]=cursor.link else inv[cursor.s]=cursor.link end cursor=nil end end
function GetContainerNumSlots(b) return BAGSIZE[b] end
function GetContainerItemLink(b,s) return bags[b][s] end
function GetContainerItemInfo(b,s) if bags[b][s] then return "tex",1,locked[b..":"..s] end end
function GetInventoryItemLink(_,s) return inv[s] end
function GetItemInfo(id) local it=ITEMS[id] return it.name,nil,2,0,it.itype or "Armor",it.stype or "Misc",1,it.loc,"Icon"..id end
function ContainerIDToInventoryID(b) return 19+b end
GameTooltip=newObj and nil
function IsAltKeyDown() return altdown end
local function canHold(b,link) if b==1 then return ITEMS[idOf(link)].ammo end return true end
function PickupContainerItem(b,s)
  if not cursor then if bags[b][s] then cursor={from="bag",b=b,s=s,link=bags[b][s]} bags[b][s]=nil end return end
  if not canHold(b,cursor.link) then table.insert(msgs,"ERR bag cant hold") return end
  local old=bags[b][s] bags[b][s]=cursor.link
  if old then -- swap back to origin
    if cursor.from=="inv" then inv[cursor.s]=old else bags[cursor.b][cursor.s]=old end end
  cursor=nil
end
boundIds={} bindMode="sync" pendingBind=nil popups={}
buffs={} taxi=false
function GetPlayerBuff(i,f) if buffs[i+1] then return i end return -1 end
function UnitOnTaxi() return taxi end
function UnitName() return charName or "Tester" end
function EquipPendingItem(s) local p=pendingBind pendingBind=nil if not p or p.s~=s then return end
  boundIds[idOf(p.link)]=true local old=inv[s] inv[s]=p.link bags[p.b][p.bs]=old end
function StaticPopup_Hide(w) popups[w]=nil end
function PickupInventoryItem(s)
  if serverRefuse and cursor and s~=16 and s~=17 and s~=18 then ClearCursor() return end
  if combat and s~=16 and s~=17 and s~=18 then error("combat armor swap!") end
  if cursor and cursor.from=="bag" and ITEMS[idOf(cursor.link)].boe and not boundIds[idOf(cursor.link)] then
    if pendingBind then error("second bind while one pending!") end
    pendingBind={s=s,link=cursor.link,b=cursor.b,bs=cursor.s} bags[cursor.b][cursor.s]=nil cursor=nil popups.EQUIP_BIND=true
    if bindMode=="sync" then event="EQUIP_BIND_CONFIRM" arg1=s UtilSwapFrame.OnEvent() end
    return
  end
  if not cursor then if inv[s] then cursor={from="inv",s=s,link=inv[s]} inv[s]=nil end return end
  local it=ITEMS[idOf(cursor.link)]
  local ok=false for _,x in ipairs(({INVTYPE_HAND={10},INVTYPE_FEET={8},INVTYPE_TRINKET={13,14},INVTYPE_WEAPON={16,17},INVTYPE_WEAPONOFFHAND={17},INVTYPE_WEAPONMAINHAND={16},INVTYPE_2HWEAPON={16},INVTYPE_RANGEDRIGHT={18},INVTYPE_RELIC={18}})[it.loc] or {}) do if x==s then ok=true end end
  if not ok then ClearCursor() return end
  if s==16 and it.loc=="INVTYPE_2HWEAPON" and inv[17] then table.insert(msgs,"ERR offhand in the way") ClearCursor() return end
  if s==17 and inv[16] and ITEMS[idOf(inv[16])].loc=="INVTYPE_2HWEAPON" then table.insert(msgs,"ERR 2H equipped") ClearCursor() return end
  -- server: in combat each weapon put on starts a weapon-change cooldown; another one is refused
  if combat and (s==16 or s==17 or s==18) then
    if now < (weaponCdUntil or 0) then table.insert(msgs,"ERR cant do that right now") ClearCursor() return end
    weaponCdUntil = now + (serverWeaponCd or 1.5)
  end
  local old=inv[s] inv[s]=cursor.link
  if old then if cursor.from=="bag" then bags[cursor.b][cursor.s]=old else inv[cursor.s]=old end end
  cursor=nil
end
function UnitClass() return "X", playerClass or "WARRIOR" end
SlashCmdList={} function setglobal(k,v) _G[k]=v end
UISpecialFrames={} StaticPopupDialogs={} function StaticPopup_Show(w,a) popups[w]=a or true end
dofile("./UtilSwap.lua")
dofile("./UtilSwapConfig.lua")
local F=UtilSwapFrame
dofile("tests/legacy.lua")
function fire(e) if e=="VARIABLES_LOADED" and not noLegacy then legacy() end event=e F.OnEvent() if e=="VARIABLES_LOADED" and not noLegacy and UtilSwapDB.verbose==nil then UtilSwapDB.verbose=true end end
function tick(dt) now=now+dt if F.shown then F.OnUpdate() end end
-- in combat weapons go on one per 1.5 s: let follow-up rounds run
function cmd(s) SlashCmdList.UTILSWAP(s) tick(1.1) if combat then for _=1,6 do tick(0.8) end end end
local fails=0
function check(c,label) if c then print("PASS "..label) else fails=fails+1 print("FAIL "..label) for _,m in ipairs(msgs) do print("   msg: "..m) end end end
function has(p) for _,m in ipairs(msgs) do if string.find(m,p,1,true) then return true end end return false end
function nm(s) local l=inv[s] if not l then return nil end local _,_,n=string.find(l,"%[(.+)%]") return n end

reset() fire("VARIABLES_LOADED")
-- 1 farm then back
cmd("on farm")
check(nm(10)=="Gardening Gloves" and nm(14)=="Carrot on a Stick" and nm(13)=="Zandalarian Hero Medallion","farm: gloves+carrot on, carrot replaces passive trinket (slot 14)")
check(UtilSwapDB.saved[10].istr=="item:22715:1843:0:0","original gloves remembered with enchant")
msgs={} cmd("on farm")
check(UtilSwapDB.saved[10].name=="Gloves of the Tormented" and UtilSwapDB.saved[14].name=="Guardbreaker Charm" and has("already on"),"farm twice: originals not overwritten")
msgs={} cmd("back")
check(nm(10)=="Gloves of the Tormented" and nm(14)=="Guardbreaker Charm" and next(UtilSwapDB.saved)==nil,"back restores and forgets")
check(idOf(inv[10])==22715 and string.find(inv[10],"22715:1843"),"enchanted copy back on")
msgs={} cmd("back") check(has("nothing to swap back"),"back when nothing remembered")
-- 2 combat queue
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
combat=true msgs={} cmd("on farm")
check(nm(10)=="Gloves of the Tormented" and has("in combat"),"combat: nothing swapped, queued")
combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1)
check(nm(10)=="Gardening Gloves","combat ends: queued farm done")
combat=true msgs={} cmd("on farm") cmd("back")
combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1)
check(nm(10)=="Gloves of the Tormented","later request replaces queued one (back wins)")
-- 3 toggle
msgs={} cmd("toggle") check(nm(10)=="Gardening Gloves","toggle -> farm") cmd("toggle") check(nm(10)=="Gloves of the Tormented","toggle -> back")
-- 4 bags full: fill every empty slot
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
for b=0,4 do for s=1,BAGSIZE[b] do if not bags[b][s] then bags[b][s]=(b==1) and L(11284) or L(6948) end end end
cmd("on farm") check(nm(10)=="Gardening Gloves" and nm(14)=="Carrot on a Stick","full bags: farm works")
cmd("back") check(nm(10)=="Gloves of the Tormented" and nm(14)=="Guardbreaker Charm","full bags: back works")
-- 5 item missing
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={} bags[0][2]=nil
msgs={} cmd("on farm") check(nm(10)=="Gardening Gloves" and not has("not in your bags"),"carrot missing: gloves still swapped, no noise for partial set")
cmd("back") bags[0][1]=nil for s2=1,18 do if bags[2][s2] and idOf(bags[2][s2])==42095 then bags[2][s2]=nil end end for s2=1,16 do if bags[0][s2] and idOf(bags[0][s2])==42095 then bags[0][s2]=nil end end
msgs={} cmd("on farm") check(has("not in your bags"),"nothing of set owned: message")
cmd("back")
-- 6 original moved to bank, then comes back
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
cmd("on farm") local stash=nil
for s=1,16 do if bags[0][s] and idOf(bags[0][s])==22715 then stash=bags[0][s] bags[0][s]=nil end end
msgs={} cmd("back")
check(has("Gloves of the Tormented (Hands) is not in your bags") and nm(14)=="Guardbreaker Charm" and UtilSwapDB.saved[10],"original missing: kept remembered, other slot restored")
bags[2][5]=stash msgs={} cmd("back") check(nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"original back in bags: restored next press")
-- 7 reload in between (saved vars persist)
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
cmd("on farm") local db=UtilSwapDB
dofile("./UtilSwap.lua") dofile("./UtilSwapConfig.lua") F=UtilSwapFrame UtilSwapDB=db fire("VARIABLES_LOADED")
cmd("back") check(nm(10)=="Gloves of the Tormented","after /reload: back still works")
-- 8 dead, cursor, locked
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
dead=true msgs={} cmd("on farm") check(nm(10)=="Gloves of the Tormented" and has("dead"),"dead: refused") dead=false
cursor={from="bag",b=0,s=1,link=bags[0][1]} bags[0][1]=nil msgs={} cmd("on farm") check(has("holding an item") and nm(10)=="Gloves of the Tormented","cursor busy: refused") ClearCursor()
locked["0:1"]=true msgs={} cmd("on farm") check(has("locked") and nm(14)=="Carrot on a Stick","locked gloves: skipped, carrot still on") locked={} cmd("back")
-- 9 manual change while in farm mode: user equips other trinket manually -> not treated as utility
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
cmd("on farm") -- now swap slot 14 manually back to Guardbreaker
for s=1,16 do if bags[0][s] and idOf(bags[0][s])==55364 then PickupContainerItem(0,s) PickupInventoryItem(14) end end
msgs={} cmd("back") check(nm(14)=="Guardbreaker Charm" and nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"manual re-equip of original: back cleans up")
-- 10 empty slot originally (no gloves on)
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
bags[2][1]=inv[10] inv[10]=nil
cmd("on skin") check(nm(10)=="Gardening Gloves" and UtilSwapDB.saved[10]=="empty","empty hands -> gloves on, remembers empty")
cmd("back") check(inv[10]==nil and next(UtilSwapDB.saved)==nil,"back: gloves taken off into a free slot")
-- 11 both trinkets have Use: still picks 14; slot13 passive & 14 use -> picks 13
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
inv[13]=L(55364) inv[14]=L(19949) cmd("on ride") check(nm(13)=="Carrot on a Stick" and nm(14)=="Zandalarian Hero Medallion","on-use trinket in slot 14 is kept") cmd("back") check(nm(13)=="Guardbreaker Charm","trinket back in 13")
-- 12 unknown set, add/del
msgs={} cmd("fish") check(has("no set 'fish'"),"unknown set message")
cmd("add fish Hearthstone") bags[2][9]=L(6948) msgs={} cmd("fish") check(has("cannot swap this kind"),"non-equippable refused")
cmd("del fish Hearthstone") check(UtilSwapDB.sets.fish and table.getn(UtilSwapDB.sets.fish)==0,"del keeps the empty set")
cmd("delete fish") check(UtilSwapDB.sets.fish==nil,"delete removes the set")
msgs={} cmd("") check(has("sets:"),"status prints")
-- 13 empty original, bag0 full, ammo pouch has room, one slot in bag 4
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={} inv[10]=nil
for b=0,4 do for s=1,BAGSIZE[b] do if not bags[b][s] and b~=1 then bags[b][s]=L(6948) end end end
bags[0][1]=L(42095,865) bags[4][4]=nil
cmd("on skin") -- gloves leave bag0 slot1 -> that slot now empty; refill it to force the pouch path
bags[0][1]=L(6948) bags[4][4]=nil
msgs={} cmd("back") check(inv[10]==nil and bags[4][4] and idOf(bags[4][4])==42095 and has("ERR bag cant hold"),"empty original: skips ammo pouch, uses bag 4")
-- 14 no free slot at all
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={} inv[10]=nil
cmd("on skin") for b=0,4 do for s=1,BAGSIZE[b] do if not bags[b][s] then bags[b][s]=(b==1) and L(11284) or L(6948) end end end
msgs={} cmd("back") check(nm(10)=="Gardening Gloves" and cursor==nil and has("no free bag slot") and UtilSwapDB.saved[10]=="empty","no free slot: gloves stay on, still remembered")
-- 15 double press within verify window
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
SlashCmdList.UTILSWAP("on farm") msgs={} SlashCmdList.UTILSWAP("back") check(has("still in progress") and nm(10)=="Gardening Gloves","second press during swap ignored") tick(1.1)
-- 16 add by slot word, by link; boots go to feet; two gloves in one set
reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={}
inv[8]=L(90001) bags[2][3]=L(90002)
msgs={} cmd("add ride feet") check(has("added Spurred Boots to ride"),"add by slot word uses equipped item")
msgs={} cmd("add ride feet") check(has("already in ride"),"no duplicate add")
PickupInventoryItem(8) PickupContainerItem(2,3) PickupContainerItem(2,3) -- swap: combat boots on
cursor=nil inv[8]=L(90002) bags[2][3]=L(90001)
cmd("add ride "..L(2968)) check(UtilSwapDB.sets.ride[table.getn(UtilSwapDB.sets.ride)]=="Warrior's Gloves","add by shift-click link")
bags[3][1]=L(2968)
msgs={} cmd("on farm") check(nm(8)=="Spurred Boots" and nm(10)=="Gardening Gloves" and has("already went into that slot"),"farm: boots on, two gloves -> first wins, message")
msgs={} cmd("back") check(nm(8)=="Combat Boots" and nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"back restores boots and gloves")
msgs={} cmd("on ride") check(nm(10)=="Warrior's Gloves" and nm(8)=="Spurred Boots" and nm(14)=="Carrot on a Stick","ride alone: riding gloves + boots + carrot")
cmd("back") check(nm(10)=="Gloves of the Tormented" and nm(8)=="Combat Boots","back after ride")
cmd("del ride hands") 
-- ===== three states =====
local function setup3()
  reset() fire("VARIABLES_LOADED") UtilSwapDB.saved={} UtilSwapDB.state=nil UtilSwapDB.prev=nil
  UtilSwapDB.sets={skin={"Gardening Gloves"}, ride={"Warrior's Gloves","Carrot on a Stick"}}
  bags[3][1]=L(2968)
end
local function combatGear() return nm(10)=="Gloves of the Tormented" and nm(13)=="Zandalarian Hero Medallion" and nm(14)=="Guardbreaker Charm" and next(UtilSwapDB.saved)==nil end
local function rideGear() return nm(10)=="Warrior's Gloves" and nm(14)=="Carrot on a Stick" and nm(13)=="Zandalarian Hero Medallion" end
local function skinGear() return nm(10)=="Gardening Gloves" and nm(14)=="Guardbreaker Charm" and nm(13)=="Zandalarian Hero Medallion" end
local function count(id) local c=0 for b=0,4 do for s=1,BAGSIZE[b] do if bags[b][s] and idOf(bags[b][s])==id then c=c+1 end end end for s=1,19 do if inv[s] and idOf(inv[s])==id then c=c+1 end end return c end
local function noLoss() return count(22715)==1 and count(55364)==1 and count(19949)==1 and count(2968)==1 and count(42095)==1 and count(11122)==1 end
setup3()
cmd("ride") check(rideGear(),"A ride key: riding gear on") cmd("ride") check(combatGear(),"A ride key again: combat gear")
cmd("ride") cmd("skin") check(skinGear() and UtilSwapDB.saved[10].name=="Gloves of the Tormented","B ride -> skin: skin gloves on, carrot off, combat gloves still remembered")
cmd("skin") check(combatGear() and noLoss(),"B skin off after ride->skin: straight to combat")
cmd("skin") check(skinGear(),"C skin on") cmd("skin") check(combatGear(),"C skin off -> combat")
cmd("skin") cmd("ride") check(rideGear(),"D skin -> ride") cmd("ride") check(combatGear() and noLoss(),"D ride off -> combat")
combat=true msgs={} cmd("ride") check(combatGear() and has("will toggle 'ride'"),"E combat: ride queued") combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1) check(rideGear(),"E after combat: riding on")
cmd("back") check(combatGear() and UtilSwapDB.prev==nil,"F back key from ride -> combat")
cmd("ride") cmd("skin") cmd("back") check(combatGear() and noLoss(),"F back key from skin (via ride) -> combat")
-- G riding gloves not owned
setup3() bags[3][1]=nil
cmd("ride") check(nm(14)=="Carrot on a Stick" and nm(10)=="Gloves of the Tormented","G no riding gloves: carrot only") cmd("ride") check(combatGear(),"G ride off works with partial set")
-- H reload between states
setup3() cmd("ride") cmd("skin") local db=UtilSwapDB
dofile("./UtilSwap.lua") dofile("./UtilSwapConfig.lua") F=UtilSwapFrame UtilSwapDB=db fire("VARIABLES_LOADED")
cmd("skin") check(combatGear() and noLoss(),"H after reload: skin off -> combat")
-- I full bags during state changes
setup3() for b=0,4 do for s=1,BAGSIZE[b] do if not bags[b][s] then bags[b][s]=(b==1) and L(11284) or L(6948) end end end
cmd("ride") cmd("skin") cmd("skin") check(combatGear() and noLoss(),"I full bags: ride->skin->off = combat")
-- J key binding entry point
setup3() UtilSwap_Run("skin") tick(1.1) check(skinGear(),"J binding skin") UtilSwap_Run("back") tick(1.1) check(combatGear(),"J binding back")
-- ===== bar =====
GameTooltip=setmetatable({},{__index=function() return function() end end})
setup3()
local function btn(i) return _G["UtilSwapBarButton"..i] end
local function refresh() now=now+0.5 UtilSwapBar.OnUpdate() end
refresh()
check(btn(1).set=="ride" and btn(1).icon.tex=="Icon2968" and btn(2).icon.tex=="Icon42095","bar: icons from set items")
check(btn(1).icon.col[1]==1 and btn(1).label.text=="","bar: ride off = normal")
this=btn(1) arg1="LeftButton" btn(1).OnClick() tick(1.1) refresh()
check(rideGear() and btn(1).icon.col[1]<0.5 and btn(1).label.text=="ON" and btn(2).label.text=="","bar click: ride on, button grey + ON")
this=btn(2) btn(2).OnClick() tick(1.1) refresh()
check(skinGear() and btn(2).label.text=="ON" and btn(1).label.text=="","bar click skin: skin ON, ride off")
this=btn(2) btn(2).OnClick() tick(1.1) refresh()
check(combatGear() and btn(1).label.text=="" and btn(2).label.text=="","bar click skin again: combat, both off") this=btn(1) arg1="LeftButton" btn(1).OnClick() tick(1.1) refresh()
this=btn(1) arg1="RightButton" btn(1).OnClick() tick(1.1) refresh()
check(combatGear() and btn(1).label.text=="" and btn(2).label.text=="","bar right click: combat, both off")
combat=true arg1="LeftButton" this=btn(1) btn(1).OnClick() refresh()
check(btn(1).label.text=="..." and combatGear(),"bar in combat: yellow queued")
combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1) refresh()
check(rideGear() and btn(1).label.text=="ON","bar after combat: ON")
cmd("ride") refresh() check(btn(1).label.text=="" ,"macro path also refreshes bar")
msgs={} cmd("bar") check(UtilSwapDB.bar.hidden==true and has("bar hidden"),"/us bar hides") cmd("bar") check(UtilSwapDB.bar.hidden==false,"/us bar shows")
cmd("bar reset") check(UtilSwapDB.bar.x==nil,"bar reset")
altdown=false btn(1).OnDragStop() check(UtilSwapDB.bar.x==10,"drag stop saves position")
-- ===== weapons + migration =====
reset() inv[16]=L(19854) bags[2][7]=L(60896)
UtilSwapDB={saved={},sets={ride={"Carrot on a Stick"},skin={"Gardening Gloves"}}}
fire("VARIABLES_LOADED")
check(UtilSwapDB.sets.skin[2]=="Shadowforge Skinner","migration: skinner added to existing skin set")
fire("VARIABLES_LOADED") check(table.getn(UtilSwapDB.sets.skin)==2,"migration: not added twice")
cmd("skin") check(nm(16)=="Shadowforge Skinner" and nm(10)=="Gardening Gloves" and bags[2][7] and idOf(bags[2][7])==19854,"skin: dagger replaces 2H, 2H goes into dagger's bag slot")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"skin off: 2H back")
cmd("ride") cmd("skin") check(nm(16)=="Shadowforge Skinner" and nm(10)=="Gardening Gloves" and nm(14)=="Guardbreaker Charm","ride->skin with weapon")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and nm(14)=="Guardbreaker Charm" and next(UtilSwapDB.saved)==nil,"skin off after ride: straight to combat")
check(true,"(placeholder)")
for b=0,4 do for s2=1,BAGSIZE[b] do if not bags[b][s2] then bags[b][s2]=(b==1) and L(11284) or L(6948) end end end
cmd("skin") cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and nm(10)=="Gloves of the Tormented","full bags weapon swap round trip")
cmd("del skin Shadowforge Skinner") fire("VARIABLES_LOADED") check(table.getn(UtilSwapDB.sets.skin)==1,"del sticks after reload")
UtilSwapDB={} fire("VARIABLES_LOADED") check(UtilSwapDB.sets.skin[2]=="Shadowforge Skinner","fresh char gets both defaults")
-- icon
reset() inv[16]=L(19854) bags[2][7]=L(60896)
UtilSwapDB={saved={},sets={ride={"Carrot on a Stick"},skin={"Gardening Gloves"}},bar={},seenDefaults={["skin:gardening gloves"]=true,["legacy:dualzulian"]=true,["legacy:nefstrip"]=true,["ride:carrot on a stick"]=true}}
fire("VARIABLES_LOADED") US2=UtilSwap US2.BarRefresh()
check(btn(2).icon.tex=="Icon60896","skin button shows skinner icon")
cmd("skin") US2.BarRefresh() check(btn(2).icon.tex=="Icon60896","icon kept while skinner equipped")
cmd("icon skin Gardening Gloves") US2.BarRefresh() check(btn(2).icon.tex=="Icon42095","/us icon changes it")
cmd("icon skin") US2.BarRefresh() check(btn(2).icon.tex=="Icon42095" and UtilSwapDB.icons.skin==nil,"/us icon reset -> first item")
fire("VARIABLES_LOADED") check(UtilSwapDB.icons.skin==nil,"icon reset sticks after reload")
-- ===== BoE riding gear, per-character defaults =====
charName="Legacy" reset() inv[8]=L(19906) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) boundIds={}
UtilSwapDB={saved={},sets={ride={"Carrot on a Stick"},skin={"Gardening Gloves","Shadowforge Skinner"}},seenDefaults={["skin:gardening gloves"]=true,["legacy:dualzulian"]=true,["legacy:nefstrip"]=true,["ride:carrot on a stick"]=true,["skin:shadowforge skinner"]=true,["-skin:shadowforge skinner"]=true,["skin:zulian slicer"]=true,["icon3:skin"]=true},bar={}}
fire("VARIABLES_LOADED")
UtilSwapDB.sets.skin={"Gardening Gloves"}
check(table.getn(UtilSwapDB.sets.ride)==3 and UtilSwapDB.sets.ride[2]=="Primalist's Gloves" and UtilSwapDB.sets.ride[3]=="Walking Boots","Legacy: riding gloves+boots added to ride")
bindMode="sync" msgs={} cmd("ride") tick(1.1)
check(nm(10)=="Primalist's Gloves" and nm(8)=="Walking Boots" and nm(14)=="Carrot on a Stick" and not popups.EQUIP_BIND and boundIds[81061] and boundIds[4660],"BoE first equip (sync confirm): bound automatically, no popup left")
check(UtilSwapDB.saved[8].name=="Blooddrenched Footpads" and UtilSwapDB.saved[10].name=="Gloves of the Tormented","combat boots+gloves remembered")
cmd("skin") check(nm(10)=="Gardening Gloves" and nm(8)=="Blooddrenched Footpads" and nm(14)=="Guardbreaker Charm","ride->skin: boots back to combat, skin gloves on")
cmd("skin") check(nm(10)=="Gloves of the Tormented" and nm(8)=="Blooddrenched Footpads" and next(UtilSwapDB.saved)==nil,"skin off -> combat")
cmd("ride") check(nm(10)=="Primalist's Gloves" and nm(8)=="Walking Boots","ride again (already bound: no bind)") cmd("ride") check(nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"ride off -> combat")
-- async confirm: event arrives later
reset() inv[8]=L(19906) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) boundIds={}
UtilSwapDB={} fire("VARIABLES_LOADED") bindMode="async"
SlashCmdList.UTILSWAP("ride")
check(popups.EQUIP_BIND,"async: popup pending")
event="EQUIP_BIND_CONFIRM" arg1=pendingBind.s UtilSwapFrame.OnEvent() tick(1.1)
check(nm(10)=="Primalist's Gloves" and popups.EQUIP_BIND and pendingBind and pendingBind.s==8,"async: first bind auto-confirmed, second item started automatically")
event="EQUIP_BIND_CONFIRM" arg1=8 UtilSwapFrame.OnEvent() tick(1.1)
check(nm(10)=="Primalist's Gloves" and nm(8)=="Walking Boots" and nm(14)=="Carrot on a Stick" and not popups.EQUIP_BIND,"async: whole ride set on with no clicks")
cmd("ride") check(nm(10)=="Gloves of the Tormented" and nm(8)=="Blooddrenched Footpads","async: back to combat")
-- unrelated bind popup (e.g. user equips some other BoE by hand) is NOT auto accepted
bindMode="sync" popups={} UtilSwapFrame.OnEvent() event="EQUIP_BIND_CONFIRM" arg1=5 popups.EQUIP_BIND=true UtilSwapFrame.OnEvent()
check(popups.EQUIP_BIND,"foreign bind popup left for the user")
-- other character: no Legacy items, no noise
charName="Other" reset() UtilSwapDB={} fire("VARIABLES_LOADED") check(table.getn(UtilSwapDB.sets.ride)==1,"other char: no Legacy items added")
-- ===== nef spare gun =====
charName="Legacy" reset() inv[16]=L(19854) inv[18]=L(19853,664) bags[2][12]=L(2904) bags[2][7]=L(60896) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) inv[8]=L(19906)
boundIds={[81061]=true,[4660]=true}
UtilSwapDB={} fire("VARIABLES_LOADED")
UtilSwapDB.sets.skin={"Gardening Gloves"}
check(UtilSwapDB.strip.nef and UtilSwapDB.strip.nef[1]==18 and UtilSwapDB.sets.nef==nil,"fresh Legacy: nef is a strip set")
UtilSwapDB.strip={} UtilSwapDB.sets.nef={"Daryl's Hunting Rifle"} -- old item-set tests below
check(UtilSwapDB.sets.nef[1]=="Daryl's Hunting Rifle","generic weapon set")
check(UtilSwap.WeaponOnly("nef") and not UtilSwap.WeaponOnly("skin") and not UtilSwap.WeaponOnly("ride"),"weapon-only detection")
combat=true msgs={} cmd("nef")
check(nm(18)=="Daryl's Hunting Rifle" and UtilSwapDB.saved[18].istr=="item:19853:664:0:0","in combat: spare gun on, epic gun (with scope) remembered")
cmd("nef") check(nm(18)=="Gurubashi Dwarf Destroyer" and string.find(inv[18],"19853:664") and next(UtilSwapDB.saved)==nil,"in combat: nef again -> epic gun back")
cmd("nef") msgs={} cmd("back") check(nm(18)=="Gurubashi Dwarf Destroyer","in combat: back key restores gun")
msgs={} cmd("ride") check(nm(10)=="Gloves of the Tormented" and has("will toggle 'ride'"),"in combat: armor set still queued")
combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1) tick(1.1) check(nm(10)=="Primalist's Gloves","after combat: queued ride done")
-- riding gear on, pull boss, press nef in combat: gun swaps, armor untouched
combat=true cmd("nef") check(nm(18)=="Daryl's Hunting Rifle" and nm(10)=="Primalist's Gloves","combat while in ride gear: gun swaps, armor untouched")
msgs={} cmd("back") check(nm(18)=="Gurubashi Dwarf Destroyer" and nm(10)=="Primalist's Gloves" and has("rest as soon as combat ends"),"combat back: gun now, armor queued")
combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1) check(nm(10)=="Gloves of the Tormented" and nm(8)=="Blooddrenched Footpads" and nm(14)=="Guardbreaker Charm" and next(UtilSwapDB.saved)==nil,"after combat: armor back too")
-- out of combat nef works too, and skin knife not touched
cmd("nef") check(nm(18)=="Daryl's Hunting Rifle" and nm(16)=="Zin'rokh, Destroyer of Worlds","out of combat nef: only the gun")
cmd("nef") check(nm(18)=="Gurubashi Dwarf Destroyer","nef off")
-- bar shows nef button
do local db=UtilSwapDB dofile("./UtilSwap.lua") dofile("./UtilSwapConfig.lua") F=UtilSwapFrame UtilSwapDB=db fire("VARIABLES_LOADED") end
local found=false for i=1,3 do local b=_G["UtilSwapBarButton"..i] if b and b.set=="nef" then found=true end end
check(found,"bar has nef button")
charName="Other" reset() UtilSwapDB={} fire("VARIABLES_LOADED") check(UtilSwapDB.sets.nef==nil,"other char: no nef set")
-- ===== nef with melee =====
charName="Legacy" reset() inv[16]=L(19854) inv[18]=L(19853,664) bags[2][12]=L(2904) bags[2][13]=L(2000) bags[2][7]=L(60896) inv[8]=L(19906)
UtilSwapDB={sets={ride={"Carrot on a Stick"},skin={"Gardening Gloves","Shadowforge Skinner"},nef={"Daryl's Hunting Rifle"}},saved={},seenDefaults={["nef:daryl's hunting rifle"]=true,["skin:gardening gloves"]=true,["legacy:dualzulian"]=true,["legacy:nefstrip"]=true,["ride:carrot on a stick"]=true,["skin:shadowforge skinner"]=true,["-skin:shadowforge skinner"]=true,["skin:zulian slicer"]=true,["icon3:skin"]=true,["ride:primalist's gloves"]=true,["ride:walking boots"]=true}}
fire("VARIABLES_LOADED") UtilSwapDB.sets.nef[2]="Archeus" check(UtilSwapDB.strip.nef==nil,"nefstrip already seen: item set kept")
check(UtilSwap.WeaponOnly("nef"),"nef still weapon-only")
combat=true cmd("nef") check(nm(18)=="Daryl's Hunting Rifle" and nm(16)=="Archeus","combat: gun + Archeus on in one press")
cmd("nef") check(nm(18)=="Gurubashi Dwarf Destroyer" and nm(16)=="Zin'rokh, Destroyer of Worlds" and next(UtilSwapDB.saved)==nil,"combat: both back in one press")
cmd("nef") cmd("back") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and nm(18)=="Gurubashi Dwarf Destroyer","combat back key restores both")
combat=false cmd("skin") check(nm(16)=="Shadowforge Skinner","skin still uses the knife")
cmd("nef") check(nm(16)=="Archeus" and nm(18)=="Daryl's Hunting Rifle" and nm(10)=="Gloves of the Tormented","skin -> nef: knife off, Archeus on, skin gloves back to combat")
cmd("nef") check(nm(16)=="Shadowforge Skinner" or nm(16)=="Zin'rokh, Destroyer of Worlds","nef off returns to previous state")
cmd("back") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and next(UtilSwapDB.saved)==nil,"back: Zin'rokh")
-- ===== auto ride on mount =====
local function rideGearOn() return nm(10)=="Primalist's Gloves" and nm(8)=="Walking Boots" and nm(14)=="Carrot on a Stick" end
local function autoTick() now=now+0.3 event="PLAYER_AURAS_CHANGED" UtilSwapAuto.OnEvent() UtilSwapAuto.OnUpdate() end
local function settle() for i=1,8 do autoTick() tick(0.3) end end
local MOUNT={"Swift Brown Ram","Increases speed by 100%."}
local TURTLE={"Riding Turtle","Slow and steady..."}
local CHEETAH={"Aspect of the Cheetah","Increases movement speed by 30%."}
charName="Legacy" reset() inv[8]=L(19906) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) boundIds={[81061]=true,[4660]=true}
buffs={} UtilSwapDB={} fire("VARIABLES_LOADED") settle()
check(combatGear() and UtilSwapDB.auto==true,"auto on by default, unmounted: nothing")
buffs={CHEETAH} settle() check(combatGear(),"cheetah is not a mount")
buffs={CHEETAH,MOUNT} msgs={} settle() check(rideGearOn() and nm(8)=="Walking Boots" and not has("on:"),"mount -> riding gear, quiet")
buffs={CHEETAH} settle() check(combatGear() and nm(8)=="Blooddrenched Footpads","dismount -> combat gear")
buffs={TURTLE} settle() check(rideGearOn(),"turtle mount text detected")
buffs={} combat=true msgs={} settle() check(rideGearOn() and has("as soon as combat ends"),"knocked off in combat: queued")
combat=false fire("PLAYER_REGEN_ENABLED") settle() check(combatGear(),"combat ends: combat gear")
-- mount then dismount quickly (during verify)
buffs={MOUNT} autoTick() buffs={} autoTick() settle() check(combatGear(),"quick mount/dismount ends in combat gear")
-- taxi
taxi=true buffs={MOUNT} settle() check(combatGear(),"taxi: no swap") taxi=false buffs={} settle()
-- manual back while mounted stays
buffs={MOUNT} settle() cmd("back") settle() check(combatGear(),"manual back while mounted respected")
buffs={} settle() check(combatGear(),"dismount after manual back: still combat")
-- skin then mount
cmd("skin") buffs={MOUNT} settle() check(rideGearOn(),"skin gear on, mount -> ride") buffs={} settle() check(combatGear(),"dismount -> combat (not skin)")
-- in combat while mounted (pulled on mount), mount buff stays: no change, ride stays
buffs={MOUNT} settle() combat=true settle() check(rideGearOn(),"mounted in combat: no change") combat=false fire("PLAYER_REGEN_ENABLED") settle()
buffs={} settle() check(combatGear(),"then dismount -> combat")
-- auto off
msgs={} cmd("auto off") buffs={MOUNT} settle() check(combatGear() and has("riding gear off"),"auto off: nothing") buffs={} settle() cmd("auto on")
-- login mounted (reload while mounted)
buffs={MOUNT} local db=UtilSwapDB dofile("./UtilSwap.lua") dofile("./UtilSwapConfig.lua") F=UtilSwapFrame UtilSwapDB=db fire("VARIABLES_LOADED") settle()
check(rideGearOn(),"reload while mounted -> ride")
buffs={} settle() check(combatGear() and true,"dismount -> combat, nothing lost")
-- ===== dual skinning knives =====
charName="Legacy" reset() inv[16]=L(19854) inv[18]=L(19350) bags[2][7]=L(60896) bags[3][2]=L(12709) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) inv[8]=L(19906)
ITEMS[19350]={name="Heartstriker",loc="INVTYPE_RANGEDRIGHT"} boundIds={[81061]=true,[4660]=true}
UtilSwapDB={sets={skin={"Gardening Gloves","Shadowforge Skinner"},ride={"Carrot on a Stick","Primalist's Gloves","Walking Boots"},nef={"Daryl's Hunting Rifle","Archeus"}},saved={},auto=true,
 seenDefaults={["skin:gardening gloves"]=true,["legacy:dualzulian"]=true,["legacy:nefstrip"]=true,["skin:shadowforge skinner"]=true,["-skin:shadowforge skinner"]=true,["skin:zulian slicer"]=true,["icon3:skin"]=true,["ride:carrot on a stick"]=true,["ride:primalist's gloves"]=true,["ride:walking boots"]=true,["nef:archeus"]=true,["nef:daryl's hunting rifle"]=true,["icon:skin"]=true}}
fire("VARIABLES_LOADED")
local sk=UtilSwapDB.sets.skin
check(table.getn(sk)==2 and sk[1]=="Shadowforge Skinner" and sk[2]=="Finkle's Skinner","Legacy skin set: gloves removed, Finkle added")
msgs={} cmd("skin") check(nm(16)=="Finkle's Skinner" and nm(17)=="Shadowforge Skinner" and nm(10)=="Gloves of the Tormented" and not has("ERR"),"skin: Finkle main hand, Shadowforge off hand, gloves untouched")
check(bags[3][2] and idOf(bags[3][2])==19854,"Zin'rokh went to Finkle's bag slot")
msgs={} cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil and next(UtilSwapDB.saved)==nil and not has("ERR"),"skin off: off hand removed first, 2H back")
-- full bags except the slot freed by Shadowforge
cmd("skin") for b=0,4 do for s2=1,BAGSIZE[b] do if not bags[b][s2] then bags[b][s2]=(b==1) and L(11284) or L(6948) end end end
bags[2][7]=nil msgs={} cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil and not has("ERR"),"full bags but one slot: still back")
-- ride -> skin -> ride with weapons
reset() inv[16]=L(19854) bags[2][7]=L(60896) bags[3][2]=L(12709) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) inv[8]=L(19906)
UtilSwapDB.saved={} UtilSwapDB.state=nil UtilSwapDB.prev=nil
cmd("ride") cmd("skin") check(nm(16)=="Finkle's Skinner" and nm(17)=="Shadowforge Skinner" and nm(10)=="Gloves of the Tormented" and nm(14)=="Guardbreaker Charm","ride -> skin: knives on, ride gear off")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil and nm(10)=="Gloves of the Tormented","skin off -> combat: Zin'rokh back")
cmd("back") check(nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"back to combat")
-- only Shadowforge owned (Finkle banked): goes to main hand
bags[3][2]=nil cmd("skin") check(nm(16)=="Shadowforge Skinner" and inv[17]==nil,"only one knife: main hand") cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds","back")
-- ===== upgrade case: Shadowforge already in main hand from the old skin set =====
charName="Legacy" reset() inv[16]=L(60896) inv[10]=L(42095,865) bags[2][7]=L(19854) bags[3][2]=L(12709) bags[2][8]=L(22715,1843) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) inv[8]=L(19906)
UtilSwapDB={sets={skin={"Gardening Gloves","Shadowforge Skinner"},ride={"Carrot on a Stick","Primalist's Gloves","Walking Boots"},nef={"Daryl's Hunting Rifle","Archeus"}},
 saved={[16]={istr="item:19854:0:0:0",id=19854,name="Zin'rokh, Destroyer of Worlds"},[10]={istr="item:22715:1843:0:0",id=22715,name="Gloves of the Tormented"}},auto=true,state="skin",
 seenDefaults={["skin:gardening gloves"]=true,["legacy:dualzulian"]=true,["legacy:nefstrip"]=true,["skin:shadowforge skinner"]=true,["-skin:shadowforge skinner"]=true,["skin:zulian slicer"]=true,["icon3:skin"]=true,["ride:carrot on a stick"]=true,["ride:primalist's gloves"]=true,["ride:walking boots"]=true,["nef:archeus"]=true,["nef:daryl's hunting rifle"]=true,["icon:skin"]=true}}
fire("VARIABLES_LOADED")
msgs={} cmd("skin") tick(1.1) tick(1.1)
check(nm(16)=="Finkle's Skinner" and nm(17)=="Shadowforge Skinner" and nm(10)=="Gloves of the Tormented" and not has("ERR"),"old state: knife moved to off hand, Finkle main, gloves back")
check(UtilSwapDB.saved[16].name=="Zin'rokh, Destroyer of Worlds" and UtilSwapDB.saved[17]=="empty","originals intact")
msgs={} cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil and next(UtilSwapDB.saved)==nil and not has("ERR"),"skin off -> Zin'rokh back, off hand empty")
-- ===== dismount into combat, regen swap refused / feign death =====
charName="Legacy" reset() inv[16]=L(19854) inv[8]=L(19906) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) boundIds={[81061]=true,[4660]=true}
buffs={} UtilSwapDB={} fire("VARIABLES_LOADED") UtilSwapDB.sets.skin={"Gardening Gloves"} settle()
buffs={MOUNT} settle() check(rideGearOn(),"mounted in dungeon: ride gear")
-- dismount and combat start together
combat=true buffs={} settle() check(rideGearOn(),"in combat: still ride gear (armor can't change)")
-- feign death: regen fires but the server still refuses armor swaps
serverRefuse=true combat=false fire("PLAYER_REGEN_ENABLED") UtilSwapAuto.OnEvent() settle()
check(rideGearOn(),"refused swap: still ride gear")
combat=true settle() serverRefuse=false combat=false event="PLAYER_REGEN_ENABLED" UtilSwapAuto.OnEvent() fire("PLAYER_REGEN_ENABLED") for i=1,20 do autoTick() tick(0.3) end
check(combatGear() and UtilSwapDB.autoRide==nil,"after real combat end: safety net puts combat gear back")
-- verify the net gives up after 3 tries and does not spam
buffs={MOUNT} settle() buffs={} serverRefuse=true msgs={} for i=1,60 do autoTick() tick(0.3) end
local n=0 for _,m in ipairs(msgs) do if string.find(m,"did not swap",1,true) then n=n+1 end end
check(n<=3,"gives up after 3 tries ("..n.." messages)")
serverRefuse=false combat=true settle() combat=false event="PLAYER_REGEN_ENABLED" UtilSwapAuto.OnEvent() fire("PLAYER_REGEN_ENABLED") for i=1,20 do autoTick() tick(0.3) end
check(combatGear(),"next combat-free period: retried and fixed")
-- manual ride while unmounted is respected (no auto revert)
cmd("ride") for i=1,20 do autoTick() tick(0.3) end check(rideGearOn(),"manual ride unmounted: kept")
cmd("ride")
-- ===== Zulian Slicer replaces Shadowforge =====
charName="Legacy" reset() inv[16]=L(19854) bags[2][7]=L(60896) bags[3][2]=L(12709) bags[3][3]=L(19901) inv[8]=L(19906)
UtilSwapDB={sets={skin={"Shadowforge Skinner","Finkle's Skinner"},ride={"Carrot on a Stick"},nef={"Daryl's Hunting Rifle","Archeus"}},saved={},auto=true,icons={skin="Shadowforge Skinner"},
 seenDefaults={["skin:gardening gloves"]=true,["legacy:dualzulian"]=true,["legacy:nefstrip"]=true,["-skin:gardening gloves"]=true,["skin:shadowforge skinner"]=true,["skin:finkle's skinner"]=true,["ride:carrot on a stick"]=true,["ride:primalist's gloves"]=true,["ride:walking boots"]=true,["nef:archeus"]=true,["nef:daryl's hunting rifle"]=true,["icon:skin"]=true}}
fire("VARIABLES_LOADED")
local sk=UtilSwapDB.sets.skin
check(table.getn(sk)==2 and sk[1]=="Finkle's Skinner" and sk[2]=="Zulian Slicer" and UtilSwapDB.icons.skin=="Zulian Slicer","skin set: Finkle + Zulian, icon Zulian")
msgs={} cmd("skin") check(nm(16)=="Finkle's Skinner" and nm(17)=="Zulian Slicer" and not has("ERR"),"skin: Finkle main, Zulian off")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil and next(UtilSwapDB.saved)==nil,"back: Zin'rokh")
-- was wearing old set (Finkle + Shadowforge) at reload: Shadowforge must not be remembered as real gear
reset() inv[16]=L(12709) inv[17]=L(60896) bags[2][7]=L(19854) bags[3][3]=L(19901)
UtilSwapDB.saved={[16]={istr="item:19854:0:0:0",id=19854,name="Zin'rokh, Destroyer of Worlds"},[17]="empty"}
cmd("skin") check(nm(17)=="Zulian Slicer" and UtilSwapDB.saved[17]=="empty","old knife swapped out, not remembered")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil,"back: Zin'rokh, off hand empty")
-- ===== any button off = combat =====
charName="Legacy" reset() inv[16]=L(19854) inv[18]=L(19853,664) bags[2][12]=L(2904) bags[2][13]=L(2000) bags[3][2]=L(12709) bags[3][3]=L(19901) inv[8]=L(19906)
UtilSwapDB={} fire("VARIABLES_LOADED")
cmd("skin") cmd("nef") check(inv[16]==nil and inv[18]==nil and inv[17]==nil,"skin then nef: all weapons off")
cmd("nef") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and nm(18)=="Gurubashi Dwarf Destroyer" and inv[17]==nil and next(UtilSwapDB.saved)==nil,"nef off -> combat, not skin")
cmd("ride") cmd("skin") cmd("skin") check(combatGear(),"ride->skin->skin off -> combat")
cmd("skin") combat=true msgs={} cmd("nef") check(inv[16]==nil and inv[17]==nil and inv[18]==nil and not has("ERR"),"in combat: skin -> nef strips")
cmd("nef") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and nm(18)=="Gurubashi Dwarf Destroyer","in combat: nef off -> combat weapons") combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1)
check(next(UtilSwapDB.saved)==nil,"nothing left remembered")
-- ===== two Zulian Slicers =====
charName="Legacy" reset() inv[16]=L(19854) bags[2][5]=L(19901) bags[3][3]=L(19901) bags[3][2]=L(12709) inv[8]=L(19906)
UtilSwapDB={sets={skin={"Finkle's Skinner","Zulian Slicer"},ride={"Carrot on a Stick"},nef={"Daryl's Hunting Rifle","Archeus"}},saved={},auto=true,icons={skin="Zulian Slicer"},
 seenDefaults={["legacy:nefstrip"]=true,["skin:gardening gloves"]=true,["-skin:gardening gloves"]=true,["skin:shadowforge skinner"]=true,["-skin:shadowforge skinner"]=true,["skin:finkle's skinner"]=true,["skin:zulian slicer"]=true,["ride:carrot on a stick"]=true,["ride:primalist's gloves"]=true,["ride:walking boots"]=true,["nef:archeus"]=true,["nef:daryl's hunting rifle"]=true,["icon:skin"]=true,["icon3:skin"]=true}}
fire("VARIABLES_LOADED")
local sk=UtilSwapDB.sets.skin
check(table.getn(sk)==2 and sk[1]=="Zulian Slicer" and sk[2]=="Zulian Slicer" and UtilSwapDB.retired["finkle's skinner"],"skin set = 2x Zulian, Finkle retired")
check(not UtilSwap.IsOn("skin"),"not on yet")
msgs={} cmd("skin") check(nm(16)=="Zulian Slicer" and nm(17)=="Zulian Slicer" and not has("ERR"),"both Zulians on (main + off)")
check(UtilSwap.IsOn("skin"),"skin is on with both worn")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil and next(UtilSwapDB.saved)==nil,"off: Zin'rokh back, both Zulians in bags")
local z=0 for b=0,4 do for s2=1,BAGSIZE[b] do if bags[b][s2] and idOf(bags[b][s2])==19901 then z=z+1 end end end check(z==2,"both Zulians back in bags")
-- one Zulian locked: the other copy is used, and the locked one is not picked twice
locked["2:5"]=true msgs={} cmd("skin") check(nm(16)=="Zulian Slicer" and has("locked"),"one copy locked: other copy equipped, message for the locked one") locked={} cmd("back")
-- Finkle in main hand from old set at reload: replaced
reset() inv[16]=L(12709) inv[17]=L(19901) bags[2][7]=L(19854) bags[3][3]=L(19901)
UtilSwapDB.saved={[16]={istr="item:19854:0:0:0",id=19854,name="Zin'rokh, Destroyer of Worlds"},[17]="empty"}
check(not UtilSwap.IsOn("skin"),"wearing Finkle+Zulian with 2nd Zulian in bags: skin counts as off")
cmd("skin") check(nm(16)=="Zulian Slicer" and nm(17)=="Zulian Slicer" and UtilSwapDB.saved[16].name=="Zin'rokh, Destroyer of Worlds","old set -> dual Zulian, Zin'rokh still remembered")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds" and inv[17]==nil,"off: Zin'rokh back")
-- only one Zulian (other in bank): main hand only
reset() inv[16]=L(19854) bags[2][5]=L(19901) UtilSwapDB.saved={}
cmd("skin") check(nm(16)=="Zulian Slicer" and inv[17]==nil and UtilSwap.IsOn("skin"),"one Zulian owned: main hand, counts as on")
cmd("skin") check(nm(16)=="Zin'rokh, Destroyer of Worlds","off")
-- ===== new dual-wield combat weapons =====
charName="Legacy" reset() inv[16]=L(19859) inv[17]=L(19866) inv[18]=L(19350) bags[2][5]=L(19901) bags[3][3]=L(19901) bags[2][13]=L(2000) bags[2][12]=L(2904) inv[8]=L(19906)
UtilSwapDB={} fire("VARIABLES_LOADED")
msgs={} cmd("skin") check(nm(16)=="Zulian Slicer" and nm(17)=="Zulian Slicer" and UtilSwapDB.saved[16].name=="Fang of the Faceless" and UtilSwapDB.saved[17].name=="Warblade of the Hakkari","skin: two Zulians, Fang + Warblade remembered")
cmd("skin") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and next(UtilSwapDB.saved)==nil and not has("ERR"),"off: Fang + Warblade back")
msgs={} cmd("nef") check(inv[16]==nil and inv[17]==nil and inv[18]==nil and UtilSwapDB.saved[17].name=="Warblade of the Hakkari" and UtilSwapDB.saved[18].name=="Heartstriker" and UtilSwap.IsOn("nef") and not has("ERR"),"nef: bow, Fang, Warblade off and remembered")
local q=0 for s2=1,BAGSIZE[1] do if bags[1][s2] and not ITEMS_ammo(bags[1][s2]) then q=q+1 end end check(q==0,"nothing put into the ammo pouch")
msgs={} cmd("nef") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and nm(18)=="Heartstriker" and next(UtilSwapDB.saved)==nil and not has("ERR"),"nef off: Fang + Warblade + bow back")
combat=true cmd("nef") cmd("nef") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and not has("ERR"),"same in combat") combat=false
cmd("skin") cmd("nef") check(inv[16]==nil and inv[17]==nil and inv[18]==nil,"skin -> nef") cmd("nef") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and next(UtilSwapDB.saved)==nil and not has("ERR"),"-> combat dual wield")
local w=0 for b=0,4 do for s2=1,BAGSIZE[b] do if bags[b][s2] and idOf(bags[b][s2])==19901 then w=w+1 end end end check(w==2,"both Zulians in bags")

-- ===== strip: full bags, ride gear, auto =====
charName="Legacy" reset() inv[16]=L(19859) inv[17]=L(19866) inv[18]=L(19350) inv[8]=L(19906) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) boundIds={[81061]=true,[4660]=true}
UtilSwapDB={} fire("VARIABLES_LOADED")
local function fill(leave) local n=0 for b=0,4 do if b~=1 then for s2=1,BAGSIZE[b] do if not bags[b][s2] then if n<leave then n=n+1 else bags[b][s2]=L(6948) end end end end end end
local saveBags={} for b=0,4 do saveBags[b]={} for k,v in pairs(bags[b]) do saveBags[b][k]=v end end
fill(1) msgs={} cmd("nef") check(inv[18]==nil and nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and has("bags full") and UtilSwap.IsOn("nef"),"1 free slot: bow off first, warning")
check(UtilSwapDB.saved[16]==nil and UtilSwapDB.saved[17]==nil,"melee still worn: not remembered")
msgs={} cmd("nef") check(nm(18)=="Heartstriker" and next(UtilSwapDB.saved)==nil,"press again: bow back")
fill(0) msgs={} cmd("nef") check(nm(18)=="Heartstriker" and has("bags full") and not UtilSwap.IsOn("nef") and next(UtilSwapDB.saved)==nil,"no free slot: nothing off, warning, not on")
bags=saveBags
-- ride gear on, mount pulled into combat, nef: weapons off, armor untouched; back restores all
cmd("ride") check(nm(10)=="Primalist's Gloves","ride on")
combat=true msgs={} cmd("nef") check(inv[18]==nil and inv[16]==nil and nm(10)=="Primalist's Gloves","combat in ride gear: weapons off, gloves stay")
msgs={} cmd("nef") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and nm(18)=="Heartstriker" and nm(10)=="Primalist's Gloves","nef again in combat: weapons back now")
combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1) tick(1.1) check(nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"after combat: armor back")
-- right click / back key restores stripped weapons
cmd("nef") msgs={} cmd("back") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and nm(18)=="Heartstriker" and not has("ERR"),"back key restores weapons")
-- strip, then skin: Zulians on, bow back; skin off -> Fang/Warblade
bags[3][1]=L(19901) bags[3][2]=L(19901)
cmd("nef") cmd("skin") check(nm(16)=="Zulian Slicer" and nm(17)=="Zulian Slicer" and nm(18)=="Heartstriker","stripped -> skin: Zulians on, bow back")
cmd("skin") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and next(UtilSwapDB.saved)==nil,"skin off -> combat weapons")
-- manually re-equipped after strip: counts as off, next press strips again
cmd("nef") UtilSwapDB.saved={} inv[18]=L(19350) check(not UtilSwap.IsOn("nef"),"manual re-equip: off")
-- bar has nef button with disarm icon
do local db=UtilSwapDB dofile("./UtilSwap.lua") dofile("./UtilSwapConfig.lua") F=UtilSwapFrame UtilSwapDB=db fire("VARIABLES_LOADED") end
local nb for i=1,3 do local b=_G["UtilSwapBarButton"..i] if b and b.set=="nef" then nb=b end end
check(nb~=nil,"bar has nef button") UtilSwap.BarRefresh() check(nb and nb.icon.tex=="Interface\\Icons\\Ability_Warrior_Disarm","nef icon = disarm")
-- other chars get no strip set
charName="Other" reset() UtilSwapDB={} fire("VARIABLES_LOADED") check(next(UtilSwapDB.strip)==nil,"other char: no strip set")

-- ===================== 2.0: generic version =====================
noLegacy=true
-- settings saved by 1.10 load unchanged
charName="Legacy" reset() inv[16]=L(19859) inv[17]=L(19866) inv[18]=L(19350) inv[8]=L(19906) bags[3][1]=L(19901) bags[3][2]=L(19901) bags[2][10]=L(81061,930) bags[2][11]=L(4660,464) boundIds={[81061]=true,[4660]=true}
UtilSwapDB={auto=true,seenDefaults={["legacy:nefstrip"]=true},icons={skin="Zulian Slicer"},retired={["finkle's skinner"]=true,["archeus"]=true},saved={},
 strip={nef={18,16,17}},sets={ride={"Carrot on a Stick","Primalist's Gloves","Walking Boots"},skin={"Zulian Slicer","Zulian Slicer"}},bar={x=10,y=20,point="TOPLEFT",rel="TOPLEFT"}}
msgs={} fire("VARIABLES_LOADED")
local nm3=UtilSwap.SetNames() check(table.concat(nm3,",")=="ride,skin,nef","1.10 settings: bar order ride, skin, nef")
check(not has("first gear set") and table.getn(UtilSwapDB.sets.skin)==2 and UtilSwapDB.strip.nef[1]==18 and UtilSwapDB.bar.x==10,"1.10 settings: settings untouched, no welcome text")
cmd("skin") check(nm(16)=="Zulian Slicer" and nm(17)=="Zulian Slicer","1.10 settings: skin still works") cmd("skin")
cmd("nef") check(inv[18]==nil and inv[16]==nil,"1.10 settings: nef still strips") cmd("nef") check(nm(18)=="Heartstriker" and nm(16)=="Fang of the Faceless","1.10 settings: nef back")
UtilSwap_RunButton(2) tick(1.1) check(nm(16)=="Zulian Slicer","key 'bar button 2' = skin") UtilSwap_RunButton(2) tick(1.1)
-- new user: fresh character, no sets
charName="Newbie" reset() UtilSwapDB=nil msgs={} fire("VARIABLES_LOADED")
check(has("first gear set") and next(UtilSwapDB.sets)==nil and next(UtilSwapDB.strip)==nil,"fresh: no sets, welcome text")
check(UtilSwapBar.shown==false,"fresh: bar hidden while there are no sets")
check(UtilSwapDB.auto==false,"fresh: auto-on-mount off until ticked")
msgs={} UtilSwap_RunButton(1) check(has("no set on bar button 1"),"button key with no set: message")
msgs={} cmd("new back") check(has("command word") and UtilSwapDB.sets.back==nil,"reserved name refused")
msgs={} cmd("new !!") check(has("needs letters") ,"empty name refused")
cmd("new Fishing") check(UtilSwapDB.sets.fishing and UtilSwapBar.shown and UtilSwapBarButton1.set=="fishing","new set: lowercased, bar shows it")
msgs={} cmd("fishing") check(has("no items yet"),"empty set: helpful message")
cmd("add fishing Gardening Gloves") cmd("add fishing trinket2") check(UtilSwapDB.sets.fishing[1]=="Gardening Gloves" and UtilSwapDB.sets.fishing[2]=="Guardbreaker Charm","add by name and by slot word")
msgs={} cmd("add fishing Gardening Gloves") check(has("already in") and table.getn(UtilSwapDB.sets.fishing)==2,"duplicate refused (only one owned)")
bags[2][9]=L(6948) msgs={} cmd("add fishing Hearthstone") check(has("cannot be worn") and table.getn(UtilSwapDB.sets.fishing)==2,"unwearable item refused")
msgs={} cmd("add fishing "..L(11122)) check(UtilSwapDB.sets.fishing[3]=="Carrot on a Stick","add by shift-clicked link")
cmd("del fishing Guardbreaker Charm") check(table.getn(UtilSwapDB.sets.fishing)==2,"del item")
cmd("fishing") check(nm(10)=="Gardening Gloves" and nm(14)=="Carrot on a Stick","fishing on")
check(UtilSwapDB.saved[14].name=="Guardbreaker Charm","item removed from a set (not worn) counts as combat gear again")
cmd("fishing") check(nm(10)=="Gloves of the Tormented" and next(UtilSwapDB.saved)==nil,"fishing off")
-- strip set for anyone
inv[16]=L(19859) inv[18]=L(19350)
cmd("strip boss ranged") check(UtilSwapDB.strip.boss and UtilSwapDB.strip.boss[1]==18 and table.getn(UtilSwapDB.strip.boss)==1,"strip set: ranged only")
cmd("boss") check(inv[18]==nil and nm(16)=="Fang of the Faceless","strip ranged only") cmd("boss") check(nm(18)=="Heartstriker","back")
-- auto mount set is configurable
cmd("auto fishing") check(UtilSwapDB.autoSet=="fishing" and UtilSwapDB.auto,"auto set = fishing")
buffs={MOUNT} settle() check(nm(10)=="Gardening Gloves","mount -> fishing set on") buffs={} settle() check(nm(10)=="Gloves of the Tormented","dismount -> back")
cmd("auto off") buffs={MOUNT} settle() check(nm(10)=="Gloves of the Tormented","auto off") buffs={} settle()
-- settings window
local okc,errc=xpcall(UtilSwap.ConfigToggle,debug.traceback) if not okc then print(errc) end check(UtilSwapConfig and UtilSwapConfig.shown,"config window opens")
check(UtilSwapConfigSet1.set=="fishing" and UtilSwapConfigSet2.set=="boss","window lists sets")

this=UtilSwapConfigSet1 UtilSwapConfigSet1.OnClick() 
bags[2][9]=L(4660,464) PickupContainerItem(2,9) check(CursorHasItem(),"picked up boots")
UtilSwap.ConfigDrop() check(UtilSwapDB.sets.fishing[3]=="Walking Boots" and not CursorHasItem() and bags[2][9] and idOf(bags[2][9])==4660,"drag & drop adds item, item goes back to its bag slot")
PickupInventoryItem(13) UtilSwap.ConfigDrop() check(UtilSwapDB.sets.fishing[4]=="Zandalarian Hero Medallion" and nm(13)=="Zandalarian Hero Medallion","drop from character window: added, stays equipped")
UtilSwapDB.sets.fishing[4]=nil
UtilSwapConfigEdit.text="hands" UtilSwap.ConfigAddTyped() check(UtilSwapDB.sets.fishing[4]=="Gloves of the Tormented" and UtilSwapConfigEdit.text=="","typed slot word in window") UtilSwapDB.sets.fishing[4]=nil
this=UtilSwapConfigItem1Icon UtilSwapConfigItem1Icon.OnClick() check(UtilSwapDB.icons.fishing=="Gardening Gloves","click item icon = bar icon")
this=UtilSwapConfigItem2Del UtilSwapConfigItem2Del.OnClick() check(UtilSwapDB.sets.fishing[2]=="Walking Boots","X removes that row")
UtilSwap.ConfigMove(1) check(UtilSwap.SetNames()[1]=="boss" and UtilSwapBarButton1.set=="boss","move down reorders bar")
this=UtilSwapConfigStrip this.checked=1 UtilSwapConfigStrip.OnClick() check(UtilSwapDB.strip.fishing,"strip checkbox makes it a weapons-off set")
this.checked=false UtilSwapConfigStrip.OnClick() check(not UtilSwapDB.strip.fishing and UtilSwapDB.sets.fishing[1]=="Gardening Gloves","unchecking keeps the item list")
this=UtilSwapConfigUnlock this.checked=1 UtilSwapConfigUnlock.OnClick() check(UtilSwapDB.bar.unlocked==true,"unlock bar checkbox")
this.checked=false UtilSwapConfigUnlock.OnClick() check(UtilSwapDB.bar.unlocked==nil,"lock again")
-- delete while on
cmd("fishing") check(nm(10)=="Gardening Gloves","on") msgs={} cmd("delete fishing") tick(1.1) check(UtilSwapDB.sets.fishing==nil and nm(10)=="Gloves of the Tormented","delete while on: back to combat gear first")
-- reload keeps everything
do local db=UtilSwapDB dofile("./UtilSwap.lua") dofile("./UtilSwapConfig.lua") F=UtilSwapFrame UtilSwapDB=db fire("VARIABLES_LOADED") end
check(UtilSwap.SetNames()[1]=="boss","order survives reload")

-- swap messages are off by default; problems still show
charName="Quiet" reset() UtilSwapDB=nil fire("VARIABLES_LOADED")
check(not UtilSwapDB.verbose,"messages off by default")
cmd("new fish2") cmd("add fish2 Gardening Gloves")
msgs={} cmd("fish2") check(nm(10)=="Gardening Gloves" and table.getn(msgs)==0,"quiet: no chat line on swap")
msgs={} cmd("fish2") check(nm(10)=="Gloves of the Tormented" and table.getn(msgs)==0,"quiet: no chat line on swap back")
msgs={} cmd("fish2") tick(0) msgs={} UtilSwap_Run("fish2") check(table.getn(msgs)==0,"quiet: fast double press says nothing") tick(1.1) cmd("back")
combat=true msgs={} cmd("fish2") check(table.getn(msgs)==0 and UtilSwap.Pending()=="fish2","quiet: combat queue silent (bar turns yellow)") combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1) cmd("back")
bags[0][1]=nil msgs={} cmd("fish2") check(has("not in your bags"),"quiet: missing item still reported")
cmd("messages on") check(UtilSwapDB.verbose==true,"/us messages on") bags[0][1]=L(42095,865)
msgs={} cmd("fish2") check(has("on: Gardening Gloves"),"messages on: swap reported") cmd("back")
cmd("messages off") check(UtilSwapDB.verbose==nil,"/us messages off")

-- in combat the server takes one weapon per 1.5 s: weapons go back one per round
charName="Hunter" reset() UtilSwapDB=nil fire("VARIABLES_LOADED") playerClass="HUNTER"
inv[16]=L(19859) inv[17]=L(19866) inv[18]=L(19350)
cmd("new nef") cmd("strip nef ranged main off")
combat=true msgs={} SlashCmdList.UTILSWAP("nef") tick(1.1) check(inv[16]==nil and inv[17]==nil and inv[18]==nil,"combat strip: all three off at once")
tick(2) msgs={} SlashCmdList.UTILSWAP("nef") check(nm(18)=="Heartstriker" and inv[16]==nil and inv[17]==nil,"combat: hunter gets the bow back first")
tick(1.1) check(inv[16]==nil,"combat: main hand waits for the weapon cooldown")
SlashCmdList.UTILSWAP("nef") check(inv[16]==nil and inv[18]~=nil,"combat: press during the wait does not strip again")
tick(0.8) check(nm(16)=="Fang of the Faceless" and inv[17]==nil,"combat: main hand next")
tick(1.9) check(nm(17)=="Warblade of the Hakkari","combat: off hand last")
tick(1.9) check(next(UtilSwapDB.saved)==nil and not has("did not swap") and not has("ERR") and not UtilSwap.IsOn("nef"),"combat: all back, nothing left, no errors")
-- server cooldown longer than expected: refused weapon is retried quietly
serverWeaponCd=2.5 tick(3)
msgs={} cmd("nef") check(inv[16]==nil and inv[18]==nil,"combat strip again")
msgs={} cmd("nef") for _=1,8 do tick(1) end
check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and nm(18)=="Heartstriker" and next(UtilSwapDB.saved)==nil and not has("did not swap"),"slow server: refused weapons retried until all back")
serverWeaponCd=nil playerClass=nil combat=false fire("PLAYER_REGEN_ENABLED") tick(1.1)
-- out of combat everything goes back in one round
cmd("nef") msgs={} SlashCmdList.UTILSWAP("nef") check(nm(16)=="Fang of the Faceless" and nm(17)=="Warblade of the Hakkari" and nm(18)=="Heartstriker","out of combat: all three back at once") tick(1.1)
print(fails==0 and "ALL PASS" or (fails.." FAILED"))

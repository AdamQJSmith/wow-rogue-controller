from pathlib import Path
from os import environ
from lupa.lua51 import LuaRuntime

lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r'''
SlashCmdList={}; Constants={MacroConsts={MAX_ACCOUNT_MACROS=120,MAX_CHARACTER_MACROS=30}}
Enum={ItemClass={Consumable=0}}
local macros,slots,cvars={},{},{GamepadStanceBarOverride="3"}
TEST={macros=macros,slots=slots,cvars=cvars,combat=false,known={}}
function print(msg) TEST.message=msg end
GamepadMainActionBarFrame={PageUnit={}}
InputUtil={IsGamepadUIEnabled=function() return not TEST.noPad end}
function GetLocale() return TEST.locale or "enUS" end
function GetCursorInfo() return TEST.cursor and TEST.cursor.kind end
function GetInventoryItemID(_,i) return (TEST.gear or {})[i] end
C_Container_Stub={GetContainerNumSlots=function(bag) return bag==0 and #TEST.bags or 0 end,
    GetContainerItemID=function(_,pos) return TEST.bags[pos] end}
TEST.bags={929,8544}
TEST.items={[929]={0,1,"Restores 300 health"},[8544]={0,7,"Heals"},[117]={0,5,"Restores health. Must remain seated"},
    [4444]={15,5,'Riding'},[789]={4,0,'Activation'}}

function date() return "test" end
function InCombatLockdown() return TEST.combat end
function UnitClass() return "Rogue",TEST.class or "ROGUE" end
function UnitLevel() return 31 end
function IsPlayerSpell(id) return TEST.known[id] or false end
function GetCVar(n) return cvars[n] end
function SetCVar(n,v) cvars[n]=tostring(v) end
function CreateFrame() return {SetScript=function(self,_,fn) TEST.onEvent=fn end,RegisterEvent=function() end} end
C_Timer={After=function(_,f) f() end}
C_Spell={GetSpellInfo=function(n) return {name=n,spellID=n} end,GetSpellTexture=function(id) return id end,PickupSpell=function(id) TEST.cursor={kind="spell",id=id} end}
C_SpellBook={IsSpellInSpellBook=function(id) return TEST.known[id] or false end}
C_Container=C_Container_Stub
C_TooltipInfo={GetBagItem=function(_,pos) return {lines={{leftText=TEST.items[TEST.bags[pos]][3]}}} end}
C_Item={GetItemInfo=function(id)
local i=TEST.items[id];return "item",0,0,1,1,0,0,0,0,1,0,i[1],i[2] end,
GetItemSpell=function(id) return "Spell" end,PickupItem=function(id) TEST.cursor={kind="item",id=id} end}
C_MountJournal={GetMountIDs=function() return {} end}
function GetNumMacros() return 0,TEST.full and 30 or #macros end
function GetMacroIndexByName(n)
    if n==TEST.collision then return 1 end
    for i,m in ipairs(macros) do if m.name==n then return i+120 end end
    return 0
end
function GetMacroInfo(i)
    if i==1 then return TEST.collision,134400,"#other" end
    local m=macros[i-120]; if m then return m.name,m.icon,m.body end
end
function CreateMacro(n,icon,body,perCharacter)
    assert(not TEST.combat and perCharacter and #macros<30)
    macros[#macros+1]={name=n,icon=icon,body=body}; return #macros+120
end
function EditMacro(i,n,icon,body) assert(i>120 and not TEST.combat); macros[i-120]={name=n,icon=icon,body=body} end
function PickupMacro(i) assert(GetMacroInfo(i)); TEST.cursor={kind="macro",id=i} end
function ClearCursor() TEST.cursor=nil end
function PickupAction(s) TEST.cursor=slots[s]; slots[s]=nil end
function PlaceAction(s) local old=slots[s]; slots[s]=TEST.cursor; TEST.cursor=old end
function GetActionInfo(s) local a=slots[s]; if a then return a.kind,a.id,a.sub end end
function GetActionText(s) local a=slots[s]; if a and a.kind=="macro" then return GetMacroInfo(a.id) end end
GamepadActionBarBindingUtil={
 IsBindablePageUnitSlotID=function(u) return u>=1 and u<=32 and (u<5 or u>8) end,
 GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID=function(p,u) return 181+(p-1)*28+(u-1)-(u>8 and 4 or 0) end,
 AssignActionToGamepadStandardSlot=function(s,fn,id) assert(not TEST.combat);if TEST.fail==s then return false end; fn(id); PlaceAction(s); ClearCursor(); return true end
}
''')
root=Path(__file__).resolve().parents[1]
addon=Path(environ.get("ADAM_ADDON_ROOT",root/'AdamController'))
lua.execute((addon/'Layout.lua').read_text(encoding="utf-8-sig"))
lua.execute(r'''
local AC=AdamController
local slot=GamepadActionBarBindingUtil.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID
local function at(p,u) return TEST.slots[slot(p,u)] or {} end
local function name(p,u)
    local a=at(p,u)
    if a.kind=="macro" then return (GetMacroInfo(a.id)) end
    return a.id
end
local function press(command) SlashCmdList.ADAMCONTROLLER(command) end
local function event(key) TEST.onEvent(nil,key) end
local function eq(a,b) assert(a==b, tostring(a).." expected "..tostring(b)) end
local function message(s) assert(TEST.message:find(s,1,true),TEST.message) end
TEST.slots[181]={kind="item",id=117}
event("PLAYER_ENTERING_WORLD")
press("preview");message("spellbook")
for _,v in ipairs({"Sinister Strike","Pick Pocket","Shank","Stealth","Sprint","Kick","Sap","Gouge","Vanish",
    "Evasion","Kidney Shot","Slice and Dice","Rupture","Expose Armor","Feint","Cheap Shot","Eviscerate",
    "Throw","Elune's Light","Distract","Garrote","Ambush","Backstab","Shadowmeld","First Aid","Fishing",
    "Pick Lock","Disarm Trap","Poisons"}) do TEST.known[v]=true end
TEST.combat=true;press("install");message("combat");TEST.combat=false
TEST.cursor={kind="spell"};press("install");message("cursor");TEST.cursor=nil
TEST.class="MAGE";press("install");message("Rogues");TEST.class=nil
TEST.locale="deDE";press("install");message("English");TEST.locale=nil
TEST.noPad=true;press("preview");message("Gamepad UI");TEST.noPad=nil
local old=GamepadActionBarBindingUtil
GamepadActionBarBindingUtil=nil;press("check");message("Gamepad UI");GamepadActionBarBindingUtil=old
TEST.full=true;press("preview");message("free character");TEST.full=nil
TEST.collision="AC Blind";press("preview");message("Macro name in use")
press(" PREVIEW ");message("Macro name in use")
assert(not AdamControllerDB and #TEST.macros==0)
press("install");message("Macro name in use")
assert(not AdamControllerDB.installed and not AdamControllerDB.original)
TEST.collision=nil
press("preview");message("planned openings")
eq(TEST.slots[181].id,117);eq(#TEST.macros,0);eq(TEST.cvars.GamepadStanceBarOverride,"3")
local db=AdamControllerDB
TEST.fail=slot(2,21);press("install");message("Previous placements kept")
eq(at(1,1).id,117);eq(name(1,21),nil);assert(not db.installed)
TEST.fail=nil
press("install")
eq(db.version,2);eq(AC.audit(),84)
eq(db.original.slots[181].id,117)
eq(TEST.cvars.GamepadStanceBarOverride,"1")
eq(name(2,21),"Backstab")
eq(name(3,9),"First Aid")
for p=1,3 do
    for u=5,8 do assert(not AC.sets[p][u] and not AC.shared[u]) end
    eq(name(p,26),"Distract")
    eq(name(p,30),"Pick Pocket")
    eq(name(p,4),"Sap")
    eq(name(p,18),"Evasion")
    eq(name(p,29),nil)
end
local expected={[9]="Slice and Dice",[10]="Rupture",[11]="Expose Armor",[12]="Feint",
    [21]="Sinister Strike",[22]="Cheap Shot",[23]="Eviscerate",[24]="Throw",[28]="Elune's Light",
    [27]="Garrote",[31]="Backstab",[32]="Ambush"}
for u,spell in pairs(expected) do eq(name(1,u),spell);eq(at(1,u).kind,"spell") end
eq(name(1,15),"AC Potion")
eq(name(1,16),"AC Bandage")
eq(name(3,32),"AC Hearth")
for p=1,3 do eq(name(p,20),"AC Blind") end
local blind=GetMacroIndexByName("AC Blind")
local _,icon,body=GetMacroInfo(blind)
eq(icon,2094)
assert(body:find("reserved until learned",1,true) and not body:find("/",1,true))
eq(db.blindLearned,false)
eq(name(3,21),"Fishing")
eq(name(3,22),"Pick Lock")
eq(name(3,23),"Disarm Trap")
eq(name(3,24),"Poisons")
TEST.bags={4444,117}
event("BAG_UPDATE_DELAYED")
eq(name(1,29),"AC Mount")
assert(db.owned["AC Mount"]:find("/use [nomounted,nocombat] item:4444",1,true))
eq(name(3,31),"AC Food")
eq(name(1,15),nil)
TEST.bags={929}
C_MountJournal={GetMountIDs=function() return {1} end,GetMountInfoByID=function()
    return "Striped Nightsaber",12,45,false,true,false,false,false,false,false,true end}
event("NEW_MOUNT_ADDED")
assert(db.owned["AC Mount"]:find("/cast [nomounted,nocombat] Striped Nightsaber",1,true))
eq(name(1,15),"AC Potion")
TEST.combat=true
TEST.known.Blind=true
TEST.known.Hemorrhage=true
event("SPELLS_CHANGED")
eq(name(1,20),"AC Blind")
eq(select(3,GetMacroInfo(blind)),body)
TEST.combat=false
event("PLAYER_REGEN_ENABLED")
for p=1,3 do eq(name(p,20),"AC Blind") end
eq(GetMacroIndexByName("AC Blind"),blind)
eq(select(3,GetMacroInfo(blind)),"#showtooltip Blind\n/stopattack\n/cast Blind")
eq(db.blindLearned,true)
eq(name(1,21),"Hemorrhage")
local index=GetMacroIndexByName("AC Gouge")
EditMacro(index,"AC Gouge",1,"# manual")
TEST.slots[slot(1,9)]={kind="spell",id="Other"}
TEST.slots[slot(3,21)]=nil
press("refresh")
eq(select(3,GetMacroInfo(index)),"# manual")
eq(name(1,9),"Other")
eq(name(3,21),nil)
eq(AC.audit(),82)
press("install")
eq(name(1,9),"Slice and Dice");eq(name(3,21),"Fishing")
eq(select(3,GetMacroInfo(index)),"# manual")
eq(AC.audit(),84)
press("previous")
eq(name(1,9),"Other");eq(name(3,21),nil);eq(db.installed,false)
event("PLAYER_ENTERING_WORLD");eq(name(1,9),"Other")
press("restore")
eq(at(1,1).id,117);eq(name(1,9),nil);eq(TEST.cvars.GamepadStanceBarOverride,"3")
eq(db.installed,false)
-- Preserve a player's unrelated macro and a non-spell action even on explicit install.
TEST.collision="Personal"
TEST.slots[slot(1,2)]={kind="macro",id=1}
TEST.slots[slot(1,3)]={kind="equipmentset",id=2}
press("install")
eq(name(1,2),"Personal");eq(at(1,3).kind,"equipmentset");eq(AC.audit(),82)
TEST.known.Mutilate=true;event("SPELLS_CHANGED")
eq(name(1,21),"Mutilate")
eq(name(1,2),"Personal");eq(at(1,3).kind,"equipmentset")
''')
print("PASS: first install, preview, 84 slots, macro isolation, supplies, combat deferral, rollback and both restores.")

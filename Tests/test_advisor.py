"""Run the installed Lua modules against a small, simulated Forever controller."""
from pathlib import Path
from os import environ
from lupa.lua51 import LuaRuntime

tests=Path(__file__).resolve().parent
root=Path(environ.get("ADAM_ADDON_ROOT",tests.parent/"AdamController"))
harness=r'''
AdamController={version="test"}; AdamControllerDB={installed=true}; SlashCmdList={}
local visible,rows = {},{
    [3]="Kick",[9]="Slice and Dice",[14]="Shank",[19]="Kidney Shot",
    [21]="Sinister Strike",[22]="Cheap Shot",[23]="Eviscerate",[24]="Throw",
    [27]="Garrote",[31]="Backstab",[32]="Ambush"
}
local buttons = {}
-- The live bar exposes a ranked numeric id in field two, usually no fourth field.
local ids={Kick=1767,Stealth=1785,["Slice and Dice"]=5171,Shank=1329283,["Kidney Shot"]=408,Throw=2764,
    ["Sinister Strike"]=1760,["Cheap Shot"]=1833,Eviscerate=6762,Garrote=8632,Backstab=2591,Ambush=8724}
function slot(u) return 180+u-(u>8 and 4 or 0) end
for u=1,32 do
    buttons[u]={unit=u,GetID=function(self) return slot(self.unit)+((TEST.page-1)*28) end,
        IsVisible=function(self) return self.unit~=TEST.hidden end}
end
TEST={now=100,enemy=true,energy=100,level=31,range=true,page=1,starved={},
    hp=100,rows=rows,spells={},unusable={},cd={},logs={},rank={},masks={},keys={},ids=ids,frames=0,scans=0}
local t=TEST
for name,id in pairs(ids) do t.spells[id]=name end
local function resolve(id) return t.spells[id] or id end
SECRET=setmetatable({},{__lt=function() error("secret comparison") end,
    __add=function() error("secret arithmetic") end,__div=function() error("secret division") end})
function issecretvalue(v) return v==SECRET end
function print(v) t.logs[#t.logs+1]=v end
function GetTime() return t.now end
function GetCurrentKeyBoardFocus() return t.chat end
function GetCursorInfo() return t.cursor end
function UnitIsDeadOrGhost(who) return t.dead==who end
function IsMounted() return t.mount end
function UnitExists() return t.enemy end
function UnitCanAttack() return t.enemy and not t.friendly end
function InCombatLockdown() return t.combat end
function UnitHealth() return t.hp end
function UnitHealthMax() return 100 end
function UnitClassification() return t.class end
function UnitLevel() return t.level end
function UnitClass() return "Rogue",t.playerClass or "ROGUE" end
function UnitPlayerControlled() return t.pet end
function UnitIsPlayer() return t.pvp end
function IsStealthed() return t.stealth end
function GetComboPoints() return t.points end
function UnitPower() return t.energy end
function HasFullControl() return not t.stunned end
function UnitAffectingCombat(unit) return unit=="target" and t.targetCombat end
function UnitIsUnit(a,b) return a=="targettarget" and b=="player" and t.targetingMe end
function IsInInstance() return true,t.area end
function UnitCastingInfo(unit) if unit=="target" then return t.casting,nil,nil,nil,nil,nil,nil,t.locked end end
function UnitChannelInfo(unit) if unit=="target" then return t.channel,nil,nil,nil,nil,nil,t.locked end end
function IsPlayerSpell(id)
    local name=resolve(id)
    if name=="Boot Knife" then return (t.rank[name] or 0)>0 end
    return name~=t.unknown
end
C_ClassTalents={GetActiveConfigID=function() return 7 end}
C_Traits={
    GetConfigInfo=function() return {treeIDs={4}} end,
    GetTreeNodes=function() assert(not t.combat);return {"Boot Knife","Flash of Steel","Improved Slice and Dice"} end,
    GetNodeInfo=function(_,id) return {activeRank=t.rank[id] or 0,activeEntry={entryID=id,rank=t.rank[id] or 0}} end,
    GetEntryInfo=function(_,id) return {definitionID=id} end,
    GetDefinitionInfo=function(id) return {spellID=id} end
}
Enum={PowerType={Energy=3}}
C_SpellBook={IsSpellInSpellBook=IsPlayerSpell}
C_Spell={
    GetSpellName=resolve,
    GetSpellInfo=function(id) return {name=resolve(id),spellID=ids[id] or id} end,
    IsSpellUsable=function(id)
        id=resolve(id)
        if t.restricted then return SECRET,SECRET end
        return not (t.unusable[id] or t.starved[id]),t.starved[id]
    end,
    IsSpellInRange=function(id)
        local name=resolve(id)
        if t.ranges and t.ranges[name]~=nil then return t.ranges[name] end
        if t.distant==name then return false end
        return t.range
    end,
    GetSpellCooldown=function(id) return t.cd[resolve(id)] or {duration=SECRET,startTime=SECRET} end
}
GamepadActionBarBindingUtil={
    IsBindablePageUnitSlotID=function(u) return u<5 or u>8 end,
    GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID=function(p,u)
        assert(p==1 and not t.combat); if u==1 then t.scans=t.scans+1 end;return slot(u)
    end
}
GamepadMainActionBarFrame={PageUnit={
    GetControllerActionButtonFromSlot=function(_,u) return buttons[u] end,
    IsVisible=function() return t.pageVisible~=false end,
    GetCurrentPage=function() return t.page end
}}
GamepadSharedUtility={InputBindingManager={IsOnlyCoreBindingSetActive=function() return not t.menu end}}
function GetActionInfo(s)
    for u,name in pairs(rows) do
        if slot(u)==s then
            if t.masks[u]=="secret" then return SECRET,SECRET end
            if t.masks[u]=="macro" then return "macro",ids[name] or name,"spell" end
            if t.masks[u]=="fourth" then return "spell",u,"spell",ids[name] or name end
            return "spell",ids[name] or name,"spell"
        end
    end
end
local function noop() end
function CreateFrame()
    assert(not t.combat,"frame created in combat")
    t.frames=t.frames+1
    local f={EnableMouse=function(_,v) assert(v==false) end,
        SetFrameStrata=noop,SetAlpha=noop,SetSize=noop,
        RegisterEvent=function(_,k) t.keys[k]=true end,
        RegisterUnitEvent=function(_,k,who) assert(who=="player"); t.keys[k]=true end,
        SetPoint=function(self,_,button) self.unit=button.unit end,
        SetScript=function(self,k,v) t[k]=v end,
        Show=function(self) if self.key then t.prompt=self else visible[self]=true end end,
        Hide=function(self) if self.key then t.prompt=nil else visible[self]=nil end end,
        CreateFontString=function() return {SetFont=function(self,_,size) self.size=size end,SetPoint=noop,SetTextColor=noop,
            SetText=function(self,value) self.text=value end} end,
        CreateTexture=function() return {SetSize=noop,SetAllPoints=noop,SetPoint=noop,SetColorTexture=noop,SetVertexColor=noop} end}
    if t.conditionalAPI then
        function f:SetAlpha(a) self.alpha=a end
        function f:SetAlphaFromBoolean(v,yes,no)
            assert(v==SECRET)
            self.alpha=t.simulateShield and yes or no
        end
        function f:Show() visible[self]=true end
        function f:Hide() visible[self]=nil end
    end
    return f
end
function event(...) t.OnEvent(nil,...) end
local n=0
function cast(name,token) n=n+1; event("UNIT_SPELLCAST_SUCCEEDED","player",token or ("cast"..n),ids[name] or name) end
function cmd(c) SlashCmdList.ADAMROGUEGUIDE(c) end
function expect(u,advance,color)
    t.now=t.now+(advance or 0.1)
    t.OnUpdate(nil,advance or 0.1)
    local mark=next(visible)
    if t.conditionalAPI then
        mark,t.prompt=nil,nil
        for f in pairs(visible) do
            if f.alpha~=0 then
                if f.key then assert(not t.prompt,"double prompt");t.prompt=f
                else assert(not mark,"double marker");mark=f end
            end
        end
    end
    cmd("status")
    local log=table.concat(t.logs," / ")
    assert(not log:find("Last issue"),log)
    t.logs={}
    assert(t.conditionalAPI or not mark or not next(visible,mark),"two hints")
    local waiting=t.prompt and (t.prompt.key.text=="Wait for energy" or t.prompt.key.text=="Out of range")
    local facing=t.prompt and t.prompt.key.text=="Face target"
    if waiting or facing then assert(not mark and (facing or t.combat) and AdamControllerDB.advisorKeys~="off")
    else assert((t.prompt~=nil)==(mark~=nil and AdamControllerDB.advisorKeys~="off"),"prompt and marker out of sync "..log) end
    assert((mark and mark.unit)==u,("expected %s got %s @%.1f %s"):format(tostring(u),tostring(mark and mark.unit),t.now,log))
    if color then assert(mark.tint[2]==color) end
end
'''
def client():
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.execute(harness,name="@harness")
    for file in ("Rotation.lua","Review.lua","Advisor.lua"):
        lua.execute((root/file).read_text(encoding="utf-8-sig"),name="@"+file)
    return lua

def check_manifest():
    # Load every script in the order WoW sees. No skips on the controller path.
    manifest=(root/"AdamController.toc").read_text(encoding="utf-8-sig").splitlines()
    version=next(row.split(":",1)[1].strip() for row in manifest if row.startswith("## Version:"))
    session=LuaRuntime(unpack_returned_tuples=True)
    session.execute(harness,name="@harness")
    for file in manifest:
        if file.endswith(".lua"):
            session.execute((root/file).read_text(encoding="utf-8-sig"),name="@"+file)
    session.execute(r'''
        assert(TEST.keys.PLAYER_ENTERING_WORLD and TEST.keys.UNIT_SPELLCAST_SUCCEEDED)
        assert(SlashCmdList.ADAMCONTROLLER and SlashCmdList.ADAMROGUEGUIDE)
        assert(SLASH_ADAMCONTROLLER1=="/aclayout" and SLASH_ADAMROGUEGUIDE1=="/acdps")
        event("PLAYER_ENTERING_WORLD");expect(21)
        cmd("status");assert(TEST.logs[1]:find(AdamController.version,1,true))
    ''')
    assert session.globals().AdamController.version==version
    print(f"PASS: manifest order, slash commands and loaded version {version}.")

check_manifest()
lua=client()

lua.execute(r'''
local t=TEST
event("PLAYER_ENTERING_WORLD")
expect(21,0.2,0.79)
t.stealth=true; expect(32)
t.unusable.Ambush=true; expect(27)
t.pvp=true; expect(22,0.1,1)
t.pvp=false; t.area="arena"; expect(22)
t.area="party"; t.pet=true; expect(22)
t.pet=false; t.stealth=false
t.points=2; t.class="elite"; expect(9)
cast("Slice and Dice");t.points=0; expect(nil); expect(21,1)
t.points=4; expect(21)
t.points=5; expect(23)
t.points=2; expect(9,12)
t.class=nil; event("PLAYER_TARGET_CHANGED"); expect(21)
t.hp=17; expect(23); t.hp=100
t.level=42; expect(9);t.level=31
t.points=0; t.energy=40; expect(14)
t.cd.Shank={duration=10,startTime=t.now}
expect(21);t.starved["Sinister Strike"]=true; expect(nil)
t.cd.Shank={duration=0,startTime=0};expect(14)
t.cd.Shank=nil; t.starved={};t.energy=95
t.points=4; t.pvp=true; expect(19)
cast("Kidney Shot");t.points=0;expect(21,1)
t.points=4;expect(23); t.hp=29;expect(23,21)
t.hp=100;expect(19)
t.casting="Heal"; t.locked=false;expect(3,0.1,0.27)
t.locked=SECRET;expect(19)
t.locked=true;expect(19)
t.locked=false;t.casting=nil;t.channel="Heal";expect(3)
cast("Kick");expect(19);t.channel=nil;t.pvp=false
t.points=0;t.energy=90;expect(21)
for _,key in ipairs({"chat","menu","mount","friendly"}) do
    t[key]=true; expect(nil); t[key]=nil; expect(21)
end
t.dead="player";expect(nil); t.dead="target";expect(nil); t.dead=nil
t.range=false;expect(nil)
t.range=true;t.hidden=21; expect(nil);t.hidden=nil
t.page=2;expect(nil);t.page=3;expect(nil);t.page=1;expect(21)
t.pageVisible=false;expect(nil);t.pageVisible=true
t.enemy=false;expect(nil)
cmd("off");t.enemy=true;expect(nil)
t.chat=true;cmd("demo")
expect(21,0.1,0.79);expect(14,2);expect(27,2);assert(t.prompt.key.size==15)
expect(23,2);expect(24,2,0.79);expect(22,2,1);expect(19,2);expect(3,2,0.27);expect(nil,2)
t.chat=false
cmd("on");expect(21)
cmd("pvp");expect(21,0.2,1)
t.pvp=true;cmd("pve");expect(21,0.2,0.79)
cmd("auto");expect(21,0.2,1)
t.pvp=false;cmd("demo");expect(21)
event("PLAYER_REGEN_DISABLED");t.combat=true;expect(21,3)
cmd("demo");expect(21,2)
-- Normal public cast events still drive estimates when private data is absent.
event("PLAYER_TARGET_CHANGED");t.points=SECRET;t.energy=SECRET;t.hp=SECRET
t.restricted=true; t.range=SECRET; t.casting=SECRET
t.spells[1760]="Sinister Strike"
cast(1760); expect(nil);expect(21,1)
cast("Shank");expect(21,1)
cast(1760);cast(1760);cast(SECRET)
event("UNIT_SPELLCAST_SUCCEEDED","party1","guid",1760)
expect(21,1);cast(1760);expect(23,1)
cast("Eviscerate");expect(21,1)
cast("Gouge");expect(nil,2);expect(21,3)
cast("Blind");expect(nil);event("PLAYER_TARGET_CHANGED");expect(21)
cast("Sap");expect(nil)
cast("Cheap Shot");expect(21,1)
t.points=0; t.energy=100; t.restricted=false;expect(21)
t.combat=false;event("PLAYER_REGEN_ENABLED")
t.rows[21]=nil;t.rows[24]="Mutilate";event("ACTIONBAR_SLOT_CHANGED")
expect(24,0.5)
t.points=SECRET;cast("Mutilate");cast("Mutilate");expect(23,1)
event("PLAYER_TARGET_CHANGED");expect(24)
t.unknown="Mutilate";event("SPELLS_CHANGED");expect(nil,0.3)
t.unknown=nil;event("SPELLS_CHANGED");expect(24,0.3)
t.rows[2]="Stealth";t.pvp=true;t.stealth=false;event("ACTIONBAR_SLOT_CHANGED")
expect(2,0.3,1)
t.stealth=true;expect(22)
t.combat=true;t.stealth=false;cast("Cheap Shot");cast("Mutilate")
expect(nil,2);expect(19,2)
t.pvp=false;t.unusable.Eviscerate=true
expect(24)
t.starved.Eviscerate=true;expect(14);cast("Shank");expect(nil,1)
t.unusable={};t.starved={};expect(23)
cast("Gouge");expect(nil,1)
t.casting="Heal";t.locked=false;expect(3)
AdamControllerDB.installed=false;expect(nil)
event("PLAYER_LEAVING_WORLD");expect(nil)
''')
print("PASS: Rogue advisor, PvE/PvP priorities, real-slot routing, estimates, cooldowns, suppression, modes and preview.")

cases=(tests/"field_cases.lua").read_text(encoding="utf-8-sig").split("-- CASE ")[1:]
failures=[]
for case in cases:
    label,body=case.split("\n",1)
    try:
        client().execute('local t=TEST\n'+body,name="@"+label)
    except Exception as e:
        failures.append(label+" "+str(e).splitlines()[0][:220])
if failures:
    raise AssertionError("\n"+"\n".join(failures))
print(f"PASS: {len(cases)} isolated field scenarios.")
matrix=(tests/"rotation_matrix.lua").read_text(encoding="utf-8-sig")
count,shown=client().execute(matrix,name="@rotation_matrix.lua")
assert count==193536 and 0 < shown < count
print(f"PASS: {count:,} combinations ({shown:,} hints) and 3,600 simulated cast events.")
range_matrix=(tests/"range_matrix.lua").read_text(encoding="utf-8-sig")
count,throws=client().execute(range_matrix,name="@range_matrix.lua")
assert count==5184 and throws==24
print(f"PASS: {count:,} range checks, {throws} valid Throw cues, all switched back on melee re-entry.")
pace=(tests/"pace.lua").read_text(encoding="utf-8-sig")
runs,casts,changes,kicks,spends=client().execute(pace,name="@pace.lua")
assert runs==240 and changes==0 and kicks>0 and spends>=runs
print(f"PASS: {runs} simulated fights at 300-800 ms, {casts} casts, {spends} finishers, {kicks} instant interrupt prompts, {changes} mid-response switches.")
leveling=(tests/"leveling.lua").read_text(encoding="utf-8-sig")
runs,changes,spends=client().execute(leveling,name="@leveling.lua")
assert runs==1458 and changes==0 and spends>0, (runs,changes,spends)
print(f"PASS: {runs:,} short fight replays, {spends} Eviscerate prompts, {changes} mid-response switches.")

-- Each case gets a fresh copy of the actual addon in a simulated client.
-- CASE same-slot replacement while locked
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.masks[21]="macro"
event("ACTIONBAR_SLOT_CHANGED",slot(21));expect(nil,0.2)
t.combat=false;t.rows[24]=t.rows[21];event("PLAYER_REGEN_ENABLED");expect(24,0.3)

-- CASE silent change followed by a new placement
event("PLAYER_ENTERING_WORLD");expect(21)
t.rows[24]=t.rows[21];t.rows[21]="Throw";expect(nil);expect(24,1.1)

-- CASE boot knife partial rank cannot guarantee two points
t.rank["Boot Knife"]=2
event("PLAYER_ENTERING_WORLD");expect(21)
cast("Cheap Shot");cast("Shank");expect(21,1)

-- CASE boot knife guaranteed rank
t.rank["Boot Knife"]=5
event("PLAYER_ENTERING_WORLD");expect(21)
cast("Cheap Shot");cast("Shank");expect(23,1)

-- CASE shank talent cooldown and preparation reset
t.rank["Flash of Steel"]=5;t.energy=25
event("PLAYER_ENTERING_WORLD");expect(14)
cast("Shank");expect(21,7.8);expect(21,0.4);expect(14,0.5)
cast("Shank");expect(21,1);cast("Preparation");expect(14,1)

-- CASE improved slice duration
t.class="elite";t.points=2;t.rank["Improved Slice and Dice"]=3
event("PLAYER_ENTERING_WORLD");expect(9)
cast("Slice and Dice");expect(21,12);expect(9,5)

-- CASE duplicate player event does not add extra points
event("PLAYER_ENTERING_WORLD");expect(21)
cast("Sinister Strike","c1");cast("Sinister Strike","c1")
cast("Sinister Strike","c2");cast("Sinister Strike","c3");expect(21,1)
cast("Sinister Strike","c4");expect(23,1)

-- CASE energy result must belong to the intended move
event("PLAYER_ENTERING_WORLD");expect(21)
t.casting="Heal";t.locked=false;t.starved.Kick=true;t.energy=100;expect(21)
t.casting=nil;t.points=4;t.starved.Eviscerate=true;expect(14)

-- CASE the other builder is still usable
t.rows[24]="Mutilate";t.unusable.Mutilate=true
event("PLAYER_ENTERING_WORLD");expect(21)
t.unusable.Mutilate=false;expect(21);expect(24,0.8)

-- CASE do not spend a full finisher on a dying target to maintain haste
t.level=42;t.hp=30;t.points=4
event("PLAYER_ENTERING_WORLD");expect(23)
t.hp=15;t.points=2;expect(23)
t.hp=90;expect(9)

-- CASE channeling or casting player should wait
event("PLAYER_ENTERING_WORLD");expect(21)
UnitChannelInfo=function(unit) if unit=="player" then return "First Aid" end end; expect(nil)
UnitChannelInfo=nil;expect(21)
UnitCastingInfo=function(unit) if unit=="player" then return "Mount" end end;expect(nil)

-- CASE short valid enemy cast and unavailable cooldown data
t.casting="Heal";t.locked=false
event("PLAYER_ENTERING_WORLD");expect(3)
cast("Kick");expect(21,0.1)
t.cd.Kick={duration=0,startTime=0};expect(3,3)
t.locked=SECRET;expect(21)
t.casting=SECRET;t.locked=false;expect(21)

-- CASE reset personal buff on death
t.class="elite";t.points=2
event("PLAYER_ENTERING_WORLD");expect(9)
cast("Slice and Dice");expect(21,1)
t.dead="player";event("PLAYER_DEAD");expect(nil)
t.dead=nil;event("PLAYER_TARGET_CHANGED");expect(9,1)

-- CASE no work on other classes
t.playerClass="MAGE";event("PLAYER_ENTERING_WORLD")
expect(nil);assert(t.scans==0)

-- CASE no rescan on unrelated slot events
event("PLAYER_ENTERING_WORLD");expect(21)
local frames,scans=t.frames,t.scans
for i=1,80 do event("ACTIONBAR_SLOT_CHANGED",230);expect(21,0.3) end
assert(t.frames==frames and t.scans==scans,"unrelated slots triggered scans")

-- CASE hidden and missing spell data are optional
event("PLAYER_ENTERING_WORLD");expect(21)
GetComboPoints=nil;UnitPower=function() error("unavailable") end
C_Spell.GetSpellCooldown=function() return SECRET end
t.hp=SECRET;t.range=SECRET;t.restricted=true;t.combat=true
cast("Shank");cast("Cheap Shot");cast("Sinister Strike");cast("Sinister Strike");expect(23,1)
event("PLAYER_TARGET_CHANGED");expect(21,4)

-- CASE switching sets during combat never creates or moves frames
t.masks[21]="fourth";event("PLAYER_ENTERING_WORLD");expect(21)
local frames=t.frames;t.combat=true
for i=1,100 do
    t.page=2;expect(nil);t.page=3;expect(nil);t.page=1;expect(21)
end
assert(t.frames==frames)

-- CASE clean return from unavailable gamepad
local gamepad=GamepadMainActionBarFrame;GamepadMainActionBarFrame=nil
event("PLAYER_ENTERING_WORLD");expect(nil)
GamepadMainActionBarFrame=gamepad;expect(21,1.5)
t.cursor="item";expect(nil);t.cursor=nil;expect(21)

-- CASE help the field test without exposing player names
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;cast("Cheap Shot");expect(21,1)
cmd("trace")
assert(table.concat(t.logs," "):find("Cheap Shot"),"no cast history")
assert(not AdamControllerDB.trace,"trace was persisted")


-- CASE zero cooldown in the same frame must not repeat an interrupt
t.casting="Heal";t.locked=false;t.cd.Kick={duration=0,startTime=0}
event("PLAYER_ENTERING_WORLD");expect(3)
cast("Kick");expect(21,0.1)
t.cd.Kick={duration=10,startTime=t.now};expect(21,0.4)
expect(3,10)

-- CASE readable energy with a hidden usability flag
t.energy=10;t.restricted=true;t.cd.Shank={duration=10,startTime=t.now}
C_Spell.GetSpellPowerCost=function(spell)
    if spell==1760 then return {{type=3,cost=40}} end
end
event("PLAYER_ENTERING_WORLD");expect(nil)
t.energy=40;expect(21)

-- CASE fresh combo point info wins over cast estimates
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.points=SECRET
cast("Cheap Shot");cast("Sinister Strike");cast("Sinister Strike");expect(23,1)
t.points=3;expect(21)
t.points=4;expect(23)
t.points=0;expect(21)

-- CASE public Slice expiry takes precedence over the estimated timer
t.class="elite";t.points=3
C_UnitAuras={GetPlayerAuraBySpellID=function(id) assert(id==5171);return {expirationTime=106} end}
event("PLAYER_ENTERING_WORLD");expect(21)
expect(9,5)
C_UnitAuras.GetPlayerAuraBySpellID=function() return {expirationTime=SECRET} end
cast("Slice and Dice");expect(21,1)

-- CASE a target switch clears the preview and stale holds immediately
event("PLAYER_ENTERING_WORLD");expect(21)
cmd("demo");expect(14,2.1)
event("PLAYER_TARGET_CHANGED");expect(21)
cast("Blind");expect(nil,1)
event("PLAYER_TARGET_CHANGED");expect(21)
t.friendly=true;expect(nil)

-- CASE changing talents while locked defers talent scans
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.rank["Boot Knife"]=5;event("TRAIT_CONFIG_UPDATED",7)
cast("Cheap Shot");cast("Shank");expect(21,1)
t.combat=false;event("PLAYER_REGEN_ENABLED");event("PLAYER_TARGET_CHANGED");expect(21,1)
cast("Cheap Shot");cast("Shank");expect(23,1)

-- CASE noisy bar changes consolidate and use the changed spell id
event("PLAYER_ENTERING_WORLD");expect(21)
local before=t.scans
for i=1,200 do event("ACTIONBAR_SLOT_CHANGED",slot(21)) end
t.ids["Sinister Strike"]=99999;t.spells[99999]="Sinister Strike"
expect(nil,0.1);expect(21,0.15)
assert(t.scans==before+1)

-- CASE late bar creation in combat and unavailable talent API
t.combat=true;C_Traits=nil
event("PLAYER_ENTERING_WORLD");expect(nil)
t.combat=false;event("PLAYER_REGEN_ENABLED");expect(21,1.1)
assert(t.scans==1)

-- CASE trace is bounded, does not log previews and clears on off
event("PLAYER_ENTERING_WORLD");t.enemy=false;cmd("demo");expect(21)
expect(nil,16);cmd("trace");assert(#t.logs==1)
t.enemy=true;expect(21)
for i=1,40 do cast("Sinister Strike");expect(21,1);t.points=0 end
cmd("trace");assert(#t.logs==9)
cmd("off");expect(nil);cmd("trace");assert(#t.logs==1)

-- CASE live slot identity disappears after invalidation
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.masks[21]="secret";expect(21)
event("ACTIONBAR_SLOT_CHANGED",slot(21));expect(nil)
t.masks[21]=nil;expect(21)


-- CASE actual PowerA letters and toggling labels
event("PLAYER_ENTERING_WORLD");expect(21)
assert(t.prompt.key.text=="ZR + Y" and t.prompt.move.text=="Sinister Strike")
t.points=4;expect(23);assert(t.prompt.key.text=="ZR + A")
t.casting="Heal";t.locked=false;expect(3);assert(t.prompt.key.text=="D-pad Right")
t.casting=nil;t.pvp=true;expect(19);assert(t.prompt.key.text=="ZR + D-pad Right")
cmd("keys xbox");expect(19);assert(t.prompt.key.text=="RT + D-pad Right")
t.stealth=true;expect(22);assert(t.prompt.key.text=="RT + Y")
cmd("keys off");expect(22);assert(not t.prompt)
cmd("keys switch");t.pvp=false;expect(32);assert(t.prompt.key.text=="ZL + ZR + B")
t.enemy=false;expect(nil)

-- CASE PlayStation button names mirror physical locations
event("PLAYER_ENTERING_WORLD");cmd("keys ps");expect(21)
assert(t.prompt.key.text=="R2 + Square")
t.points=4;expect(23);assert(t.prompt.key.text=="R2 + Circle")
t.stealth=true;expect(32);assert(t.prompt.key.text=="L2 + R2 + Cross")
t.pvp=true;expect(22);assert(t.prompt.key.text=="R2 + Triangle")

-- CASE prompt follows a moved attack
t.rows[24]=t.rows[21];t.rows[21]=nil
event("PLAYER_ENTERING_WORLD");expect(24)
assert(t.prompt.key.text=="ZR + B" and t.prompt.move.text=="Sinister Strike")
cmd("keys xbox");expect(24);assert(t.prompt.key.text=="RT + A")


-- CASE long energy waits explain the pause but never show an active button
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.energy=10;t.starved["Sinister Strike"]=true
t.cd.Shank={duration=10,startTime=t.now};expect(nil);assert(t.prompt==nil)
expect(nil,0.35);assert(t.prompt.key.text=="Wait for energy" and t.prompt.move.text=="Sinister Strike")
t.energy=45;t.starved["Sinister Strike"]=nil;expect(21)
assert(t.prompt.key.text=="ZR + Y")
t.points=4;t.starved.Eviscerate=true;expect(nil);expect(nil,0.35)
assert(t.prompt.move.text=="Eviscerate")
t.casting="Heal";t.locked=false;expect(3);assert(t.prompt.key.text=="D-pad Right")
t.dead="target";expect(nil);assert(not t.prompt)

-- CASE a power shortage shorter than 300ms never flashes a wait message
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.starved["Sinister Strike"]=true;t.cd.Shank={duration=10,startTime=t.now}
expect(nil);expect(nil,0.18);assert(t.prompt==nil)
t.starved={};expect(21)
cmd("keys off");t.starved["Sinister Strike"]=true;expect(nil);expect(nil,0.5)
assert(not t.prompt)


-- CASE Elder Moss Creeper replay, Poised opener with hidden energy and visible points
event("PLAYER_ENTERING_WORLD");t.energy=SECRET;t.points=0;expect(21)
t.combat=true;cast("Sinister Strike");t.points=1;expect(nil);expect(21,0.8)
expect(21,1.3)
cast("Sinister Strike");t.points=2;expect(14,1)
cast("Shank");expect(21,1)
cast("Sinister Strike");t.points=3;expect(21,1)
t.points=4;expect(23)
t.dead="target";expect(nil)

-- CASE actual energy shortage still takes precedence right after one builder
event("PLAYER_ENTERING_WORLD");t.energy=SECRET;expect(21)
cast("Sinister Strike");t.starved["Sinister Strike"]=true;expect(14,1)
t.starved={};t.energy=95;expect(21)
cast("Sinister Strike");t.energy=SECRET;expect(21,5)
cast("Sinister Strike");expect(21,1)

-- CASE real facing errors temporarily replace the cue and expire
event("PLAYER_ENTERING_WORLD");expect(21);assert(t.keys.UI_ERROR_MESSAGE)
t.combat=true
event("UI_ERROR_MESSAGE",1,SECRET);expect(21)
event("UI_ERROR_MESSAGE",1,"Random error");expect(21)
event("UI_ERROR_MESSAGE",1,"You are facing the wrong way!");expect(nil)
assert(t.prompt.key.text=="Face target" and t.prompt.move.text=="Sinister Strike")
expect(nil,0.7);expect(21,0.5)
SPELL_FAILED_UNIT_NOT_INFRONT="local facing message"
event("UI_ERROR_MESSAGE",1,SPELL_FAILED_UNIT_NOT_INFRONT);expect(nil)
event("PLAYER_TARGET_CHANGED");expect(21)
event("UI_ERROR_MESSAGE",1,"Target needs to be in front of you.");expect(nil)
cast("Sinister Strike");expect(21,0.8)

-- CASE facing error transitions into low energy and clears on a menu
event("PLAYER_ENTERING_WORLD");expect(21);t.combat=true
event("UI_ERROR_MESSAGE",5,"You are facing the wrong way!");expect(nil)
t.starved["Sinister Strike"]=true;t.cd.Shank={duration=10,startTime=t.now}
expect(nil);expect(nil,0.4);assert(t.prompt.key.text=="Wait for energy")
t.menu=true;expect(nil);assert(not t.prompt)
t.menu=false;t.starved={};expect(nil);assert(t.prompt.key.text=="Face target")
cmd("keys off");expect(nil);assert(not t.prompt);expect(21,1.5)


-- CASE Daggerspine Siren runs away while the player has a finisher
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.energy=SECRET;t.hp=SECRET
cast("Sinister Strike");t.points=1;expect(21,0.9)
t.points=4;expect(23)
t.range=false;t.ranges={Throw=true};expect(24)
assert(t.prompt.key.text=="ZR + B" and t.prompt.move.text=="Throw")
t.stunned=true;expect(nil);assert(not t.prompt)
t.stunned=false;expect(24)
cast("Throw");expect(nil);expect(nil,0.85);expect(24,0.3)
cmd("trace");assert(table.concat(t.logs," "):find("cast Throw"))
t.range=true;expect(23);t.dead="target";expect(nil)

-- CASE do not prompt a pull or break crowd control at range
event("PLAYER_ENTERING_WORLD");t.range=false;t.ranges={Throw=true}
expect(nil);t.combat=true;expect(nil)
cast("Sinister Strike");expect(24,1)
cast("Gouge");expect(nil,1);expect(24,3.1)
event("PLAYER_TARGET_CHANGED");expect(nil)
t.targetCombat=true;expect(nil);t.targetingMe=true;expect(24)
t.stealth=true;expect(nil)
t.stealth=false;t.combat=false;event("PLAYER_REGEN_ENABLED");expect(nil)

-- CASE both the dead zone and a hidden Throw range are quiet
event("PLAYER_ENTERING_WORLD");t.range=false;expect(nil)
t.combat=true;cast("Sinister Strike");expect(nil,1);expect(nil,0.4)
assert(t.prompt.key.text=="Out of range")
t.ranges={Throw=SECRET};expect(nil)
C_ActionBar={IsActionInRange=function(s) return s==slot(24) end};expect(24)
t.unusable.Throw=true;expect(nil);t.unusable.Throw=nil;expect(24)
t.cd.Throw={duration=3,startTime=t.now};expect(nil);expect(24,3.1)
event("ACTIONBAR_SLOT_CHANGED",slot(24));t.masks[24]="macro";expect(nil)

-- CASE ranged cue follows a moved spell and never delays a melee interrupt
t.rows[24]=nil;t.rows[30]="Throw"
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;cast("Sinister Strike");t.range=false;t.ranges={Throw=true}
cmd("keys xbox");expect(30,1);assert(t.prompt.key.text=="LT + RT + Y")
t.casting="Heal";t.locked=false;expect(30)
t.range=true;expect(3)
t.casting=nil;t.range=false;t.pvp=true;expect(30,0.1,1)
t.menu=true;expect(nil);t.menu=false;expect(30)


-- CASE Eastern Strand level 32 Siren, hidden health, slow second strike
t.hp=SECRET;t.energy=SECRET;t.points=0
event("PLAYER_ENTERING_WORLD");expect(21);t.combat=true
cast("Sinister Strike");t.points=1;expect(21,1)
cast("Kick");expect(21,3.8);expect(21,3.5)
cast("Sinister Strike");t.points=2;expect(23,0.85);expect(23,2)
assert(t.prompt.key.text=="ZR + A")
cmd("trace");assert(table.concat(t.logs," "):find("HP?",1,true))
cast("Eviscerate");t.points=0;expect(nil);t.dead="target";expect(nil)

-- CASE no premature two-point spend on a fresh opener or slow Throw pull
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.hp=SECRET;t.points=0
cast("Throw");expect(21,11)
cast("Cheap Shot");t.points=2;expect(21,1);expect(21,4.9)
expect(23,0.2)
cast("Eviscerate");t.points=0;expect(21,1)
cast("Cheap Shot");t.points=2;expect(21,1)
t.points=3;expect(23)
event("PLAYER_TARGET_CHANGED");t.points=2;expect(21,10)

-- CASE readable health and elites retain sustained priorities
event("PLAYER_ENTERING_WORLD");expect(21);t.combat=true
cast("Sinister Strike");t.points=2;t.hp=65;expect(9,10.5)
t.hp=45;expect(21);t.hp=25;expect(23)
t.hp=SECRET;t.class="elite";expect(9)
t.pvp=true;expect(21);t.points=4;expect(19)
t.pvp=false;t.class=nil;t.level=42;expect(9)

-- CASE confirmed public cast bar with hidden name, distinct cast and channel positions
event("PLAYER_ENTERING_WORLD");expect(21)
UnitCastingInfo=function(u) if u=="target" then return SECRET,nil,nil,nil,nil,false,nil,false,nil,37 end end
expect(3)
UnitCastingInfo=nil
UnitChannelInfo=function(u) if u=="target" then return SECRET,nil,nil,nil,nil,false,false,nil,false,0,18 end end
expect(3)
UnitChannelInfo=function(u) if u=="target" then return SECRET,nil,nil,nil,nil,nil,false,nil,false,0 end end
expect(21)
UnitChannelInfo=function(u) if u=="target" then return SECRET,nil,nil,nil,nil,false,false end end
expect(3)

-- CASE native interrupt display follows the shield, GCD, range and menu
t.conditionalAPI=true
event("PLAYER_ENTERING_WORLD");expect(21)
local frames=t.frames
t.combat=true
UnitCastingInfo=function(u) if u=="target" then return SECRET,nil,nil,nil,nil,false,nil,SECRET,nil,81 end end
expect(3,0.1,0.27);assert(t.prompt.key.text=="D-pad Right" and t.prompt.move.text=="Kick")
cmd("trace");assert(table.concat(t.logs," "):find("Kick?",1,true))
t.simulateShield=true;expect(21);assert(t.prompt.key.text=="ZR + Y")
cast("Sinister Strike");expect(nil)
t.simulateShield=false;expect(3)
t.chat=true;expect(nil);t.chat=false;expect(3)
t.distant="Kick";expect(21,1);t.distant=nil;expect(3)
t.starved.Kick=true;expect(21);t.starved.Kick=nil
cmd("keys off");expect(3);assert(not t.prompt)
cmd("keys switch");expect(3);cast("Kick");expect(21)
expect(3,10.1)
UnitCastingInfo=nil;expect(21)
assert(t.frames==frames)

-- CASE protected channel with a remapped Kick never marks another action
t.conditionalAPI=true;t.rows[30]="Kick";t.rows[3]=nil
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.channel="Drain";t.locked=SECRET;expect(30)
assert(t.prompt.key.text=="ZL + ZR + X")
t.masks[30]="macro";event("ACTIONBAR_SLOT_CHANGED",slot(30));expect(21)
t.masks[30]=nil;expect(30)
event("PLAYER_TARGET_CHANGED");t.enemy=false;expect(nil);assert(not t.prompt)


-- CASE Enveloping Winds preempts range advice, then releases it immediately
local effects={}
C_LossOfControl={
    GetActiveLossOfControlDataCount=function() return #effects end,
    GetActiveLossOfControlData=function(i) return effects[i] end
}
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.range=false;cast("Sinister Strike")
expect(nil,1);expect(nil,0.4);assert(t.prompt.key.text=="Out of range")
effects={{locType="ROOT"},{locType="STUN",displayType=2}}
expect(nil);assert(not t.prompt)
t.ranges={Throw=true};expect(nil,3);assert(not t.prompt)
effects={{locType=SECRET,displayType=2}};expect(nil)
effects={{locType="ROOT",displayType=2}};expect(24)
t.range=true;effects={{locType="SILENCE"}};expect(21)
effects={{locType="STUN_MECHANIC"}};t.casting="Heal";t.locked=false;expect(nil)
effects={};expect(3)

-- CASE private control fields and absent APIs fail safely
event("PLAYER_ENTERING_WORLD");expect(21)
C_LossOfControl={GetActiveLossOfControlDataCount=function() return SECRET end};expect(21)
C_LossOfControl.GetActiveLossOfControlDataCount=function() return 1 end
C_LossOfControl.GetActiveLossOfControlData=function() return SECRET end;expect(21)
C_LossOfControl.GetActiveLossOfControlData=function() return {locType=SECRET,displayType=SECRET} end;expect(21)
t.stunned=true;expect(nil)

-- CASE forward opener fallback and long labels on both pad types
t.stealth=true;t.unusable.Ambush=true
event("PLAYER_ENTERING_WORLD");expect(27)
assert(t.prompt.key.text=="ZL + ZR + D-pad Right" and t.prompt.key.size==15)
event("UI_ERROR_MESSAGE",1,"You must be behind your target.");expect(22)
assert(t.prompt.key.text=="ZR + X" and t.prompt.key.size==18)
expect(22,1.8);expect(27,0.2)
cmd("keys xbox");expect(27)
assert(t.prompt.key.text=="LT + RT + D-pad Right" and t.prompt.key.size==15)
SPELL_FAILED_NOT_BEHIND="localized";event("UI_ERROR_MESSAGE",1,"localized");expect(22)
event("PLAYER_TARGET_CHANGED");expect(27)
t.stealth=false;expect(21);assert(t.prompt.key.size==18)


-- CASE timer-only changes respect the human input window, explicit health does not
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.points=1;t.hp=SECRET;cast("Sinister Strike");expect(21,4.9)
t.points=2;cast("Sinister Strike");expect(21,0.8);expect(21,0.4);expect(23,0.5)
t.hp=80;expect(21);t.hp=20;expect(23,0.1)
t.casting="Heal";t.locked=false;expect(3,0.1)

-- CASE ranged pull time is not evidence of sustained melee
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;cast("Throw");t.points=0;expect(21,12)
cast("Cheap Shot");t.points=2;t.hp=65;expect(21,1)
expect(9,9.1)

-- CASE one missing melee range report must not flick Throw back and forth
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;cast("Sinister Strike");t.range=false;t.ranges={Throw=true}
expect(24,1);t.ranges["Sinister Strike"]=SECRET;expect(24)
t.ranges["Sinister Strike"]=true;expect(21)
t.ranges["Sinister Strike"]=false;expect(24)
t.ranges["Sinister Strike"]=SECRET;expect(24)
t.ranges.Throw=SECRET;expect(nil)
t.ranges.Throw=true;expect(21)
t.ranges["Sinister Strike"]=false;expect(24)
t.ranges["Sinister Strike"]=SECRET;expect(21,0.4)
t.ranges["Sinister Strike"]=false;expect(24)
event("PLAYER_TARGET_CHANGED");t.ranges["Sinister Strike"]=SECRET;expect(21)

-- CASE don't replace Throw with a blind interrupt when melee is confirmed out
t.conditionalAPI=true
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;cast("Sinister Strike");t.range=false
t.ranges={Throw=true,Kick=SECRET};t.casting="Heal";t.locked=false;expect(24,1)
t.locked=SECRET;expect(24)
t.ranges.Kick=true;expect(3)
t.ranges.Kick=SECRET;t.range=true;expect(3)
t.locked=false;expect(3)

-- CASE review tracks a pre-combat opener, previous cue, waits and paging
t.stealth=true;t.points=0
event("PLAYER_ENTERING_WORLD");expect(32);cast("Ambush","opener")
t.stealth=false;t.combat=true;event("PLAYER_REGEN_DISABLED")
cast("Ambush","opener");t.points=2;expect(21,1)
t.hp=20;expect(23,0.2);t.now=t.now+0.4;cast("Sinister Strike")
expect(23,1);cast("Eviscerate");t.points=0
t.stunned=true;expect(nil);expect(nil,1.1)
t.stunned=false;t.range=false;expect(nil);expect(nil,0.4);expect(nil,1.6)
t.range=true;expect(21);event("PLAYER_TARGET_CHANGED");cast("Kick")
cmd("review");assert(t.logs[1]:find("after combat"))
t.combat=false;event("PLAYER_REGEN_ENABLED");t.logs={};cmd("review")
local report=table.concat(t.logs," ")
for _,expected in ipairs({"4 tracked casts","Matched cue 2","Previous 1","No cue 1",
    "Sinister Strike to Eviscerate","Control lost 1.2s","Out of range 1.7s"}) do
    assert(report:find(expected,1,true),report)
end
t.logs={};cmd("review 1");assert(#t.logs==7)
assert(t.logs[2]:find("Cue Ambush") and t.logs[3]:find("Cast Ambush"))
assert(t.logs[6]:find("switched 0.4s ago",1,true))
t.logs={};cmd("review 2");assert(table.concat(t.logs," "):find("Target changed"))
t.logs={};cmd("review 99");assert(#t.logs==1 and t.logs[1]:find("through"))
assert(not AdamControllerDB.review)

-- CASE conditional casts are not graded as following or ignoring a prompt
t.conditionalAPI=true;t.casting="Heal";t.locked=SECRET
event("PLAYER_ENTERING_WORLD");expect(3);t.combat=true;event("PLAYER_REGEN_DISABLED")
cast("Kick");t.casting=nil;expect(21)
t.combat=false;event("PLAYER_REGEN_ENABLED");cmd("review")
local report=table.concat(t.logs," ")
assert(report:find("Conditional 1") and report:find("Matched cue 0"),report)
t.logs={};cmd("review 1");assert(t.logs[2]:find("Kick?",1,true))

-- CASE cast after a pause or target change cannot inherit an old chord
t.points=2;event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;event("PLAYER_REGEN_DISABLED");t.hp=15;expect(23)
t.chat=true;expect(nil);t.chat=false;expect(23);cast("Sinister Strike")
t.hp=80;expect(21,1);event("PLAYER_TARGET_CHANGED");t.hp=15;expect(23)
cast("Sinister Strike");t.hp=80;expect(21,1);t.hp=15;expect(23)
t.now=t.now+1;cast("Sinister Strike")
t.combat=false;event("PLAYER_REGEN_ENABLED");cmd("review")
assert(table.concat(t.logs," "):find("Previous 0  /  Other 3"))

-- CASE review ignores previews, stale openers, zoning and disabled mode
event("PLAYER_ENTERING_WORLD");expect(21);cmd("demo");expect(21)
cast("Sinister Strike");t.combat=true;event("PLAYER_REGEN_DISABLED")
t.points=0;expect(21,1);cast("Sinister Strike")
t.combat=false;event("PLAYER_REGEN_ENABLED");cmd("review")
assert(t.logs[1]:find("1 tracked cast"))
cast("Eviscerate");t.now=t.now+2
t.combat=true;event("PLAYER_REGEN_DISABLED");expect(21);cast("Sinister Strike")
t.combat=false;event("PLAYER_REGEN_ENABLED");cmd("review")
assert(t.logs[1]:find("1 tracked cast"))
cmd("off");expect(nil);cmd("review");assert(t.logs[1]:find("No completed fight"))
cmd("auto");expect(21,1);t.combat=true;cast("Sinister Strike");expect(21,1)
t.dead="player";event("PLAYER_DEAD");t.combat=false;event("PLAYER_REGEN_ENABLED")
expect(nil);cmd("review");assert(t.logs[1]:find("1 tracked cast"))
event("PLAYER_LEAVING_WORLD");event("PLAYER_ENTERING_WORLD");expect(nil)
cmd("review");assert(t.logs[1]:find("No completed fight"))

-- CASE long fight keeps full totals and only the latest 120 timeline rows
event("PLAYER_ENTERING_WORLD");t.points=0;expect(21)
t.combat=true;event("PLAYER_REGEN_DISABLED")
for i=1,200 do cast("Sinister Strike");expect(21,1) end
t.combat=false;event("PLAYER_REGEN_ENABLED");cmd("review")
assert(t.logs[1]:find("200 tracked casts") and t.logs[2]:find("Matched cue 200"))
local seen,prev=0,-1
for i=1,20 do
    t.logs={};cmd("review "..i)
    assert(#t.logs==7 and t.logs[1]:find("latest 120"))
    for j=2,7 do
        local at=tonumber(t.logs[j]:match("([%d.]+)s|r"))
        assert(at>=prev and at>=140)
        prev=at;seen=seen+1
    end
end
assert(seen==120 and prev==200)

-- CASE the Siren crosses behind us, runs into Throw range and then leaves it
t.points=2;t.hp=20
event("PLAYER_ENTERING_WORLD");expect(23)
t.combat=true;event("PLAYER_REGEN_DISABLED");t.targetCombat=true;t.targetingMe=true
event("UI_ERROR_MESSAGE",1,"You are facing the wrong way!")
expect(nil);t.range=false;t.ranges={Throw=true};expect(nil)
assert(t.prompt.key.text=="Face target" and t.prompt.move.text=="ZR + B  Throw")
expect(24,1.1);expect(24,5.1)
t.range=true;expect(23,0.1)
t.combat=false;event("PLAYER_REGEN_ENABLED");cmd("review")
local report=table.concat(t.logs," ")
assert(report:find("Throw shown 5.2s  /  0 casts",1,true),report)

-- CASE Throw has a short personal cooldown and must not mask melee re-entry
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;event("PLAYER_REGEN_DISABLED")
t.targetCombat=true;t.targetingMe=true;t.range=false;t.ranges={Throw=true}
expect(24);t.now=t.now+0.6;cast("Throw")
t.cd.Throw={duration=1.2,startTime=t.now}
expect(nil,0.8);expect(nil,0.35);assert(not t.prompt)
expect(24,0.1);t.now=t.now+0.3;cast("Throw")
t.cd.Throw=nil;expect(nil,0.8)
t.range=true;expect(21,0.1)
t.combat=false;event("PLAYER_REGEN_ENABLED");cmd("review")
local report=table.concat(t.logs," ")
assert(report:find("Throw shown 0.9s  /  2 casts",1,true),report)
assert(not report:find("Out of range",1,true))

-- CASE a fresh readable cooldown overrides Throw's fallback
event("PLAYER_ENTERING_WORLD");expect(21)
t.combat=true;t.range=false;t.ranges={Throw=true}
cast("Throw");t.cd.Throw={duration=0,startTime=0};expect(24,0.85)
cast("Throw");t.cd.Throw={duration=1.45,startTime=t.now}
expect(nil,1.25);expect(24,0.25)

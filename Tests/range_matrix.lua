-- Test the real bar adapter through a runner moving in and out of melee.
-- Range reports can disappear independently for the two spells. The
-- simulation never treats a missing reading as proof of a ranged shot.
local t=TEST
local cases,throws=0,0
local reports={true,false,SECRET}
local setups={"fresh","other","attacker","hit","swapped","gouged"}
local builder="Sinister Strike"
local function run(setup,melee,ranged,bits)
    t.combat,t.stealth,t.stunned,t.dead=false,false,false,nil
    t.enemy,t.menu,t.targetCombat,t.targetingMe=true,false,false,false
    t.pvp=bits%2==1
    t.points=math.floor(bits/2)%6
    t.hp,t.energy=SECRET,SECRET
    t.ranges={[builder]=melee,Throw=ranged,Kick=melee,Eviscerate=melee}
    t.unusable.Throw=math.floor(bits/12)%2==1
    event("PLAYER_ENTERING_WORLD")
    t.OnUpdate(nil,0.1)
    t.combat=setup~="fresh"
    if setup=="hit" or setup=="swapped" then cast(builder)
    elseif setup=="attacker" then t.targetCombat,t.targetingMe=true,true
    elseif setup=="gouged" then cast("Gouge") end
    if setup=="swapped" then event("PLAYER_TARGET_CHANGED") end
    t.stunned=math.floor(bits/24)%2==1
    t.stealth=math.floor(bits/48)%2==1
    t.now=t.now+1
    t.OnUpdate(nil,1)
    local want=melee==false and ranged==true and (setup=="hit" or setup=="attacker")
        and not (t.stunned or t.stealth or t.unusable.Throw)
    local shown=t.prompt and t.prompt.move.text=="Throw" or false
    assert(shown==want, "Throw mismatch in "..setup.." at "..bits)
    if shown then
        assert(t.prompt.key.text=="ZR + B")
        throws=throws+1
        -- Switch back immediately, even within the normal stability window.
        t.ranges=nil
        t.now=t.now+0.1
        t.OnUpdate(nil,0.1)
        assert(t.prompt and t.prompt.move.text~="Throw")
    end
    cases=cases+1
end
for _,setup in ipairs(setups) do
    for _,melee in ipairs(reports) do
        for _,ranged in ipairs(reports) do
            for bits=0,95 do run(setup,melee,ranged,bits) end
        end
    end
end
return cases,throws

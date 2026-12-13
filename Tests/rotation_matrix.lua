-- Priority invariants over complete cross-products, including unknown readings.
-- A fixed corpus keeps failures reproducible in Lua 5.1.
local R=AdamController.Rotation
local s=R.new()
local c={now=200,canSneak=false}
local scenarios={
    {}, {Kick="cooldown"}, {Shank="cooldown"}, {["Kidney Shot"]="cooldown"},
    {["Sinister Strike"]="power"}, {Eviscerate="power"},
    {["Slice and Dice"]="missing"}, {Ambush="unusable"}, {["Cheap Shot"]="range"},
    {["Sinister Strike"]="missing",Eviscerate="missing"},
    {all="range"}, {all="missing"}, {all="unusable"}, {all="power"},
}
local profile
local function check(n)
    if n=="Mutilate" or n=="Hemorrhage" then return "missing" end
    return profile[n] or profile.all or "ready"
end
local n,shown=0,0
local function run()
    n=n+1
    local name,why=R.choose(s,c,check)
    assert(type(why)=="string" and #why>0)
    if c.interrupt and check("Kick")=="ready" then
        assert(name=="Kick","ignored a valid interrupt")
    end
    if not name then return end
    shown=shown+1
    assert(check(name)=="ready",name.." is not usable")
    if name=="Kick" then assert(c.interrupt);return end
    local opener=name=="Cheap Shot" or name=="Garrote" or name=="Ambush"
    assert(c.stealth==opener,"wrong stance for "..name)
    if name=="Kidney Shot" then assert(c.pvp and s.points>=4 and (not c.hp or c.hp>0.35)) end
    if name=="Slice and Dice" then assert(not c.pvp and s.points>=2 and (not c.hp or c.hp>0.35)) end
    if name=="Eviscerate" then assert(s.points>=4 or (s.points>=2 and c.hp and c.hp<=0.2)) end
    if name=="Sinister Strike" then assert(s.points<5 or c.estimated,"overbuilding") end
    if name=="Shank" then
        assert((c.energy and c.energy<60) or profile["Sinister Strike"]=="power" or profile.Eviscerate=="power")
    end
end
for _,data in ipairs(scenarios) do
    profile=data
    for cp=0,5 do
        s.points=cp
        for _,hp in ipairs({0.19,0.20,0.35,0.36,1,false}) do
            c.hp=hp or nil
            for _,energy in ipairs({0,25,59,60,100,false}) do
                c.energy=energy or nil
                for bits=0,63 do
                    c.pvp=bits%2>=1
                    c.stealth=bits%4>=2
                    c.elite=bits%8>=4
                    c.interrupt=bits%16>=8
                    c.estimated=bits%32>=16
                    c.level=bits>=32 and 42 or 31
                    run()
                    assert(s.points==cp and not s.firstHit and s.slice==0 and s.hold==0,"mutating state during selection")
                end
            end
        end
    end
end
-- Simulate an hour of alternating casts, target swaps, and expiry.
for sec=1,3600 do
    if sec%13==0 then R.resetTarget(s) end
    local name=({"Cheap Shot","Mutilate","Sinister Strike","Shank","Eviscerate","Gouge","Kidney Shot","Slice and Dice"})[1+sec%8]
    R.cast(s,name,sec,{["Boot Knife"]=5})
    assert(s.points>=0 and s.points<=5)
end
return n,shown

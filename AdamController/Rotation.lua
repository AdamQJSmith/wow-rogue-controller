-- Single-target priorities. R.cast consumes player events. R.choose has no
-- side effects and can be replayed with a snapshot and a spell availability map.
local R = {}
AdamController.Rotation = R

R.builders = {"Mutilate","Hemorrhage","Sinister Strike"}
R.responseWindow = 0.85
local gain = {
    ["Sinister Strike"]=1, Hemorrhage=1, Mutilate=2, Backstab=1,
    Ambush=1, Garrote=1, ["Cheap Shot"]=2, Gouge=1, ["Ghostly Strike"]=1,
}
local spends = {
    Eviscerate=true, ["Slice and Dice"]=true, ["Kidney Shot"]=true,
    Rupture=true, ["Expose Armor"]=true, Envenom=true,
}
local cooldown = {Shank=10, Kick=10, ["Kidney Shot"]=20}
local breaksOnDamage = {Gouge=4, Blind=10, Sap=25}
local openers = {pvp={"Cheap Shot","Ambush","Garrote"},pve={"Ambush","Garrote","Cheap Shot"}}
local SLICE = "Slice and Dice"

function R.resetTarget(s)
    s.points, s.firstHit, s.hold, s.stun = 0, nil, 0, 0
    s.firstBuilder,s.firstMelee = nil,nil
end

function R.new()
    local s = {ready={}, used={}, slice=0, nextAction=0, spent=0}
    R.resetTarget(s)
    return s
end

-- Base timers are fallbacks, never proof that a spell is ready. Buffs and
-- personal cooldowns carry across target changes. Estimated points do not.
function R.cast(s, name, now, talents)
    if name=="Throw" then
        s.firstHit=s.firstHit or now
        s.nextAction=now+0.75
        -- Observed on this character. The live cooldown wins when readable.
        s.ready.Throw=now+1.2
        return true
    end
    if name=="Preparation" then
        s.ready,s.used={},{}
        return true
    end
    if cooldown[name] then
        s.used[name]=now
        local reduction=name=="Shank" and 0.4*(talents["Flash of Steel"] or 0) or 0
        s.ready[name] = now + cooldown[name] - reduction
    end
    if breaksOnDamage[name] then s.hold = now + breaksOnDamage[name] end
    if not (gain[name] or spends[name] or name=="Shank") then
        return cooldown[name]~=nil or breaksOnDamage[name]~=nil
    end

    if name~="Gouge" then s.hold = 0 end
    s.firstHit = s.firstHit or now
    s.firstMelee = s.firstMelee or now
    s.nextAction = now + 0.75
    if name=="Cheap Shot" then s.stun = now + 4 end
    -- An opener with Poised can cost only 20 energy. A single successful
    -- builder is weak evidence of low energy when UnitPower is unavailable.
    if name=="Shank" then
        s.lastSpend,s.spent = nil,0
        -- Lower ranks have a chance to proc. Only predict a guaranteed gain.
        if talents["Boot Knife"]==5 then s.points = math.min(5,s.points+2) end
        return true
    end
    s.spent = s.lastSpend and now-s.lastSpend<=4 and now+3 or 0
    s.lastSpend = now
    if spends[name] then
        if name==SLICE then
            local bonus=0.15*(talents["Improved Slice and Dice"] or 0)
            s.slice = now + (6 + 3*math.max(1,s.points))*(1+bonus)
        elseif name=="Kidney Shot" then
            s.stun = now + 1 + s.points
        end
        s.points,s.firstBuilder = 0,nil
    else
        s.firstBuilder = s.firstBuilder or now
        s.points = math.min(5,s.points+gain[name])
    end
    return true
end

local function finisher(s,c,check)
    local cp, hp = s.points, c.hp
    if cp<2 then return end
    if hp and hp<=0.20 then return "Eviscerate" end
    if c.pvp then
        if cp<4 then return end
        if (not hp or hp>0.35) and check("Kidney Shot")=="ready" then return "Kidney Shot" end
        return "Eviscerate"
    end
    -- A normal leveling mob can be almost dead at ten seconds. A slow
    -- approach, stun or ranged pull doesn't prove it's worth buying haste.
    if not c.elite then
        if hp and hp<=0.25 then return "Eviscerate" end
        if c.level<42 and not hp and not c.estimated and c.combat then
            if cp>=3 or (s.firstBuilder and c.now-s.firstBuilder>=6) then
                return "Eviscerate"
            end
        end
    end
    local sustained = c.elite or (hp and hp>0.50 and s.firstMelee and c.now-s.firstMelee>=10)
    if (sustained or c.level>=42) and (not hp or hp>0.35)
        and c.now+1>=s.slice and check(SLICE)~="missing" then return SLICE end
    if cp>=(sustained and 5 or 4) then return "Eviscerate" end
end

-- A failed availability check applies ONLY to that spell. For instance a
-- failed interrupt must not turn a usable builder into an energy warning.
function R.choose(s,c,check)
    local now = c.now
    if now<s.hold and not c.interrupt then return nil,"holding crowd control" end
    if c.interrupt and check("Kick")=="ready" then return "Kick","interrupt" end
    if now<s.nextAction then return nil,"recovering" end
    if c.stealth then
        for _,name in ipairs(c.pvp and openers.pvp or openers.pve) do
            if check(name)=="ready" then
                return name, name=="Cheap Shot" and "stun opener" or "open from behind"
            end
        end
        return nil,"waiting for opener"
    end
    if c.pvp and c.canSneak and not s.firstHit and s.points==0 and check("Stealth")=="ready" then
        return "Stealth","prepare opener"
    end

    -- A runner can leave melee even with points available for a finisher.
    -- Only switch to Throw on this fight's target, never to start a pull.
    if c.combat and (s.firstHit or c.attackingPlayer) and c.melee
        and check(c.melee)=="range" then
        local ranged=check("Throw")
        if ranged=="ready" then return "Throw","out of melee" end
        if ranged=="cooldown" then return nil,"recovering" end
        return nil,"out of range",c.melee
    end

    local spend = finisher(s,c,check)
    local status = spend and check(spend)
    if status=="ready" then
        if spend=="Kidney Shot" then
            if now<s.stun-0.15 then return nil,"waiting for the stun to end" end
            return spend,"stun for pressure"
        end
        return spend, spend==SLICE and "maintain haste" or "spend points"
    end
    -- Use the short cast-history estimate only when power is hidden.
    local low = (c.energy and c.energy<60) or (not c.energy and now<s.spent)
    if (low or status=="power") and check("Shank")=="ready" then return "Shank","recover energy" end
    if spend then
        -- An estimated finisher may be unusable after a missed builder.
        -- Never overbuild when the client's actual point count is available.
        if status=="power" or status=="range" or (status~="missing" and not c.estimated)
            or (s.points==5 and not c.estimated) then
            return nil,spend.." / "..status,status=="power" and spend or nil
        end
    end
    local why,waitingFor
    for _,name in ipairs(R.builders) do
        local usable=check(name)
        if usable=="ready" then return name,"build points" end
        if usable=="power" and check("Shank")=="ready" then return "Shank","recover energy" end
        if usable~="missing" and not why then
            why=name.." / "..usable
            if usable=="power" then waitingFor=name end
        end
    end
    return nil,why or "no builder on Set 1",waitingFor
end

-- The simulated player acts on the prompt they saw a moment ago. These
-- synthetic 35s trials measure cue stability, not real game DPS.
local t=TEST
local cost={[21]=40,[14]=5,[23]=35,[9]=25,[3]=25,[19]=25,[22]=60,[32]=60}
local function trial(lag,phase,pvp,private)
    t.hp,t.pvp,t.enemy,t.combat,t.stealth=100,pvp,true,false,true
    t.points,t.energy,t.cd,t.starved,t.casting,t.locked=0,100,{}, {},nil,false
    t.class=pvp and "normal" or "elite"
    event("PLAYER_ENTERING_WORLD")
    local energy,points=100,0
    local nextTry,chosen,displayed,frame=0,nil,nil,0
    local attempts,switches,instants,completed=0,0,0,0
    local blank=0
    for i=0,349 do
        t.now=t.now+0.1
        if (i+phase)%20==0 then energy=math.min(100,energy+20) end
        t.energy=private and SECRET or energy
        t.points=private and SECRET or points
        t.hp=private and SECRET or 100-i*0.27
        if i==150 or i==270 then t.casting="Heal" elseif i==170 or i==290 then t.casting=nil end
        for unit,value in pairs(cost) do t.starved[t.rows[unit]]=energy<value end
        t.OnUpdate(nil,0.1)
        blank=t.prompt and 0 or blank+1
        assert(blank<=16,"more than 1.6s of unexplained downtime")
        local current
        if t.prompt and t.prompt.key.text~="Wait for energy" then
            for u,spell in pairs(t.rows) do if spell==t.prompt.move.text then current=u;break end end
            assert(cost[current] and energy>=cost[current],"unaffordable hint")
        end
        if t.casting and t.casting=="Heal" and (i==150 or i==270) and energy>=25 then
            assert(current==3,"late interrupt");instants=instants+1
        end
        if displayed~=current then
            if chosen and current and chosen~=current and current~=3 and chosen~=3 then
                switches=switches+1
            end
            chosen,displayed,frame=current,current,i
        end
        if chosen and i-frame>=lag and i>=nextTry then
            local u=chosen
            attempts=attempts+1
            if not t.combat then t.combat=true;event("PLAYER_REGEN_DISABLED") end
            energy=energy-cost[u]
            if u==14 then energy=math.min(100,energy+15)
            elseif u==3 then t.casting=nil
            elseif u==23 or u==9 or u==19 then points=0;completed=completed+1
            else points=math.min(5,points+(u==22 and 2 or 1)) end
            t.stealth=false;cast(t.rows[u]);chosen,displayed=nil,nil
            if u~=3 then nextTry=i+10 end
        end
    end
    assert(attempts>=8 and completed>=1,"test sequence stalled")
    return attempts,switches,instants,completed
end
local runs,casts,changes,kicks,spends=0,0,0,0,0
for _,lag in ipairs({3,5,8}) do
    for phase=0,19 do
        for _,pvp in ipairs({false,true}) do
            for _,private in ipairs({false,true}) do
                local a,b,c,d=trial(lag,phase,pvp,private)
                runs,casts,changes,kicks,spends=runs+1,casts+a,changes+b,kicks+c,spends+d
            end
        end
    end
end
return runs,casts,changes,kicks,spends

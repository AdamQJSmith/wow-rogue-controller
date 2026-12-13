-- Vary the pause between the two strikes around the six-second fallback.
-- Hold the selected target and its range, points and available spells fixed
-- while the player is reaching for the indicated button. Real interrupts,
-- range changes and newly visible health are separate, intentional overrides.
local t=TEST
local runs,changed,finishers=0,0,0
local function tick()
    t.now=t.now+0.1
    t.OnUpdate(nil,0.1)
    return t.prompt and t.prompt.move.text
end
local function run(gap,delay,hp)
    t.combat,t.enemy,t.energy,t.hp,t.points=false,true,SECRET,SECRET,0
    event("PLAYER_ENTERING_WORLD")
    assert(tick()=="Sinister Strike")
    t.combat=true
    event("PLAYER_REGEN_DISABLED")
    cast("Sinister Strike")
    t.points=1
    for _=1,gap do tick() end
    cast("Sinister Strike")
    t.points,t.hp=2,hp
    local move
    for _=1,10 do
        move=tick()
        if move then break end
    end
    assert(move=="Sinister Strike" or move=="Shank" or move=="Eviscerate","no usable follow-up")
    if hp==24 or (hp==SECRET and gap>=60) then assert(move=="Eviscerate","late finisher") end
    if hp==90 then assert(move~="Eviscerate","premature finisher") end
    if move=="Eviscerate" then finishers=finishers+1 end
    local switched=false
    for _=1,delay do
        if tick()~=move then switched=true end
    end
    if switched then changed=changed+1 end
    runs=runs+1
    t.enemy=false
    assert(not tick(),"lingering cue")
end
for gap=10,90 do
    for delay=3,8 do
        for _,hp in ipairs({SECRET,24,90}) do run(gap,delay,hp) end
    end
end
return runs,changed,finishers

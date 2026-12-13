-- Read the live controller bar. These hints never operate the buttons.
local R = AdamController.Rotation
local review = AdamController.Review
local driver = CreateFrame("Frame")
local state, talents = R.new(), {}
local actions, marks, slots, changed = {}, {}, {}, {}
local page, builder, active, preview, lastCast, prompt
local running, dirty, talentDirty = false, true, true
local elapsed, nextScan = 0, 0
local current, message, lastHint, lastError = nil, "starting"
local castMark, castPrompt
local cueStart, cuePoints, cueMode, cueReason, cueEstimated
local waitingFor, waitingSince, waitingTitle
local facingUntil,facingMove=0,nil
local behindUntil=0
local colors = {pve={1,0.79,0.12}, pvp={0.12,1,0.96}, kick={1,0.27,0.14}}
local demo = {"builder","Shank","Garrote","Eviscerate","Throw","Cheap Shot","Kidney Shot","Kick"}

local function say(s) print("|cff87dfffRogue guide:|r "..s) end
local function plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function read(fn,...)
    if not fn then return nil end
    local ok, v = pcall(fn,...)
    if ok then return plain(v) end
    return nil
end
local function spellName(id)
    if not id then return end
    local name = read(C_Spell.GetSpellName,id)
    if name then return name end
    local info = read(C_Spell.GetSpellInfo,id)
    if info then return plain(info.name) end
end

-- A small in-memory history for field diagnosis. Only decisions and the
-- player's own relevant spells are kept. No target identifiers or saved log.
local history, lastDecision = {}, nil
local function record(now,line)
    if #history==8 then table.remove(history,1) end
    history[#history+1] = {time=now,line=line}
end

-- Use committed ranks only. Missing talent info means base timers and no
-- guaranteed bonus points. Scan on changes, never inside a combat tick.
local function activeTalents()
    local api=C_Traits
    if not api or not C_ClassTalents then return {} end
    local config=read(C_ClassTalents.GetActiveConfigID)
    local info=config and read(api.GetConfigInfo,config)
    local ranks={}
    for _,tree in ipairs(info and info.treeIDs or {}) do
        for _,nodeID in ipairs(read(api.GetTreeNodes,tree) or {}) do
            local node=read(api.GetNodeInfo,config,nodeID)
            local entry=node and node.activeEntry
            local rank=node and plain(node.activeRank)
            if entry and rank and rank>0 then
                local data=read(api.GetEntryInfo,config,entry.entryID)
                local def=data and data.definitionID and read(api.GetDefinitionInfo,data.definitionID)
                local name=def and spellName(plain(def.spellID))
                if name then ranks[name]=rank end
            end
        end
    end
    return ranks
end

-- Independent frames leave action buttons, their click handlers and bindings
-- untouched. Anchor once outside combat so the brackets follow bar scaling.
local function makeMark(button)
    local f = CreateFrame("Frame",nil,UIParent)
    f:EnableMouse(false)
    f:SetFrameStrata("HIGH")
    f:SetPoint("TOPLEFT",button,"TOPLEFT",-2,2)
    f:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",2,-2)
    f:Hide()
    f.ink = {}
    local function line(point,w,h,x,y,layer,opacity)
        local t = f:CreateTexture(nil,layer)
        t:SetPoint(point,f,point,x,y)
        t:SetSize(w,h)
        if layer=="BACKGROUND" then t:SetColorTexture(0.04,0.035,0.02,0.96)
        else
            t:SetColorTexture(1,1,1,opacity)
            f.ink[#f.ink+1] = t
        end
    end
    for _,top in ipairs({"TOP","BOTTOM"}) do
        for _,side in ipairs({"LEFT","RIGHT"}) do
            local p, x, y = top..side, side=="LEFT" and 1 or -1, top=="TOP" and -1 or 1
            line(p,12,5,-x,-y,"BACKGROUND")
            line(p,5,12,-x,-y,"BACKGROUND")
            line(p,10,3,0,0,"ARTWORK",1)
            line(p,3,10,0,0,"ARTWORK",1)
        end
    end
    -- Small pointer in the gap above the chosen icon.
    for i=0,3 do
        line("TOP",11-i*2,2,0,7-i*1.5,"BACKGROUND")
        line("TOP",9-i*2,1.5,0,6-i*1.5,"ARTWORK",1)
    end
    f.button = button
    return f
end

-- Use the actual slot rather than the spell name. A moved spell must also
-- move the finger prompt. Physical face letters differ between controllers.
local directions={"D-pad Left","D-pad Up","D-pad Right","D-pad Down"}
local pads={
    switch={mod={"","ZL + ","ZR + ","ZL + ZR + "},face={"Y","X","A","B"}},
    ps={mod={"","L2 + ","R2 + ","L2 + R2 + "},face={"Square","Triangle","Circle","Cross"}},
    xbox={mod={"","LT + ","RT + ","LT + RT + "},face={"X","Y","B","A"}},
}
local function chord(unit)
    local pad=pads[AdamControllerDB.advisorKeys] or pads.switch
    local index=(unit-1)%8
    local key=index<4 and directions[index+1] or pad.face[index-3]
    return pad.mod[math.floor((unit-1)/8)+1]..key
end

-- The free space between the controller shoulders stays put even while
-- holding a trigger. Keep one prompt there and leave the icons uncovered.
local function makePrompt()
    local f=CreateFrame("Frame",nil,UIParent)
    f:EnableMouse(false)
    f:SetFrameStrata("HIGH")
    f:SetSize(196,46)
    f:SetPoint("BOTTOM",GamepadMainActionBarFrame,"TOP",0,10)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(0.02,0.026,0.042,0.86)
    local function text(y,size)
        local label=f:CreateFontString(nil,"OVERLAY")
        label:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE")
        label:SetPoint("CENTER",f,"CENTER",0,y)
        return label
    end
    f.key=text(9,18)
    f.keySize=18
    f.move=text(-11,13)
    f:Hide()
    return f
end

local function setTitle(f,title)
    -- A double-trigger D-pad chord can be longer than the normal panel.
    local size=#title>16 and 15 or 18
    if size~=f.keySize then
        f.key:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE")
        f.keySize=size
    end
    f.key:SetText(title)
end

-- Reset the two presentation alternatives before the next sample.
local function endCastDisplay()
    if not castMark then return end
    castMark:Hide()
    castMark:SetAlpha(1)
    castPrompt:Hide()
    if active then active:SetAlpha(1) end
    prompt:SetAlpha(1)
    castMark=nil
end

local function clear(reason)
    endCastDisplay()
    if active then active:Hide(); active=nil end
    if prompt and prompt.visible then prompt:Hide();prompt.visible=false end
    cueStart,waitingFor,waitingSince,facingMove=nil,nil,nil,nil
    current, message = nil, reason
end

-- Explain a temporary obstacle without lighting a button the player cannot use.
local function showAdvice(title,name)
    if not prompt or prompt.visible or AdamControllerDB.advisorKeys=="off" then return end
    setTitle(prompt,title)
    prompt.key:SetTextColor(0.77,0.80,0.85)
    prompt.move:SetText(name)
    prompt:Show()
    prompt.visible,prompt.tint=true,nil
end

local function waitForAction(title,name,detail,now)
    if waitingFor~=name or waitingTitle~=title then
        clear(detail)
        waitingFor,waitingSince,waitingTitle=name,now,title
    end
    message=detail
    if now-waitingSince>=0.30 then showAdvice(title,name) end
end

local function identify(slot)
    local ok, kind, id, _, spell=pcall(GetActionInfo,slot)
    if not ok or (issecretvalue and issecretvalue(kind)) then return nil,"hidden" end
    if kind~="spell" then return nil,"empty or not a spell" end
    local sid=plain(spell) or plain(id)
    if not sid then return nil,"hidden" end
    return sid
end

local function scan(now)
    nextScan = now+1
    if InCombatLockdown() then return end
    local util = GamepadActionBarBindingUtil
    page = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    if not page or not util then return end
    if not prompt then prompt=makePrompt() end
    if talentDirty then
        local ok, result=pcall(activeTalents)
        talents=ok and result or {}
        talentDirty=false
    end
    local mapped = {}
    for u=1,32 do
        if util.IsBindablePageUnitSlotID(u) then
            local slot = util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(1,u)
            slots[slot]=true
            local sid=identify(slot)
            local name=spellName(sid)
            if name and not mapped[name] and (read(IsPlayerSpell,sid)
                or read(C_SpellBook and C_SpellBook.IsSpellInSpellBook,sid)) then
                local button=page:GetControllerActionButtonFromSlot(u)
                if button then
                    mapped[name]={id=sid,unit=u,slot=slot}
                    if not marks[u] or marks[u].button~=button then marks[u]=makeMark(button) end
                end
            end
        end
    end
    actions, changed, builder = mapped, {}, nil
    for _,name in ipairs(R.builders) do
        if mapped[name] then builder=name; break end
    end
    if mapped.Kick and prompt.SetAlphaFromBoolean and not castPrompt then
        castPrompt=makePrompt()
        castPrompt.key:SetTextColor(unpack(colors.kick))
        castPrompt.move:SetText("Kick")
    end
    dirty = not next(actions)
end

local function verifiedMark(name,now)
    local a = actions[name]
    if not a then return nil,"no matching button" end
    local f = marks[a.unit]
    local b = f and f.button
    if not b or not plain(b:IsVisible()) or plain(b:GetID())~=a.slot then
        return nil,"button hidden or page changing"
    end
    -- A slot number alone cannot prove that the original spell is still
    -- there. Never reuse a changed slot until its identity is verified.
    local id,why=identify(a.slot)
    local trusted = why=="hidden" and InCombatLockdown() and not changed[a.slot]
    if id~=a.id and not trusted then
        if not dirty then dirty,nextScan=true,now+0.12 end
        return nil,"slot changed"
    end
    return f
end

local function paint(f,tint)
    if f.tint~=tint then
        for _,t in ipairs(f.ink) do t:SetVertexColor(unpack(tint)) end
        f.tint=tint
    end
end

local function show(name,mode,reason,now)
    local f,why=verifiedMark(name,now)
    if not f then return clear(why) end
    local a=actions[name]
    local tint = name=="Kick" and colors.kick or colors[mode]
    paint(f,tint)
    if active~=f then
        clear()
        f:Show()
        active=f
    end
    f:SetAlpha(0.88+0.12*math.sin(now*7))
    if AdamControllerDB.advisorKeys~="off" and prompt and
        (not prompt.visible or prompt.tint~=tint or current~=name) then
        setTitle(prompt,chord(a.unit))
        prompt.key:SetTextColor(unpack(tint))
        prompt.move:SetText(name)
        prompt:Show()
        prompt.visible,prompt.tint=true,tint
    end
    current, message = name, mode:upper().." / "..reason
    if not preview then lastHint=name.." / "..message end
end

local function modeForTarget()
    local mode = AdamControllerDB.advisor
    if mode=="pvp" or mode=="pve" then return mode end
    if read(UnitIsPlayer,"target") or read(UnitPlayerControlled,"target") then return "pvp" end
    if IsInInstance then
        local _,kind=IsInInstance()
        if plain(kind)=="pvp" or plain(kind)=="arena" then return "pvp" end
    end
    return "pve"
end

local function castInfo(fn,channel)
    if not fn then return end
    local ok,name,_,_,_,_,trade,seventh,eighth,_,tenth,eleventh=pcall(fn,"target")
    if not ok then return end
    local bar,locked=tenth,eighth
    if channel then bar,locked=eleventh,seventh end
    if not plain(name) and type(plain(bar))~="number" and plain(trade)~=false then return end
    if issecretvalue and issecretvalue(locked) then return false,locked end
    return locked==false
end

local function needsEnergy(id,energy)
    if not energy then return false end
    local costs=read(C_Spell.GetSpellPowerCost,id)
    if not costs then return false end
    for _,cost in ipairs(costs) do
        local value=plain(cost.cost)
        if plain(cost.type)==Enum.PowerType.Energy and type(value)=="number" and value>energy then
            return true
        end
    end
    return false
end

local meleeChecked,meleeReach,lastOutside
local function rangeFor(a,allowSlot)
    local range=read(C_Spell.IsSpellInRange,a.id,"target")
    if range==nil and allowSlot then
        range=read(C_ActionBar and C_ActionBar.IsActionInRange or IsActionInRange,a.slot)
    end
    if range==false or range==0 then return false end
    if range==true or range==1 then return true end
end

-- Share one range sample between Kick and the builder. Only bridge a brief
-- gap in an existing Throw cue. Throw still needs fresh proof of its own range.
local function meleeRange(now)
    if meleeChecked then return meleeReach end
    meleeChecked=true
    meleeReach=rangeFor(actions[builder],true)
    if meleeReach==false then lastOutside=now
    elseif meleeReach then lastOutside=nil
    elseif current=="Throw" and lastOutside and now-lastOutside<=0.25 then
        meleeReach=false
    end
    return meleeReach
end

local function availability(name,now,energy)
    local a=actions[name]
    if not a then return "missing" end
    if now<behindUntil and (name=="Garrote" or name=="Ambush") then return "position" end
    -- On the success frame the API can still report the previous ready state.
    if state.used[name] and now-state.used[name]<0.3 then return "cooldown" end
    local readyAt=state.ready[name] or 0
    local cd=read(C_Spell.GetSpellCooldown,a.id)
    if cd then
        local duration, start=plain(cd.duration),plain(cd.startTime)
        if plain(cd.isEnabled)==false then return "disabled" end
        if duration==0 then
            readyAt=0
        elseif duration and (duration>1.5 or name=="Throw") and start then
            readyAt=start+duration
        end
    end
    if readyAt>now then return "cooldown" end
    if name~="Slice and Dice" and name~="Stealth" then
        local range
        if name==builder then range=meleeRange(now)
        else
            range=rangeFor(a,name=="Throw" or name=="Kick")
            if name=="Kick" and range==nil and builder then range=meleeRange(now) end
        end
        if range==false then return "range" end
        -- Throw has a minimum distance too. A hidden range is insufficient.
        if name=="Throw" and range~=true then return "unknown range" end
    end
    if C_Spell.IsSpellUsable then
        local ok,usable,starved=pcall(C_Spell.IsSpellUsable,a.id)
        if ok and plain(usable)~=nil then
            if usable then return "ready" end
            return plain(starved) and "power" or "unusable"
        end
    end
    if needsEnergy(a.id,energy) then return "power" end
    return "ready"
end

-- One result per spell per tick. The priority function can check a spell
-- twice without calling the game twice or seeing mixed readiness states.
local checked, sampleTime, sampleEnergy={},0,nil
local function check(name)
    if not checked[name] then checked[name]=availability(name,sampleTime,sampleEnergy) end
    return checked[name]
end

-- WoW chooses which pair to draw. Never inspect the protected flag or
-- read alpha back. A shielded cast leaves the ordinary move visible.
local function drawCastChoice(locked,now)
    if not castPrompt or not issecretvalue or not issecretvalue(locked)
        or now<facingUntil or check("Kick")~="ready" then return end
    local f=verifiedMark("Kick",now)
    if not f or f==active or not f.SetAlphaFromBoolean then return end
    castMark=f
    paint(f,colors.kick)
    f:SetAlphaFromBoolean(locked,0,1)
    f:Show()
    if active then active:SetAlphaFromBoolean(locked,1,0) end
    if AdamControllerDB.advisorKeys~="off" then
        setTitle(castPrompt,chord(actions.Kick.unit))
        castPrompt:SetAlphaFromBoolean(locked,0,1)
        castPrompt:Show()
        prompt:SetAlphaFromBoolean(locked,1,0)
    end
end

-- Give a player time to complete a trigger + button chord when a resource
-- tick or timer changes the preferred move. This is not a delay on new cues.
-- Casts, target changes, hidden buttons and pauses all clear the old cue.
local function keepCue(name,c,mode)
    if not cueStart or not name or not current or name==current then return false end
    if name=="Throw" or current=="Throw" then return false end
    if c.now-cueStart>=R.responseWindow or mode~=cueMode or state.points~=cuePoints then return false end
    if c.stealth or name=="Stealth" or name=="Kick" or current=="Kick" then return false end
    -- A newly visible kill window should interrupt a builder immediately.
    -- A two-point fallback driven solely by elapsed time can wait until
    -- the player has finished entering the existing, still usable chord.
    if name=="Eviscerate" and (c.hp or state.points~=2) then return false end
    if name=="Shank" and state.points>=2 and check("Eviscerate")=="power" then return false end
    if current=="Shank" and c.energy and c.energy>=80 then return false end
    if cueReason~="build points" and cueReason~="recover energy"
        and not (current=="Eviscerate" and name=="Kidney Shot") then return false end
    return check(current)=="ready"
end

local function recommend(now)
    local mode=modeForTarget()
    local points=read(GetComboPoints,"player","target")
    if type(points)=="number" and points>=0 and points<=5 then
        state.points=points
    else
        points=nil
    end
    local slice=actions["Slice and Dice"]
    if slice and C_UnitAuras and state.points>=2 and mode=="pve" then
        local buff=read(C_UnitAuras.GetPlayerAuraBySpellID,slice.id)
        local expires=buff and plain(buff.expirationTime)
        if type(expires)=="number" and expires>now then state.slice=expires end
    end
    local hp, max=read(UnitHealth,"target"),read(UnitHealthMax,"target")
    local class=read(UnitClassification,"target")
    local stealth=read(IsStealthed)
    local combat=InCombatLockdown()
    local interrupt,locked=castInfo(UnitCastingInfo,false)
    if interrupt==nil then interrupt,locked=castInfo(UnitChannelInfo,true) end
    local c={
        now=now, pvp=mode=="pvp", level=read(UnitLevel,"player") or 1,
        stealth=stealth, estimated=points==nil,
        canSneak=stealth==false and not combat,
        combat=combat, melee=builder,
        attackingPlayer=combat and not state.firstHit and read(UnitAffectingCombat,"target")
            and read(UnitIsUnit,"targettarget","player"),
        hp=hp and max and max>0 and hp/max or nil,
        energy=read(UnitPower,"player",Enum.PowerType.Energy),
        elite=class=="elite" or class=="worldboss" or class=="rareelite",
        interrupt=interrupt,
    }
    if c.interrupt then state.hold=0 end
    for name in pairs(checked) do checked[name]=nil end
    sampleTime,sampleEnergy,meleeChecked=now,c.energy,false
    local name,why,waiting=R.choose(state,c,check)
    if keepCue(name,c,mode) then name,why=current,cueReason end
    local newCue=name~=current or cuePoints~=state.points or cueMode~=mode
    local detail=why.." / "..(c.estimated and "~" or "")..state.points.." CP"
    if name and now<facingUntil then
        if facingMove~=name then
            clear("face target")
            facingMove=name
            local label=name
            if name=="Throw" and verifiedMark(name,now) then
                label=chord(actions.Throw.unit).."  Throw"
            end
            showAdvice("Face target",label)
        end
    elseif name then
        show(name,mode,detail,now)
    elseif waiting and combat and AdamControllerDB.advisorKeys~="off" then
        local title=why=="out of range" and "Out of range" or "Wait for energy"
        waitForAction(title,waiting,detail,now)
    else clear(detail) end
    if current and newCue then
        cueStart,cueMode,cuePoints,cueReason=now,mode,state.points,why
    end
    cueEstimated=c.estimated
    drawCastChoice(locked,now)
    local decision=mode.." "..(current or "wait").." / "..(current and detail or message)
    if castMark then decision=decision.." / Kick?" end
    if decision~=lastDecision and (castMark or why~="recovering") then
        local health=c.hp and string.format("%d%%",c.hp*100+0.5) or "HP?"
        local label=current and (current.." "..(c.estimated and "~" or "")..state.points.."CP") or message
        record(now,mode.." "..label.." "..health..(c.energy and (" "..c.energy.."E") or " E?")
            ..(castMark and " Kick?" or ""))
        lastDecision=decision
    end
end

-- Enveloping Winds does not reliably clear HasFullControl. The built-in
-- full-duration control warning takes precedence over a range prompt.
local stopsAttack={STUN=true,STUN_MECHANIC=true,FEAR=true,FEAR_MECHANIC=true,
    CONFUSE=true,CHARM=true,PACIFY=true,PACIFYSILENCE=true,POSSESS=true,
    SLEEP=true,HORROR=true,BANISH=true}
local function controlLost()
    if read(HasFullControl)==false then return true end
    local api=C_LossOfControl
    if not api then return false end
    local count=read(api.GetActiveLossOfControlDataCount)
    if type(count)~="number" then return false end
    for i=1,count do
        local data=read(api.GetActiveLossOfControlData,i)
        if data then
            local kind=plain(data.locType)
            if stopsAttack[kind] or (not kind and plain(data.displayType)==2) then return true end
        end
    end
    return false
end

local function update()
    endCastDisplay()
    local db=AdamControllerDB
    if not running or not db or not db.installed then return clear("layout inactive") end
    local now=GetTime()
    if preview and (now-preview>=#demo*2 or InCombatLockdown()) then preview=nil end
    if not preview and db.advisor=="off" then return clear("off") end
    if dirty and now>=nextScan then scan(now) end
    if not page or not next(actions) then return clear("waiting for controller bar") end
    if plain(page:GetCurrentPage())~=1 or not plain(page:IsVisible()) then return clear("switch to Combat set 1") end
    if plain(UnitIsDeadOrGhost("player")) or plain(IsMounted()) then return clear("dead or mounted") end
    -- Controller chat stays focused after a slash command. Only the explicit
    -- preview can run while it has focus.
    if preview then
        local i=math.floor((now-preview)/2)+1
        local name=demo[i]=="builder" and builder or demo[i]
        return show(name,i<=5 and "pve" or "pvp","demo",now)
    end
    if not plain(UnitExists("target")) or not plain(UnitCanAttack("player","target"))
        or plain(UnitIsDeadOrGhost("target")) then return clear("select a live enemy") end
    local inputs=GamepadSharedUtility and GamepadSharedUtility.InputBindingManager
    if GetCurrentKeyBoardFocus() or GetCursorInfo() or (inputs and not inputs:IsOnlyCoreBindingSetActive()) then
        return clear("menu or text input")
    end
    if controlLost() then return clear("control lost") end
    if read(UnitChannelInfo,"player") or read(UnitCastingInfo,"player") then
        return clear("already casting")
    end
    recommend(now)
end

local function issue(err)
    lastError=plain(err) or "combat data unavailable"
    clear("paused")
end

local function tracking()
    return running and AdamControllerDB and AdamControllerDB.installed and AdamControllerDB.advisor~="off"
end

-- Observe the final verified prompt, including pauses that occur before
-- recommend(). Do not use a protected Kick flag to infer what was drawn.
local function observe(now)
    local pause
    if message=="control lost" then pause="Control lost"
    elseif message=="face target" then pause="Face target"
    elseif waitingFor and prompt and prompt.visible then
        pause=waitingTitle=="Out of range" and waitingTitle or "Energy"
    elseif message and message:find("^holding crowd control") then pause="Holding CC" end
    review.sample(now,current,castMark~=nil,cueMode,cuePoints,cueEstimated,pause)
end

local function tick()
    update()
    if tracking() and not preview and InCombatLockdown() then
        local now=GetTime()
        review.start(now)
        observe(now)
    end
end

driver:SetScript("OnUpdate",function(_,dt)
    if not running then return end
    elapsed=elapsed+dt
    if elapsed<0.09 then return end
    elapsed=0
    local ok,why=pcall(tick)
    if not ok then issue(why) end
end)

local function onCast(unit,token,id)
    if plain(unit)~="player" then return end
    local guid=plain(token)
    if guid and guid~="" and guid==lastCast then return end
    local name=spellName(plain(id))
    if not name then return end
    lastCast=guid
    local now=GetTime()
    if R.cast(state,name,now,talents) then
        facingUntil,behindUntil=0,0
        if tracking() and not preview then
            review.cast(now,name,current,castMark~=nil,cueMode,cuePoints,cueEstimated)
            record(now,"cast "..name)
        end
        clear("updating after cast")
        lastDecision=nil
    end
end

local function onEvent(event,unit,token,id)
    if event=="PLAYER_ENTERING_WORLD" then
        facingUntil,behindUntil=0,0
        running=select(2,UnitClass("player"))=="ROGUE"
        state,preview,dirty,talentDirty,nextScan=R.new(),nil,true,true,0
        lastCast,lastHint,lastDecision,lastError=nil,nil,nil,nil
        history={}
        review.reset()
        clear("starting")
    elseif event=="PLAYER_LEAVING_WORLD" then
        review.reset()
        running=false
        clear("zoning")
    elseif not running then return
    elseif event=="UI_ERROR_MESSAGE" then
        -- The game reports facing after a failed attempt. Never infer it
        -- from the camera or retain the warning across targets.
        local errorText=plain(token)
        if not errorText or not (current or facingUntil>GetTime()) then return end
        if (current=="Garrote" or current=="Ambush") and (errorText==SPELL_FAILED_NOT_BEHIND
            or errorText=="You must be behind your target.") then
            behindUntil=GetTime()+2
            clear("move behind target")
            return
        end
        if errorText~=ERR_BADATTACKFACING and errorText~=SPELL_FAILED_UNIT_NOT_INFRONT
            and errorText~="You are facing the wrong way!" and errorText~="Target needs to be in front of you." then return end
        facingUntil=GetTime()+1.2
    elseif event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_DEAD" then
        facingUntil,behindUntil=0,0
        if event=="PLAYER_DEAD" then review.finish(GetTime()) else review.target(GetTime()) end
        R.resetTarget(state)
        if event=="PLAYER_DEAD" then state.slice,state.spent,state.nextAction,state.lastSpend=0,0,0,nil end
        preview,lastDecision=nil,nil
        clear("target changed")
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        onCast(unit,token,id)
    elseif event=="PLAYER_REGEN_DISABLED" then
        if preview then preview=nil;clear("entered combat") end
        if tracking() then
            local now=GetTime()
            review.start(now)
            observe(now)
        end
    elseif event=="PLAYER_REGEN_ENABLED" then
        review.finish(GetTime())
        facingUntil,behindUntil=0,0
        state.firstHit,state.firstBuilder,state.firstMelee=nil,nil,nil
        if dirty then nextScan=0 end
    else
        if event=="ACTIONBAR_SLOT_CHANGED" then
            local slot=plain(unit)
            if slot and slot>0 and next(slots) and not slots[slot] then return end
            if slot and slot>0 then changed[slot]=true end
        elseif event=="SPELLS_CHANGED" or event=="TRAIT_CONFIG_UPDATED" then
            talentDirty=true
        end
        if not dirty then dirty,nextScan=true,GetTime()+0.12 end
    end
    elapsed=1
end

driver:SetScript("OnEvent",function(_,event,...)
    local ok,why=pcall(onEvent,event,...)
    if not ok then issue(why) end
end)
driver:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_TARGET_CHANGED",
    "PLAYER_DEAD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","SPELLS_CHANGED",
    "ACTIONBAR_SLOT_CHANGED","PLAYER_EQUIPMENT_CHANGED","UI_ERROR_MESSAGE"}) do driver:RegisterEvent(event) end
if C_Traits then pcall(driver.RegisterEvent,driver,"TRAIT_CONFIG_UPDATED") end

local help="/acdps auto, pve, pvp, off, demo, status, trace, review, keys"
SLASH_ADAMROGUEGUIDE1="/acdps"
SlashCmdList.ADAMROGUEGUIDE=function(text)
    local cmd=text:lower():match("^%s*(%S+)") or "status"
    local db=AdamControllerDB
    if not running or not db or not db.installed then
        return say("Requires the active Rogue controller layout.")
    end
    if cmd=="keys" then
        local option=text:lower():match("^%s*keys%s+(%S+)")
        if not pads[option] and option~="off" then return say("/acdps keys switch, xbox, ps or off") end
        db.advisorKeys=option
        clear("button labels changed")
        say("Button labels "..option:upper()..".")
    elseif cmd=="demo" then
        if InCombatLockdown() then return say("Try the demo out of combat.") end
        preview,dirty,nextScan=GetTime(),true,0
        say((#demo*2).."-second preview on Combat set 1. Gold = PvE, teal = PvP, red = Kick. No casts.")
    elseif cmd=="off" or cmd=="auto" or cmd=="on" or cmd=="pve" or cmd=="pvp" then
        db.advisor=cmd=="on" and "auto" or cmd
        preview,dirty,nextScan,lastError,lastHint,lastDecision=nil,true,0,nil,nil,nil
        if cmd=="off" then history={};review.reset() end
        clear("mode changed")
        say("Mode "..db.advisor:upper()..".")
    elseif cmd=="status" then
        say(AdamController.version.." / "..(db.advisor or "auto"):upper().." / "..
            (current and current.." / " or "")..message.." / "..(builder or "no builder found")..".")
        if lastHint and not current then say("Last suggestion: "..lastHint) end
        if lastError then say("Last issue: "..tostring(lastError)) end
        say(help)
    elseif cmd=="review" then
        review.show(text:match("^%s*%S+%s+(%S+)"))
    elseif cmd=="trace" then
        if #history==0 then return say("No combat hints yet.") end
        local now=GetTime()
        say("Oldest first. ~ estimated. HP? or E? hidden. Kick? conditional.")
        for _,row in ipairs(history) do
            print(string.format("|cffb0b5c0%.1fs ago|r %s",now-row.time,row.line))
        end
    else say(help) end
end

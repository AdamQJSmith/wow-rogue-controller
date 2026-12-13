local AC = {version="2.7.0"}
AdamController = AC
local function say(s) print("|cff87dfffController:|r "..s) end
local function db()
    AdamControllerDB = AdamControllerDB or {}
    return AdamControllerDB
end
local function slot(page,unit)
    return GamepadActionBarBindingUtil.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(page,unit)
end
local function eachSlot(fn)
    for p=1,3 do for u=1,32 do
        if GamepadActionBarBindingUtil.IsBindablePageUnitSlotID(u) then fn(p,u,slot(p,u)) end
    end end
end

-- Directions are left / up / right / down. Face buttons are west / north / east / south.
-- The game owns units 5-8. Blind keeps a visible spot on the control row.
local function rows(groups)
    local result={}
    for first,group in pairs(groups) do
        for i,name in ipairs(group) do result[first+i-1]=name end
    end
    return result
end
local shared=rows({
    [1]={"Sprint","Stealth","Kick","Sap"},
    [13]={"Vanish","Shank","Potion","Bandage"},
    [17]={"Gouge","Evasion","Kidney Shot","Blind"},
    [25]={"Shadowmeld","Distract","Garrote","Elune's Light"},
    [29]={"Mount","Pick Pocket"},
})
local sets={
    rows({[9]={"Slice and Dice","Rupture","Expose Armor","Feint"},
          [21]={"Builder","Cheap Shot","Eviscerate","Throw"},
          [31]={"Backstab","Ambush"}}),
    rows({[9]={"Blade Flurry","Adrenaline Rush","Cold Blood","Preparation"},
          [21]={"Backstab","Ambush","Rupture","Cheap Shot"},
          [31]={"Trinket1","Trinket2"}}),
    rows({[9]={"First Aid","Cooking","Basic Campfire","Find Herbs"},
          [21]={"Fishing","Pick Lock","Disarm Trap","Poisons"},
          [31]={"Food","Hearth"}}),
}
AC.sets=sets
AC.shared=shared

local function spellID(name)
    local info=C_Spell.GetSpellInfo(name)
    if info and (IsPlayerSpell(info.spellID) or C_SpellBook.IsSpellInSpellBook(info.spellID)) then
        return info.spellID
    end
end
local function sameBody(a,b)
    if type(a)~="string" or type(b)~="string" then return false end
    local function normal(s) return (s:gsub("\r\n","\n"):gsub("\r","\n"):gsub("\n+$","")) end
    return normal(a)==normal(b)
end
local function custom(name)
    local index=GetMacroIndexByName(name)
    if index==0 then return false end
    local body=select(3,GetMacroInfo(index))
    local owned=AdamControllerDB and AdamControllerDB.owned
    return not owned or not owned[name] or not sameBody(body,owned[name])
end

local waitingItems={}
local function bagChoices()
    local best={}
    for bag=0,4 do
        for pos=1,C_Container.GetContainerNumSlots(bag) do
            local id=C_Container.GetContainerItemID(bag,pos)
            if id then
                local name,_,_,ilvl,minlvl,_,_,_,_,_,_,class,sub=C_Item.GetItemInfo(id)
                if not name then waitingItems[id]=true
                elseif (minlvl or 0)<=UnitLevel("player") then
                    -- Some Classic mounts are items rather than journal entries.
                    if class==15 and sub==5 and not best.Mount and C_Item.GetItemSpell(id) then
                        best.Mount={id=id}
                    elseif class==Enum.ItemClass.Consumable then
                        local ok,tip=pcall(C_TooltipInfo.GetBagItem,bag,pos)
                        local lines={}
                        for _,line in ipairs(ok and tip and tip.lines or {}) do
                            local t=line.leftText
                            if type(t)=="string" and not (issecretvalue and issecretvalue(t)) then lines[#lines+1]=t end
                        end
                        local text=table.concat(lines," "):lower()
                        local kind
                        if sub==1 and text:find("restores") and text:find("health") then kind="Potion"
                        elseif sub==5 and text:find("health") and text:find("remain seated") and not text:find("well fed") then kind="Food"
                        elseif sub==7 and (text:find("heal") or text:find("health")) then kind="Bandage" end
                        local score=(minlvl or 0)*1000+(ilvl or 0)
                        if kind and (not best[kind] or score>best[kind].score) then best[kind]={id=id,score=score} end
                    end
                end
            end
        end
    end
    return best
end

local function mountAction(bags)
    local fallback
    if C_MountJournal and C_MountJournal.GetMountIDs then
        for _,id in ipairs(C_MountJournal.GetMountIDs()) do
            local name,spell,icon,_,usable,_,_,_,_,hidden,collected=C_MountJournal.GetMountInfoByID(id)
            if name and collected and not hidden then
                local mount={name=name,icon=icon}
                if usable then return mount end
                fallback=fallback or mount
            end
        end
    end
    if bags.Mount then return {name="item:"..bags.Mount.id,item=true} end
    -- Keep the button indoors even when the journal reports every mount unusable.
    return fallback
end

-- Use WoW spell actions for single casts. Keep macros where stopping attacks,
-- self-targeting, dismounting or item selection adds an actual function.
local stopAttack={Vanish="Vanish",Gouge="Gouge",Blind="Blind",Shadowmeld="Meld"}
local function resolve(role,bags)
    if not role then return {} end
    local function macro(name,body,icon)
        return {kind="macro",macroName="AC "..name,body=body,icon=icon or 134400}
    end
    if role=="Blind" and not spellID("Blind") then
        -- Use the same name as the trained macro. No slash commands or attack
        -- changes until training, even if the player taps the icon by mistake.
        return macro("Blind","# Blind: reserved until learned. Updates after training.",
            C_Spell.GetSpellTexture(2094) or 136175)
    elseif role=="Mount" then
        local m=mountAction(bags)
        if m then
            return macro("Mount","#showtooltip "..m.name.."\n"..(m.item and "/use " or "/cast ")..
                "[nomounted,nocombat] "..m.name.."\n/dismount [mounted]",m.icon)
        end
        return {}
    elseif role=="Hearth" then
        return macro("Hearth","#showtooltip item:6948\n/stopmacro [combat]\n/use item:6948")
    elseif role=="Food" or role=="Potion" or role=="Bandage" then
        if not bags[role] then return {} end
        local target=role=="Bandage" and "[@player] " or ""
        local guard=role=="Food" and "/stopmacro [combat]\n" or role=="Bandage" and "/stopmacro [channeling]\n" or ""
        local item="item:"..bags[role].id
        return macro(role,"#showtooltip "..item.."\n"..guard.."/use "..target..item)
    elseif role=="Trinket1" or role=="Trinket2" then
        local index=role=="Trinket1" and 13 or 14
        local id=GetInventoryItemID("player",index)
        if id and C_Item.GetItemSpell(id) then return macro(role,"#showtooltip "..index.."\n/use "..index) end
        return {}
    elseif role=="Builder" then
        role=spellID("Mutilate") and "Mutilate" or spellID("Hemorrhage") and "Hemorrhage" or "Sinister Strike"
    end
    local id=spellID(role)
    if not id then return {} end
    if stopAttack[role] then
        return macro(stopAttack[role],"#showtooltip "..role.."\n/stopattack\n/cast "..role)
    end
    return {kind="spell",id=id}
end

local function read(s)
    local kind,id,sub,spell=GetActionInfo(s)
    return {kind=kind,id=id,sub=sub,spellID=spell,macroName=kind=="macro" and GetActionText(s) or nil}
end
local function matches(a,b)
    if not a or not b or a.kind~=b.kind then return false end
    if not a.kind then return true end
    if a.kind=="macro" then return a.macroName==b.macroName end
    if a.kind=="spell" and a.spellID and a.spellID==b.id then return true end
    return a.id==b.id
end
local function snapshot()
    local snap={slots={},stance=GetCVar("GamepadStanceBarOverride"),when=date("%Y-%m-%d %H:%M:%S")}
    eachSlot(function(_,_,s) snap.slots[s]=read(s) end)
    return snap
end
local function place(s,action)
    if matches(read(s),action) then return true end
    if not action.kind then
        PickupAction(s)
        ClearCursor()
    else
        local fn,id
        if action.kind=="macro" then
            fn,id=PickupMacro,GetMacroIndexByName(action.macroName)
        elseif action.kind=="spell" then fn,id=C_Spell.PickupSpell,action.spellID or action.id
        elseif action.kind=="item" then fn,id=C_Item.PickupItem,action.id end
        if not fn or not id or id==0 then return false end
        GamepadActionBarBindingUtil.AssignActionToGamepadStandardSlot(s,fn,id)
    end
    return matches(read(s),action)
end

local function plan()
    local items=bagChoices()
    local actions,cache,macros={},{},{}
    eachSlot(function(p,u,s)
        local role=sets[p][u] or shared[u]
        assert(role, "Missing role for set "..p.." slot "..u)
        if not cache[role] then cache[role]=resolve(role,items) end
        local action=cache[role]
        actions[s]=action
        if action.macroName then macros[action.macroName]=action end
    end)
    return actions,macros
end

-- Preview and installation share the same checks. Keep generated macros per character.
local function checkMacros(macros)
    local owned=(AdamControllerDB and AdamControllerDB.owned) or {}
    local need=0
    for name,m in pairs(macros) do
        if #m.body>255 then return nil,"Macro too long for "..name end
        local index=GetMacroIndexByName(name)
        if index==0 then
            need=need+1
        elseif not owned[name] or index<=Constants.MacroConsts.MAX_ACCOUNT_MACROS then
            return nil,"Macro name in use: "..name..". Check /macro before retrying."
        end
    end
    local free=Constants.MacroConsts.MAX_CHARACTER_MACROS-select(2,GetNumMacros())
    if need>free then
        return nil,"Need "..need.." free character macro slots. Only "..free.." available."
    end
    return need
end

local function updateMacros(macros)
    local need,reason=checkMacros(macros)
    if not need then return false,reason end
    local data=db()
    data.owned=data.owned or {}
    data.icons=data.icons or {}
    data.custom=data.custom or {}
    for name,m in pairs(macros) do
        local index=GetMacroIndexByName(name)
        if custom(name) then
            data.custom[name]=true
        else
            if index==0 then CreateMacro(name,m.icon,m.body,true)
            elseif not sameBody(data.owned[name],m.body) or data.icons[name]~=m.icon then
                EditMacro(index,name,m.icon,m.body)
            end
            index=GetMacroIndexByName(name)
            local body=index>0 and select(3,GetMacroInfo(index)) or nil
            if not sameBody(body,m.body) then return false,"Could not verify "..name end
            data.owned[name]=body
            data.icons[name]=m.icon
            data.custom[name]=nil
        end
    end
    return true
end

local function ready()
    local util=GamepadActionBarBindingUtil
    if not (util and util.IsBindablePageUnitSlotID and util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID
        and util.AssignActionToGamepadStandardSlot and GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit)
        or (InputUtil and InputUtil.IsGamepadUIEnabled and not InputUtil.IsGamepadUIEnabled()) then
        return false,"Enable Gamepad UI in Options > Gameplay > Gamepad, then reload the UI."
    end
    if GetLocale()~="enUS" and GetLocale()~="enGB" then return false,"An English game client is required." end
    for u=1,32 do
        local bindable=util.IsBindablePageUnitSlotID(u) and true or false
        if bindable ~= (u<5 or u>8) then
            return false,"Unrecognized gamepad layout. No changes made."
        end
    end
    if InCombatLockdown() then return false,"Wait for combat to end." end
    if GetCursorInfo() then return false,"Finish using the cursor first." end
    if select(2,UnitClass("player"))~="ROGUE" then return false,"This layout is for Rogues." end
    if not spellID("Stealth") and not spellID("Sinister Strike") then return false,"Waiting for your spellbook." end
    return true
end
local function protected(action)
    if action.kind=="macro" then return not action.macroName or custom(action.macroName) end
    return action.kind and action.kind~="item" and action.kind~="spell"
end

function AC.preview()
    local ok,reason=ready()
    if not ok then say(reason); return end
    local actions,macros=plan()
    local need,why=checkMacros(macros)
    if not need then say(why); return end
    local changed,kept,empty=0,0,0
    eachSlot(function(_,_,s)
        local old=read(s)
        if protected(old) then kept=kept+1
        elseif not matches(old,actions[s]) then changed=changed+1 end
        if not actions[s].kind then empty=empty+1 end
    end)
    say("Preview only. "..changed.."/84 positions would change, "..kept.." protected, "..need.." new character macros.")
    say(empty.." planned openings for missing skills or items. Use /aclayout install to apply.")
end

local function apply(force)
    local ok,reason=ready()
    if not ok then return false,reason end
    local data=db()
    if not force and data.version~=2 then return false,"Unknown layout version." end
    local before=snapshot()
    local actions,macros=plan()
    local manage,kept={},0
    eachSlot(function(_,_,s)
        local a=before.slots[s]
        if protected(a) or not (force or data.managed and matches(a,data.managed[s])) then
            kept=kept+1
        else
            manage[s]=true
        end
    end)
    local valid,why=updateMacros(macros)
    if not valid then return false,why end
    if not data.original then data.original=before end
    if force then data.beforeCombatLayout=before end
    local written,failed={},nil
    local managed={}
    eachSlot(function(p,u,s)
        if failed or not manage[s] then return end
        if not matches(read(s),actions[s]) then
            written[#written+1]=s
            if not place(s,actions[s]) then
                failed="Set "..p.." slot "..u.." ("..(sets[p][u] or shared[u])..")"
                return
            end
        end
        managed[s]=read(s)
    end)
    if failed then
        local restored=true
        for _,s in ipairs(written) do
            if not place(s,before.slots[s]) then restored=false end
        end
        return false,failed.." failed. "..(restored and "Previous placements kept." or "Check /aclayout previous.")
    end
    if force then SetCVar("GamepadStanceBarOverride",1) end
    data.installed=true
    data.managed=managed
    data.version=2
    local blindSlot=slot(1,20)
    if managed[blindSlot] and not data.custom["AC Blind"] then
        local learned=spellID("Blind")~=nil
        if data.blindLearned~=learned then
            if not learned then
                say("Right trigger + D-pad Down is reserved for Blind. It activates when trained.")
            elseif data.blindLearned==false then
                say("Blind is ready on Right trigger + D-pad Down.")
            end
            data.blindLearned=learned
        end
    end
    if force then
        say("Rogue sets saved. 1 Combat, 2 Special, 3 Utility. Both triggers + top face button for Pick Pocket. Hold both bumpers and tap Left/Right to switch.")
        if kept>0 then say("Kept "..kept.." edited or unowned positions.") end
        AC.audit()
    elseif not data.lastAudit or data.lastAudit.when==nil or #written>0 then
        AC.audit(true)
    end
    return true,#written
end

function AC.audit(quiet)
    local ok,reason=ready()
    if not ok then
        if not quiet then say(reason) end
        return
    end
    local actions=plan()
    local data=db()
    local count,empty,spells,errors=0,0,0,{}
    eachSlot(function(p,u,s)
        local actual=read(s)
        if matches(actual,actions[s]) then
            count=count+1
            if not actual.kind then empty=empty+1 end
            if actual.kind=="spell" then spells=spells+1 end
        else
            errors[#errors+1]=p.."/"..u.." "..(sets[p][u] or shared[u])
        end
    end)
    data.lastAudit={matched=count,errors=errors,empty=empty,spells=spells,when=date("%Y-%m-%d %H:%M:%S")}
    if quiet then return count,errors end
    say(count.."/84 positions match. "..spells.." native spells, "..(count-empty-spells)..
        " macros, "..empty.." open for skills or items.")
    if #errors>0 then say("Differences: "..table.concat(errors,", ",1,math.min(#errors,6))) end
    return count,errors
end

function AC.restore(previous)
    local ok,msg=ready()
    if not ok then say(msg); return end
    local snap=previous and db().beforeCombatLayout or db().original
    if previous and not db().beforeCombatLayout then say("No previous layout backup."); return end
    if not snap then say("No saved bars."); return end
    local failed=0
    for s,action in pairs(snap.slots) do
        if not place(s,action) then failed=failed+1 end
    end
    if snap.stance then SetCVar("GamepadStanceBarOverride",snap.stance) end
    db().installed=false
    say("Automatic updates off. "..(failed==0 and "Saved bars restored." or (failed.." positions could not be restored.")))
end

function AC.install()
    local ok,why=apply(true)
    if not ok then say(why) end
end
SLASH_ADAMCONTROLLER1="/aclayout"
SlashCmdList.ADAMCONTROLLER=function(command)
    command=command:lower():match("^%s*(%S+)") or ""
    if command=="preview" then AC.preview()
    elseif command=="install" then AC.install()
    elseif command=="previous" then AC.restore(true)
    elseif command=="restore" then AC.restore(false)
    elseif command=="check" then AC.audit()
    elseif command=="refresh" then
        if not db().installed then say("Install this layout first."); return end
        local ok,result=apply(false)
        say(ok and ("Refreshed skills and supplies. "..result.." positions changed.") or result)
    else say("/aclayout preview | install | check | refresh | previous | restore. Hold both bumpers and tap Left/Right to switch sets.") end
end

local frame=CreateFrame("Frame")
local pending,scheduled,entered=false,false,false
local lastError
local refresh
local function schedule()
    if not scheduled and entered and AdamControllerDB and AdamControllerDB.installed then
        scheduled=true
        C_Timer.After(1,refresh)
    end
end
refresh=function()
    scheduled=false
    if not db().installed then return end
    if InCombatLockdown() then pending=true; return end
    if GetCursorInfo() then schedule(); return end
    pending=false
    local ok,why=apply(false)
    if not ok and why~=lastError then say(why); lastError=why
    elseif ok then lastError=nil end
end
frame:SetScript("OnEvent",function(_,event,arg)
    if event=="PLAYER_ENTERING_WORLD" then entered=true end
    if event=="GET_ITEM_INFO_RECEIVED" then
        if not waitingItems[arg] then return end
        waitingItems[arg]=nil
    end
    if event=="PLAYER_REGEN_ENABLED" and not pending then return end
    schedule()
end)
for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","BAG_UPDATE_DELAYED","PLAYER_LEVEL_UP",
    "PLAYER_EQUIPMENT_CHANGED","NEW_MOUNT_ADDED","PLAYER_REGEN_ENABLED","GET_ITEM_INFO_RECEIVED","ZONE_CHANGED_NEW_AREA"}) do
    frame:RegisterEvent(event)
end

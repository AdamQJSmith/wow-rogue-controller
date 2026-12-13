-- One fight in memory. Record transitions, never target identities, key
-- presses or raw game data. The observer has no access to the rotation state.
local review = {}
AdamController.Review = review
local window = AdamController.Rotation.responseWindow
local limit, pageSize = 120, 6
local live, last, opener
local function add(f,now,text)
    f.rows[f.count%limit+1]={at=now-f.start,text=text}
    f.count=f.count+1
end

function review.reset()
    live,last,opener=nil,nil,nil
end

local function endInterval(f,now)
    if f.name=="Throw" then f.throwTime=f.throwTime+now-f.since end
    if f.pause then
        f.wait[f.pause]=(f.wait[f.pause] or 0)+now-f.since
        f.pause=nil
    end
end

-- Only compare adjacent, unambiguous cues. A menu, target switch, prior
-- cast, stun or uncertain Kick display breaks that chain.
function review.sample(now,name,conditional,mode,points,estimated,pause)
    local f=live
    if not f then return end
    if conditional then name,pause=nil,nil end
    if mode and (name or conditional) then
        if not f.mode then f.mode=mode elseif f.mode~=mode then f.mode="mixed" end
    end
    if f.name==name and f.conditional==conditional and f.pause==pause then return end
    endInterval(f,now)
    f.previous=(name and f.name) or nil
    f.name,f.conditional,f.pause,f.since=name,conditional,pause,now
    if conditional then add(f,now,"Kick? (conditional)")
    elseif name then
        local cp=points and ("  "..(estimated and "~" or "")..points.."CP") or ""
        add(f,now,"Cue "..name..cp)
    elseif pause then add(f,now,pause) end
end

local function cast(f,now,name)
    f.casts=f.casts+1
    if name=="Throw" then f.throws=f.throws+1 end
    local note=""
    if f.conditional then
        f.unknown=f.unknown+1
        note=" (conditional cue)"
    elseif name==f.name then
        f.matches=f.matches+1
    elseif f.previous==name and now-f.since<=window then
        f.prior=f.prior+1
        note=string.format(" (switched %.1fs ago)",now-f.since)
        f.change=name.." to "..f.name
    elseif not f.name then
        f.blank=f.blank+1
        note=" (no cue)"
    else
        f.other=f.other+1
        note=" (different cue)"
    end
    add(f,now,"Cast "..name..note)
    review.sample(now,nil,false)
end

function review.cast(now,name,cue,conditional,mode,points,estimated)
    if live then
        cast(live,now,name)
    else
        -- The successful opener can precede the combat event by a frame.
        opener={time=now,name=name,cue=cue,conditional=conditional,mode=mode,
            points=points,estimated=estimated}
    end
end

function review.start(now)
    if live then return end
    local o=opener
    opener=nil
    if o and now-o.time>1 then o=nil end
    live={start=o and o.time or now,rows={},count=0,casts=0,wait={},throws=0,throwTime=0,
        matches=0,prior=0,unknown=0,other=0,blank=0,conditional=false}
    if o then
        review.sample(o.time,o.cue,o.conditional,o.mode,o.points,o.estimated)
        cast(live,o.time,o.name)
    end
end

function review.target(now)
    opener=nil
    if live then
        review.sample(now,nil,false)
        add(live,now,"Target changed")
    end
end

function review.finish(now)
    local f=live
    live,opener=nil,nil
    if not f then return end
    endInterval(f,now)
    if f.casts==0 and not f.mode then return end
    f.duration=now-f.start
    last=f
end

local function line(s) print("|cff87dfffRogue guide:|r "..s) end
local function timeline(f,page,pages)
    if not page or page%1~=0 or page<1 or page>pages then
        return line("Use /acdps review 1 through "..pages..".")
    end
    line("Fight timeline "..page.."/"..pages..(f.count>limit and " (latest "..limit..")" or ""))
    local first=math.max(f.count-limit,0)+(page-1)*pageSize
    for index=first,math.min(first+pageSize,f.count)-1 do
        local row=f.rows[index%limit+1]
        print(string.format("|cffb0b5c0%4.1fs|r  %s",row.at,row.text))
    end
end

function review.show(arg)
    if live then return line("Review available after combat.") end
    local f=last
    if not f then return line("No completed fight yet.") end
    local pages=math.ceil(math.min(limit,f.count)/pageSize)
    if arg then return timeline(f,tonumber(arg),pages) end
    line(string.format("%s  %.1fs  /  %d tracked cast%s",(f.mode or "Combat"):upper(),
        f.duration,f.casts,f.casts==1 and "" or "s"))
    print(string.format("Matched cue %d  /  Previous %d  /  Other %d",f.matches,f.prior,f.other))
    if f.blank+f.unknown>0 then
        print(string.format("No cue %d  /  Conditional %d",f.blank,f.unknown))
    end
    if f.change then print("Last switch before cast  "..f.change) end
    if f.throwTime>0 or f.throws>0 then
        print(string.format("Throw shown %.1fs  /  %d cast%s",f.throwTime,f.throws,f.throws==1 and "" or "s"))
    end
    local pauses={}
    for _,label in ipairs({"Control lost","Out of range","Energy","Face target","Holding CC"}) do
        if f.wait[label] and f.wait[label]>=0.1 then
            pauses[#pauses+1]=string.format("%s %.1fs",label,f.wait[label])
        end
    end
    if #pauses>0 then print(table.concat(pauses,"  /  ")) end
    print("|cff87dfff/acdps review 1|r  Fight timeline ("..pages..(pages==1 and " page)" or " pages)"))
end

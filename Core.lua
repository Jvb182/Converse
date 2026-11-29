local _, C = ...
C = C or {}; Converse = C
C.VERSION = "0.1.2"
local function copy(v)
    if type(v) ~= "table" then return v end
    local n = {}; for k,x in pairs(v) do n[k]=copy(x) end; return n
end
C.Copy = copy
C.defaults = {
    enabled=true, setupComplete=false, setupStep=1, whispers=true, mentions=true, raid=true, servicesEnabled=false,
    quietCombat=true, sound=false, minimap=true, minimapAngle=210,
    channels={say=true,yell=true,party=true,raid=true,guild=true,officer=true,instance=true,channel=true},
    serviceChannels="trade", nameAliases="", availability="available", inboxLimit=100, messageLimit=30,
    scale=1, width=380, fontSize=14, opacity=0.96, duration=12, locked=false, x=290,y=30,
    accent="teal", showOriginal=true, pauseHover=true, services={
        {id="arcanite",name="Transmute: Arcanite",enabled=true,aliases="arcanite",verbs="transmute,transmutation,transumution,xmute,alch,alchemist",icon="Interface\\Icons\\Spell_Nature_Acid_01",draft="Hey! Saw your Arcanite request. Still need a transmute?"}
    }
}
function C.Preferences(saved)
    local out=type(saved)=="table" and saved or {}
    for k,v in pairs(C.defaults) do if out[k]==nil then out[k]=copy(v) end end
    if type(out.channels)~="table" then out.channels=copy(C.defaults.channels) end
    if type(out.services)~="table" then out.services=copy(C.defaults.services) end
    for k,v in pairs(C.defaults.channels) do if out.channels[k]==nil then out.channels[k]=v end end
    local limits={scale={0.65,1.6},width={300,520},fontSize={11,20},opacity={0.5,1},duration={4,60},inboxLimit={20,200},messageLimit={10,100}}
    for k,range in pairs(limits) do out[k]=math.max(range[1],math.min(range[2],tonumber(out[k]) or C.defaults[k])) end
    return out
end
function C.Normalize(s)
    s=tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|H.-|h(.-)|h","%1"):gsub("|T.-|t","")
    return (s:lower():gsub("[%p%c]"," "):gsub("%s+"," "):gsub("^%s+",""):gsub("%s+$",""))
end
function C.Parts(s)
    local out={}; for part in tostring(s or ""):gmatch("[^,\n]+") do local n=C.Normalize(part); if n~="" then out[#out+1]=n end end; return out
end
local function has(s,p) return (" "..s.." "):find(" "..p.." ",1,true)~=nil end
local function any(s,words) for _,p in ipairs(words) do if has(s,p) then return true end end return false end
function C.Identity(sender) return tostring(sender or ""):lower():gsub("%s","") end
function C.IsSelf(sender,player)
    local a,b=C.Identity(sender),C.Identity(player)
    return a==b or (not a:find("-",1,true) and a==b:match("^[^-]+")) or (not b:find("-",1,true) and b==a:match("^[^-]+"))
end
function C.Mention(text,player,aliases)
    local n=C.Normalize(text); local name=tostring(player or ""):match("^[^-]+")
    if name and name~="" and has(n,C.Normalize(name)) then return true end
    return any(n,C.Parts(aliases))
end
-- Pure matcher: no frames, sounds, persisted writes, or live session state.
function C.Match(event,services,availability)
    local n=C.Normalize(type(event)=="table" and event.text or event)
    for _,s in ipairs(services or {}) do
        if s.enabled and any(n,C.Parts(s.aliases)) then
            local result={classification="possible",service=s,reason="Service mentioned without a clear request",alert=false}
            local buyer=any(n,{"wtb","lf","lfm","looking for","need","need an","can anyone","can someone","anyone able","any alch"})
            local seller=any(n,{"wts","selling","offering","my cd is up","my cooldown","cooldown available"})
            local question=any(n,{"price","price check","pc","how much","cost","going rate"})
            local action=any(n,C.Parts(s.verbs))
            if s.id=="arcanite" and any(n,{"bars","bar"}) and not action then
                result.classification="ignored"; result.reason="Buying finished bars is not hiring a transmute"
            elseif buyer and seller then result.reason="Both buyer and seller language; review the intent"
            elseif question then result.reason="Price question; review without an interruption"
            elseif seller then result.classification="ignored"; result.reason="Seller advertisement, not a buyer request"
            elseif buyer and action then
                result.classification="strong"; result.alert=availability=="available"
                result.reason=result.alert and "Clear buyer request for an offered service" or "Buyer request saved quietly: you are "..tostring(availability)
            end
            return result
        end
    end
    return {classification="ignored",reason="No offered service matched",alert=false}
end
function C.Classify(e,db,player)
    if not db.enabled then return {classification="ignored",reason="Converse is paused",alert=false} end
    if C.IsSelf(e.sender,player) then return {classification="ignored",reason="Your own message",alert=false} end
    if e.event=="CHAT_MSG_WHISPER_INFORM" then return {classification="outgoing",reason="Whisper sent",alert=false} end
    if e.event=="CHAT_MSG_WHISPER" then return {classification="conversation",reason="Direct whisper",alert=db.whispers,priority=2} end
    if e.event=="CHAT_MSG_RAID_WARNING" then return {classification="warning",reason="Raid warning",alert=db.raid,priority=3} end
    if not db.channels[e.group or "channel"] then return {classification="ignored",reason="This chat type is disabled",alert=false} end
    if db.mentions and C.Mention(e.text,player,db.nameAliases) then return {classification="mention",reason="Your character name was mentioned",alert=true,priority=2} end
    if not db.servicesEnabled then return {classification="ignored",reason="Service matching is turned off",alert=false} end
    local permitted=e.group~="channel" or db.serviceChannels=="" or any(C.Normalize(e.channel),C.Parts(db.serviceChannels))
    if not permitted then return {classification="ignored",reason="Channel not selected for services",alert=false} end
    local r=C.Match(e,db.services,db.availability); r.priority=1
    if r.alert and e.combat and db.quietCombat then r.alert=false; r.deferred=true; r.reason="Buyer request saved quietly during combat" end
    return r
end
function C.NewSession(db,player)
    return {db=db,player=player,threads={},order={},queue={},current=nil,combat=false,deferred={},seen={},seenOrder={},serial=0}
end
local function contains(queue,key) for _,q in ipairs(queue) do if q.key==key then return true end end return false end
local function removeQueued(session,key)
    for i=#session.queue,1,-1 do if session.queue[i].key==key then table.remove(session.queue,i) end end
end
function C.Enqueue(session,item)
    if session.current and session.current.key==item.key then
        session.current=item; return
    end
    removeQueued(session,item.key)
    if session.current and item.priority>session.current.priority then
        table.insert(session.queue,1,session.current); session.current=nil
    end
    session.queue[#session.queue+1]=item
    table.sort(session.queue,function(a,b) return a.priority>b.priority or a.priority==b.priority and a.serial<b.serial end)
    while #session.queue>session.db.inboxLimit do table.remove(session.queue) end
    if not session.current then session.current=table.remove(session.queue,1) end
end
function C.Advance(session)
    session.current=table.remove(session.queue,1); return session.current
end
function C.Dismiss(session,key)
    if session.threads[key] then session.threads[key].status="Dismissed"; session.threads[key].unread=0 end
    session.deferred[key]=nil
    removeQueued(session,key); if session.current and session.current.key==key then C.Advance(session) end
end
function C.Reconcile(session)
    local db=session.db
    local function eligible(item)
        if not db.enabled then return false end
        if item.kind=="strong" then
            if not db.servicesEnabled or db.availability~="available" or session.combat and db.quietCombat then return false end
            for _,service in ipairs(db.services) do if item.service and service.id==item.service.id then return service.enabled end end
            return false
        end
        if item.kind=="warning" then return db.raid end
        if item.kind=="mention" then return db.mentions end
        if item.kind=="conversation" then return db.whispers end
        return true
    end
    for i=#session.queue,1,-1 do if not eligible(session.queue[i]) then table.remove(session.queue,i) end end
    if session.current and not eligible(session.current) then C.Advance(session) end
    if not db.enabled or not db.servicesEnabled or db.availability~="available" then session.deferred={} end
end
function C.SetCombat(session,value,now)
    session.combat=value
    if value then
        if session.db.quietCombat then
            for i=#session.queue,1,-1 do if session.queue[i].kind=="strong" then session.deferred[session.queue[i].key]=true; table.remove(session.queue,i) end end
            if session.current and session.current.kind=="strong" then session.deferred[session.current.key]=true; C.Advance(session) end
        end
        return
    end
    local count=0; for _ in pairs(session.deferred) do count=count+1 end
    session.deferred={}
    if count>0 and session.db.enabled then session.serial=session.serial+1; C.Enqueue(session,{key="summary",kind="summary",priority=1,serial=session.serial,time=now,sender="Converse",text=count.." conversation"..(count==1 and "" or "s").." waiting from combat",reason="Open your inbox to catch up"}) end
end
function C.Process(session,e)
    if not session.db.enabled then return {classification="ignored",reason="Converse is paused"} end
    local r=C.Classify(e,session.db,session.player)
    if r.classification=="ignored" then return r end
    local now=e.time or 0
    local stamp=e.lineID and e.lineID~=0 and (e.event..":"..tostring(e.lineID)) or nil
    if stamp and session.seen[stamp] then return {classification="duplicate",alert=false,reason="Already received this chat line"} end
    if stamp then
        session.seen[stamp]=true; session.seenOrder[#session.seenOrder+1]=stamp
        if #session.seenOrder>500 then session.seen[table.remove(session.seenOrder,1)]=nil end
    end
    local key=C.Identity(e.sender); if key=="" then return r end
    local t=session.threads[key]
    if not t then
        t={key=key,sender=e.sender,messages={},requests={},status="New",unread=0}; session.threads[key]=t; session.order[#session.order+1]=key
    end
    t.updated=now; t.last=e.text; t.kind=r.classification
    if r.classification=="strong" or r.classification=="possible" then
        local id=r.service.id; local old=t.requests[id]
        t.requests[id]={text=old and old.text or e.text,latest=e.text,first=old and old.first or now,time=now,count=old and old.count+1 or 1,service=id,reason=r.reason,alerted=r.alert or old and old.alerted,classification=r.classification}
        t.service=r.service; if t.status~="Replied" and t.status~="Dismissed" then t.status=r.classification=="possible" and "Possible Leads" or "New" end
        r.repeated=old~=nil and old.alerted==true
        if not old or old.classification~=r.classification then t.unread=t.unread+1 end
    else
        if r.classification=="outgoing" then t.status="Replied"; t.unread=0; removeQueued(session,key); if session.current and session.current.key==key then C.Advance(session) end
        else t.unread=t.unread+1; if t.status=="Dismissed" or t.status=="Possible Leads" then t.status="New" end end
        t.messages[#t.messages+1]={text=e.text,time=now,outgoing=r.classification=="outgoing",kind=r.classification}
        while #t.messages>session.db.messageLimit do table.remove(t.messages,1) end
    end
    while #session.order>session.db.inboxLimit do
        local oldest=1; for i=2,#session.order do if session.threads[session.order[i]].updated<session.threads[session.order[oldest]].updated then oldest=i end end
        local drop=table.remove(session.order,oldest); session.threads[drop]=nil; session.deferred[drop]=nil; removeQueued(session,drop)
        if session.current and session.current.key==drop then C.Advance(session) end
    end
    if (r.alert or r.deferred) and not r.repeated and t.status~="Dismissed" then
        if r.classification=="strong" and session.combat and session.db.quietCombat then session.deferred[key]=true
        else
            session.serial=session.serial+1
            C.Enqueue(session,{key=key,sender=e.sender,text=e.text,kind=r.classification,priority=r.priority or 1,serial=session.serial,time=now,reason=r.reason,service=r.service})
        end
    end
    return r,t
end

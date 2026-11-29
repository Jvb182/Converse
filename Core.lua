local _, C = ...
C = C or {}; Converse = C
C.VERSION = "0.9.0"
local function copy(v)
    if type(v) ~= "table" then return v end
    local n = {}; for k,x in pairs(v) do n[k]=copy(x) end; return n
end
C.Copy = copy
C.defaults = {
    enabled=true, setupComplete=false, setupStep=1, whispers=true, mentions=true, raid=true, servicesEnabled=false, enterToSend=true,
    quietCombat=true, sound=false, minimap=true, minimapAngle=210,
    channels={say=true,yell=true,party=true,raid=true,guild=true,officer=true,instance=true,channel=true},
    serviceChannels="trade", nameAliases="", availability="available", repeatWindow=180, inboxLimit=100, messageLimit=30,
    scale=1, width=380, fontSize=14, opacity=0.96, duration=12, locked=false, x=290,y=30,
    inboxWidth=900,inboxHeight=660,inboxX=0,inboxY=0,
    chatAlpha=1,notificationAlpha=1,messageOpacity=1,composerOpacity=1,
    popupShape="Square",chatShape="Square",
    theme="Charcoal", popupStyle="Glass", panelStyle="Messenger", fontFace="Friz Quadrata", fontOutline="None", fontShadow=true,
    baseFontSize=13, smallFontSize=11, titleFontSize=20, focusFontSize=14, lineSpacing=3,
    panelOpacity=0.98, inboxScale=1, settingsScale=1, density="Comfortable", borderWidth=1,
    useCustomColors=false, customBackground={0.045,0.06,0.08}, customText={0.9,0.94,0.96},
    customBorder={0.14,0.20,0.24}, customAccent={0.25,0.85,0.75},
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
    local limits={scale={0.65,1.6},width={300,520},fontSize={11,22},opacity={0.5,1},duration={4,60},inboxLimit={20,200},messageLimit={10,100},baseFontSize={11,18},smallFontSize={10,16},titleFontSize={16,26},focusFontSize={11,20},lineSpacing={0,10},panelOpacity={0.55,1},inboxScale={0.7,1.5},settingsScale={0.7,1.5},borderWidth={0,3}}
    limits.repeatWindow={30,3600}
    limits.inboxWidth={760,1400}; limits.inboxHeight={560,1000}; limits.inboxX={-10000,10000}; limits.inboxY={-10000,10000}
    limits.opacity={0,1}; limits.panelOpacity={0,1}; limits.chatAlpha={0.2,1}; limits.notificationAlpha={0.2,1}; limits.messageOpacity={0,1}; limits.composerOpacity={0,1}
    for k,range in pairs(limits) do local number=tonumber(out[k]); if not number or number~=number then number=C.defaults[k] end; out[k]=math.max(range[1],math.min(range[2],number)) end
    local choices={theme=C.ThemeNames or {"Charcoal","Midnight","Light","Parchment","High contrast"},popupStyle={"Glass","Minimal","Spotlight"},panelStyle={"Messenger","Clean rows"},fontFace={"Friz Quadrata","Arial Narrow","Morpheus","Skurri"},fontOutline={"None","Outline","Thick outline"},density={"Comfortable","Compact"},accent={"teal","blue","gold","purple"}}
    for k,values in pairs(choices) do local valid=false; for _,value in ipairs(values) do if out[k]==value then valid=true end end; if not valid then out[k]=C.defaults[k] end end
    for _,key in ipairs({"popupShape","chatShape"}) do
        local valid=false; for _,shape in ipairs(key=="popupShape" and {"Square","Soft corners","Rounded","Capsule"} or {"Square","Soft corners","Rounded","Pill bubbles"}) do if out[key]==shape then valid=true end end
        if not valid then out[key]=C.defaults[key] end
    end
    for _,k in ipairs({"customBackground","customText","customBorder","customAccent"}) do
        if type(out[k])~="table" then out[k]=copy(C.defaults[k]) end
        for i=1,3 do local value=tonumber(out[k][i]); if not value or value~=value then value=C.defaults[k][i] end; out[k][i]=math.max(0,math.min(1,value)) end
    end
    for _,k in ipairs({"fontShadow","useCustomColors"}) do if type(out[k])~="boolean" then out[k]=C.defaults[k] end end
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
    return C.MatchProfession(event,services,availability)
end
function C.Classify(e,db,player)
    if not db.enabled then return {classification="ignored",reason="Converse is paused",alert=false} end
    local bnet=e.transport=="bnet" or e.event=="CHAT_MSG_BN_WHISPER" or e.event=="CHAT_MSG_BN_WHISPER_INFORM"
    if not bnet and C.IsSelf(e.sender,player) then return {classification="ignored",reason="Your own message",alert=false} end
    if e.event=="CHAT_MSG_BN_WHISPER_INFORM" then return {classification="outgoing",reason="Battle.net whisper sent",alert=false} end
    if e.event=="CHAT_MSG_BN_WHISPER" then return {classification="conversation",reason="Direct Battle.net whisper",alert=db.whispers,priority=2} end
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
    session.deferred[key]=nil
    removeQueued(session,key); if session.current and session.current.key==key then C.Advance(session) end
    if session.historyStore and session.threads[key] and C.SaveHistoryThread then C.SaveHistoryThread(session,session.threads[key]) end
end
function C.MarkChatRead(session,key)
    local t=session.threads[key]; if not t then return false end
    local changed=(t.unread or 0)>0
    t.unread=0; t.readCount=#t.messages
    C.Dismiss(session,key)
    return changed
end
function C.ArchiveChat(session,key,archived)
    local thread=session.threads[key]
    if not thread or session.historyReadOnly then return false end
    thread.archived=archived==true
    if thread.archived then
        thread.unread=0; session.deferred[key]=nil; removeQueued(session,key)
        if session.current and session.current.key==key then C.Advance(session) end
    end
    if session.historyStore and C.SaveHistoryThread then C.SaveHistoryThread(session,thread) end
    return true
end
function C.DeleteChat(session,key)
    local thread=session.threads[key]
    if not thread or session.historyReadOnly then return false end
    if thread.pendingReply then
        session.clearedReplyTargets=session.clearedReplyTargets or {}
        session.clearedReplyTargets[key]=(C.Now and C.Now() or 0)+(C.REPLY_TIMEOUT or 10)
    end
    session.threads[key]=nil; session.deferred[key]=nil; removeQueued(session,key)
    if session.current and session.current.key==key then C.Advance(session) end
    for i=#session.order,1,-1 do if session.order[i]==key then table.remove(session.order,i) end end
    local store=session.historyStore
    if store then
        if store.threads then store.threads[key]=nil end
        for i=#(store.order or {}),1,-1 do if store.order[i]==key then table.remove(store.order,i) end end
    end
    thread.draft=""; thread.pendingReply=nil; thread.messages={}; thread.requests={}
    return true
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
    local bnet=e.transport=="bnet" or e.event=="CHAT_MSG_BN_WHISPER" or e.event=="CHAT_MSG_BN_WHISPER_INFORM"
    local key=e.senderKey or (bnet and (e.bnetAccountID and "bn:"..tostring(e.bnetAccountID) or "bn:name:"..C.Identity(e.sender)) or C.Identity(e.sender))
    if key=="" then return r end
    local cleared=session.clearedReplyTargets and session.clearedReplyTargets[key]
    if cleared and r.classification=="outgoing" and (not session.threads[key] or not session.threads[key].pendingReply) then
        if (C.Now and C.Now() or now)<=cleared then return {classification="ignored",alert=false,reason="Confirmation for a reply cleared from history"} end
        session.clearedReplyTargets[key]=nil
    end
    local stamp=e.lineID and e.lineID~=0 and (e.event..":"..key..":"..tostring(e.lineID)) or nil
    if stamp and session.seen[stamp] then return {classification="duplicate",alert=false,reason="Already received this chat line"} end
    if stamp then
        session.seen[stamp]=true; session.seenOrder[#session.seenOrder+1]=stamp
        if #session.seenOrder>500 then session.seen[table.remove(session.seenOrder,1)]=nil end
    end
    local t=session.threads[key]
    if not t then
        t={key=key,sender=e.sender,messages={},requests={},status="New",unread=0}; session.threads[key]=t; session.order[#session.order+1]=key
    end
    t.transport=bnet and "bnet" or e.transport or "character"
    t.bnetAccountID=e.bnetAccountID or t.bnetAccountID
    t.battleTag=e.battleTag or t.battleTag
    if e.routeConfirmed~=nil then t.routeNeedsConfirmation=not e.routeConfirmed end
    if e.sender and e.sender~="" then t.sender=e.sender end
    t.updated=now; t.last=e.text; t.kind=r.classification
    if r.classification=="strong" or r.classification=="possible" then
        local id=r.service.id; local old=t.requests[id]
        -- Archive retention is independent of the short repeat-ad quiet window.
        -- Old archives used only alerted/time; freeze that timestamp on migration.
        local anchor=old and (old.lastAlertAt or old.cycleStartedAt or old.time)
        local elapsed=anchor and now-anchor
        local sameCycle=old~=nil and old.classification=="strong" and r.classification=="strong" and elapsed~=nil and elapsed>=0 and elapsed<(session.db.repeatWindow or 180)
        r.repeated=sameCycle and old.alerted==true or false
        local notifying=(r.alert or r.deferred) and not r.repeated
        t.requests[id]={text=old and old.text or e.text,latest=e.text,first=old and old.first or now,time=now,count=old and old.count+1 or 1,service=id,reason=r.reason,
            alerted=notifying or sameCycle and old.alerted==true or false,
            cycleStartedAt=sameCycle and (old.cycleStartedAt or anchor) or now,
            lastAlertAt=notifying and now or sameCycle and old.alerted and (old.lastAlertAt or anchor) or nil,
            classification=r.classification,sourceGroup=e.group,sourceChannel=e.channel}
        t.service=r.service
        if r.classification=="strong" and not sameCycle then t.status="New"
        elseif t.status~="Replied" and t.status~="Dismissed" then t.status=r.classification=="possible" and "Possible Leads" or "New" end
        if not old or old.classification~=r.classification or r.classification=="strong" and not sameCycle then t.unread=t.unread+1 end
    else
        if r.classification=="outgoing" then t.status="Replied"; removeQueued(session,key); if session.current and session.current.key==key then C.Advance(session) end
        else t.unread=t.unread+1; t.status="New" end
        t.messages[#t.messages+1]={text=e.text,time=now,outgoing=r.classification=="outgoing",kind=r.classification,sourceGroup=e.event=="CHAT_MSG_RAID_WARNING" and "raid warning" or e.group,sourceChannel=e.channel}
        if r.classification=="outgoing" and C.AcknowledgeReply then C.AcknowledgeReply(t,e.text) end
        if not session.historyStore then while #t.messages>session.db.messageLimit do table.remove(t.messages,1) end end
    end
    while not session.historyStore and #session.order>session.db.inboxLimit do
        local oldest
        for i,candidate in ipairs(session.order) do
            local thread=session.threads[candidate]
            local protected=thread.pendingReply or type(thread.draft)=="string" and thread.draft:find("%S")
            if not protected and (not oldest or thread.updated<session.threads[session.order[oldest]].updated) then oldest=i end
        end
        -- A lower retention setting must not erase drafts already being edited.
        -- Temporary protected overflow is bounded by the previous inbox limit.
        if not oldest then break end
        local drop=table.remove(session.order,oldest); session.threads[drop]=nil; session.deferred[drop]=nil; removeQueued(session,drop)
        if session.current and session.current.key==drop then C.Advance(session) end
        if drop==key then return {classification="ignored",reason="Inbox full; unsent replies were kept",alert=false} end
    end
    if r.classification~="outgoing" and not r.repeated then t.archived=nil end
    if (r.alert or r.deferred) and not r.repeated and t.status~="Dismissed" then
        if r.classification=="strong" and session.combat and session.db.quietCombat then session.deferred[key]=true
        else
            session.serial=session.serial+1
            C.Enqueue(session,{key=key,sender=e.sender,text=e.text,kind=r.classification,priority=r.priority or 1,serial=session.serial,time=now,reason=r.reason,service=r.service,transport=t.transport,bnetAccountID=t.bnetAccountID,sourceGroup=e.event=="CHAT_MSG_RAID_WARNING" and "raid warning" or e.group,sourceChannel=e.channel})
        end
    end
    if session.historyStore and C.SaveHistoryThread then C.SaveHistoryThread(session,t) end
    return r,t
end

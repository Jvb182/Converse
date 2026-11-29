local _, C = ...
local VERSION=1
local recoveryText="A previous send was unconfirmed; check the conversation before sending this draft again."
local validStatus={New=true,Replied=true,Draft=true,Dismissed=true,["Possible Leads"]=true}
local validKind={conversation=true,mention=true,warning=true,strong=true,possible=true,outgoing=true}
local function number(value,fallback)
    local n=tonumber(value)
    if not n or n~=n or n==math.huge or n==-math.huge then return fallback end
    return n
end
local function nonnegative(value,fallback) return math.max(0,number(value,fallback or 0)) end
local function stringValue(value,fallback) return type(value)=="string" and value or fallback end
local function validKey(key) return type(key)=="string" and key~="" and not key:find("[%c]") end
local function numericOrder(array)
    local keys={}
    if type(array)=="table" then for k in pairs(array) do if type(k)=="number" and k>0 and k==math.floor(k) then keys[#keys+1]=k end end end
    table.sort(keys); return keys
end
function C.Now()
    for _,clock in ipairs({GetServerTime or false,time or false,os and os.time or false}) do
        if type(clock)=="function" then local ok,result=pcall(clock); if ok then local n=number(result); if n and n>0 then return n end end end
    end
    return 0
end
local function accountID(value)
    local n=number(value); if n and n>0 and n==math.floor(n) then return n end
end
local function messageRecord(source)
    if type(source)~="table" or type(source.text)~="string" then return nil end
    return {text=source.text,time=nonnegative(source.time),outgoing=source.outgoing==true,kind=validKind[source.kind] and source.kind or "conversation",sourceGroup=stringValue(source.sourceGroup),sourceChannel=stringValue(source.sourceChannel)}
end
local function requestRecord(source,key)
    if type(source)~="table" or type(source.text)~="string" or not validKey(key) then return nil end
    return {text=source.text,latest=stringValue(source.latest,source.text),first=nonnegative(source.first),time=nonnegative(source.time),count=math.max(1,math.floor(nonnegative(source.count,1))),service=stringValue(source.service,key),reason=stringValue(source.reason,""),alerted=source.alerted==true,
        cycleStartedAt=number(source.cycleStartedAt),lastAlertAt=number(source.lastAlertAt),classification=validKind[source.classification] and source.classification or "possible",sourceGroup=stringValue(source.sourceGroup),sourceChannel=stringValue(source.sourceChannel)}
end
local function threadRecord(source,key)
    if type(source)~="table" or not validKey(key) or type(source.sender)~="string" or source.sender=="" then return nil end
    local transport=source.transport=="bnet" and "bnet" or "character"
    local id=accountID(source.bnetAccountID)
    local tag=stringValue(source.battleTag)
    if tag and (tag=="" or tag:find("[%s%c]")) then tag=nil end
    if transport=="bnet" then
        local legacy=id and key=="bn:"..tostring(id) or not id and key=="bn:name:"..C.Identity(source.sender)
        local durable=tag and key=="btag:"..tag:lower()
        local token,liveID=key:match("^bn:live:(.+):(%d+)$")
        local live=token and not token:find("[%s%c]") and id and tonumber(liveID)==id
        local nameToken,liveName=key:match("^bn:live:(.+):name:(.*)$")
        local liveWithoutID=not id and nameToken and not nameToken:find("[%s%c]") and liveName==C.Identity(source.sender)
        if not legacy and not durable and not live and not liveWithoutID then return nil end
    elseif key~=C.Identity(source.sender) or key:sub(1,3)=="bn:" or key:sub(1,5)=="btag:" then return nil end
    local saved={key=key,sender=source.sender,transport=transport,bnetAccountID=transport=="bnet" and id or nil,
        battleTag=transport=="bnet" and tag or nil,
        status=validStatus[source.status] and source.status or "New",unread=math.floor(nonnegative(source.unread)),
        archived=source.archived==true or nil,
        viewStart=number(source.viewStart),viewScroll=number(source.viewScroll),viewFollowing=source.viewFollowing==true or nil,viewCount=number(source.viewCount),readCount=number(source.readCount),
        updated=nonnegative(source.updated),last=stringValue(source.last,""),kind=validKind[source.kind] and source.kind or "conversation",
        draft=stringValue(source.draft,""),messages={},requests={}}
    saved.serviceID=type(source.service)=="table" and stringValue(source.service.id) or stringValue(source.serviceID)
    for _,index in ipairs(numericOrder(source.messages)) do local item=messageRecord(source.messages[index]); if item then saved.messages[#saved.messages+1]=item end end
    if type(source.requests)=="table" then for requestID,request in pairs(source.requests) do local item=requestRecord(request,requestID); if item then saved.requests[requestID]=item end end end
    -- Only this recovery boolean is persisted, never the pending object, clock,
    -- error text, recipient snapshot, UI object, or an automatic resend action.
    if type(source.pendingReply)=="table" then
        saved.unconfirmed=true
        if saved.draft=="" then saved.draft=stringValue(source.pendingReply.draft,stringValue(source.pendingReply.text,"")) end
    elseif source.unconfirmed==true or source.historyUnconfirmed and source.replyError==recoveryText then saved.unconfirmed=true end
    return saved
end
local function restoredThread(saved,session)
    local t=C.Copy(saved)
    -- Native numeric account/presence IDs may be reassigned after reconnect.
    -- A fresh event verified against its durable identity must rebind this
    -- route; saved IDs and friendly display names are never send authority.
    if t.transport=="bnet" then t.routeNeedsConfirmation=true end
    if saved.serviceID then for _,service in ipairs(session.db.services or {}) do if service.id==saved.serviceID then t.service=service; break end end end
    t.unconfirmed=nil
    if saved.unconfirmed then t.historyUnconfirmed=true; t.replyError=recoveryText end
    return t
end
local function readRecords(session,store)
    local records,order,seen={}, {}, {}
    local source=type(store.threads)=="table" and store.threads or {}
    local function add(key)
        if seen[key] or not validKey(key) then return end
        local saved=threadRecord(source[key],key)
        if saved then seen[key]=true; records[key]=saved; order[#order+1]=key end
    end
    for _,index in ipairs(numericOrder(store.order)) do add(store.order[index]) end
    local extra={}; for key in pairs(source) do if validKey(key) and not seen[key] then extra[#extra+1]=key end end
    table.sort(extra); for _,key in ipairs(extra) do add(key) end
    session.threads={}; session.order={}
    for _,key in ipairs(order) do session.threads[key]=restoredThread(records[key],session); session.order[#session.order+1]=key end
    return records,order
end
function C.RestoreHistory(session,store)
    store=type(store)=="table" and store or {}
    local unsupported=store.version~=nil and tonumber(store.version)~=VERSION
    local records,order=readRecords(session,store)
    local canonical
    if unsupported then
        -- Preserve an archive written by a newer release without guessing at
        -- its unknown fields. Known records remain readable; writes stay off
        -- until explicit Clear History replaces that archive.
        canonical=store; session.historyReadOnly=true
        session.historyWarning="This saved history uses an unsupported format. It is kept unchanged; clear history explicitly to start a new archive."
    else canonical={version=VERSION,threads=records,order=order}; session.historyReadOnly=nil; session.historyWarning=nil end
    session.historyStore=canonical
    session.queue={}; session.current=nil; session.deferred={}; session.seen={}; session.seenOrder={}
    return canonical
end
function C.SaveHistoryThread(session,thread)
    if not session.historyStore then return false,"History storage is not ready." end
    if session.historyReadOnly then return false,session.historyWarning end
    if type(thread)~="table" or not validKey(thread.key) or session.threads[thread.key]~=thread then return false,"That conversation is no longer in this archive." end
    local record=threadRecord(thread,thread.key)
    if not record then return false,"That conversation could not be saved." end
    local store=session.historyStore
    store.threads=type(store.threads)=="table" and store.threads or {}; store.order=type(store.order)=="table" and store.order or {}
    if not store.threads[thread.key] then store.order[#store.order+1]=thread.key end
    store.threads[thread.key]=record
    return true
end
function C.SaveHistory(session)
    if not session.historyStore then return false,"History storage is not ready." end
    if session.historyReadOnly then return false,session.historyWarning end
    local canonical={version=VERSION,threads={},order={}}; local added={}
    local function add(key)
        if not validKey(key) or added[key] then return end
        local saved=threadRecord(session.threads[key],key)
        if saved then canonical.threads[key]=saved; canonical.order[#canonical.order+1]=key; added[key]=true end
    end
    for _,key in ipairs(session.order) do add(key) end
    local extra={}; for key in pairs(session.threads) do if validKey(key) and not added[key] then extra[#extra+1]=key end end
    table.sort(extra); for _,key in ipairs(extra) do add(key) end
    local store=session.historyStore; for key in pairs(store) do store[key]=nil end
    store.version=canonical.version; store.threads=canonical.threads; store.order=canonical.order
    return true
end
-- Draft edits must not recopy a growing message archive on every keystroke.
function C.SaveHistoryDraft(session,thread)
    if session.historyReadOnly then return false,session.historyWarning end
    local store=session.historyStore
    if not store or type(thread)~="table" or session.threads[thread.key]~=thread then return false end
    local saved=store.threads and store.threads[thread.key]
    if not saved then return C.SaveHistoryThread(session,thread) end
    saved.draft=type(thread.draft)=="string" and thread.draft or ""
    saved.unconfirmed=thread.pendingReply and true or thread.historyUnconfirmed and thread.replyError==recoveryText or nil
    if thread.pendingReply and saved.draft=="" then saved.draft=thread.pendingReply.draft or thread.pendingReply.text or "" end
    return true
end
function C.SaveHistoryView(session,t)
    if session.historyReadOnly or session.threads[t.key]~=t then return false end
    local saved=session.historyStore and session.historyStore.threads[t.key]
    if not saved then return C.SaveHistoryThread(session,t) end
    for _,key in ipairs({"viewStart","viewScroll","viewFollowing","viewCount","readCount","unread"}) do saved[key]=t[key] end
    return true
end
function C.ClearHistory(session)
    local now=C.Now(); local tombstones={}
    for key,expires in pairs(session.clearedReplyTargets or {}) do if type(expires)=="number" and expires>now then tombstones[key]=expires end end
    for key,thread in pairs(session.threads) do if thread.pendingReply then tombstones[key]=now+(C.REPLY_TIMEOUT or 10) end end
    session.clearedReplyTargets=tombstones
    local store=session.historyStore or {}; for key in pairs(store) do store[key]=nil end
    store.version=VERSION; store.threads={}; store.order={}
    session.historyStore=store; session.historyReadOnly=nil; session.historyWarning=nil
    session.threads={}; session.order={}; session.queue={}; session.current=nil; session.deferred={}; session.seen={}; session.seenOrder={}
    return store
end

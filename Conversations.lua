local _,C=...
local groups={say="Say",yell="Yell",party="Party",raid="Raid",guild="Guild",officer="Officers",instance="Instance",["raid warning"]="Raid warning"}
function C.MessageContext(message)
    if message.outgoing or message.kind=="outgoing" then return "Whisper" end
    local group=message.sourceGroup
    if group=="channel" then return message.sourceChannel and message.sourceChannel~="" and message.sourceChannel or "Public channel" end
    if groups[group] then return groups[group] end
    if message.kind=="mention" then return "Public mention (source unavailable)" end
    if message.kind=="warning" then return "Raid warning" end
    return "Whisper"
end
function C.ChatMatches(thread,query,scope,includeArchived,filter)
    if thread.archived and not includeArchived and filter~="Archived" then return false end
    if filter=="Archived" and not thread.archived then return false end
    if filter=="Unread" and (thread.unread or 0)==0 then return false end
    if filter=="Draft" and not (type(thread.draft)=="string" and thread.draft:find("%S")) then return false end
    if filter and filter~="All" and filter~="Unread" and filter~="Archived" and filter~="Draft" and thread.status~=filter then return false end
    query=(query or ""):lower()
    if query=="" then return true end
    if scope~="Messages" and (thread.sender or ""):lower():find(query,1,true) then return true end
    if scope~="People" then
        for _,m in ipairs(thread.messages or {}) do if m.text:lower():find(query,1,true) then return true end end
        for _,r in pairs(thread.requests or {}) do if (r.text or ""):lower():find(query,1,true) or (r.latest or ""):lower():find(query,1,true) then return true end end
    end
    return false
end
function C.FindMessages(thread,query)
    local found={}; query=(query or ""):lower()
    if query~="" then for i,m in ipairs(thread.messages or {}) do if m.text:lower():find(query,1,true) then found[#found+1]=i end end end
    return found
end
function C.FindRequest(thread,query)
    query=(query or ""):lower(); if query=="" then return nil end
    local found={}
    for id,r in pairs(thread.requests or {}) do if (r.text or ""):lower():find(query,1,true) or (r.latest or ""):lower():find(query,1,true) then found[#found+1]=id end end
    table.sort(found); return found[1]
end
function C.BattleNetContacts()
    local result={}
    if type(BNGetNumFriends)~="function" or not C_BattleNet or type(C_BattleNet.GetFriendAccountInfo)~="function" then return result end
    local ok,n=pcall(BNGetNumFriends); n=ok and tonumber(n)
    if not n or n~=n or n<0 or n>10000 or n~=math.floor(n) then return result end
    local seen={}
    for i=1,n do
        local success,info=pcall(C_BattleNet.GetFriendAccountInfo,i)
        if success and type(info)=="table" and type(info.battleTag)=="string" and info.battleTag~="" and not info.battleTag:find("[%s%c]") then
            local id=tonumber(info.bnetAccountID); local key=info.battleTag:lower()
            if id and id>0 and id<math.huge and id==math.floor(id) and not seen[key] then
                seen[key]=true; result[#result+1]={sender=type(info.accountName)=="string" and info.accountName~="" and info.accountName or info.battleTag,battleTag=info.battleTag,bnetAccountID=id,transport="bnet"}
            end
        end
    end
    table.sort(result,function(a,b) return a.battleTag:lower()<b.battleTag:lower() end); return result
end
function C.CreateChat(session,recipient)
    if session.historyReadOnly then return nil,session.historyWarning end
    local sender,key,contact
    if type(recipient)=="table" then
        for _,candidate in ipairs(C.BattleNetContacts()) do
            if type(recipient.battleTag)=="string" and candidate.battleTag:lower()==recipient.battleTag:lower() then contact=candidate; break end
        end
        if not contact then return nil,"This Battle.net contact could not be verified. Refresh the friend list and try again." end
        sender=contact.sender; key="btag:"..contact.battleTag:lower()
    else
        sender=type(recipient)=="string" and recipient:gsub("^%s+",""):gsub("%s+$","") or ""
        if sender=="" or #sender>100 or sender:find("[/|%c#@:]") or sender:sub(1,1)=="-" or sender:sub(-1)=="-" then return nil,"Enter an exact character name or name-realm, or choose a Battle.net friend below." end
        sender=C.CanonicalSender and C.CanonicalSender(sender) or sender; key=C.Identity(sender)
    end
    local t=session.threads[key]
    if not contact and t and ((t.transport or "character")~="character" or t.sender:lower()~=sender:lower()) then return nil,"That spelling conflicts with a saved recipient. Open the saved chat or verify the exact character name." end
    if not t then
        t={key=key,sender=sender,transport=contact and "bnet" or "character",status="Draft",unread=0,updated=C.Now(),last="",messages={},requests={},draft=""}
        session.threads[key]=t; session.order[#session.order+1]=key
    end
    if contact then t.battleTag=contact.battleTag; t.bnetAccountID=contact.bnetAccountID; t.routeNeedsConfirmation=false end
    t.archived=nil
    if C.SaveHistoryThread then C.SaveHistoryThread(session,t) end
    return t
end

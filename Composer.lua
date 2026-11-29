local _, C = ...
-- Sending happens only when the owned UI explicitly calls SendReply from a
-- user's Send/Enter action. This module never opens or parses a chat composer.
C.REPLY_TIMEOUT=10
function C.NormalizeReplyText(text)
    if type(text)~="string" then return "" end
    return (text:gsub("[%c]"," "):gsub("%s+"," "):gsub("^%s+",""):gsub("%s+$",""))
end
local function currentTime() return GetTime and GetTime() or 0 end
local function validAccountID(value)
    local id=tonumber(value)
    if id and id==id and id>0 and id<math.huge and id==math.floor(id) then return id end
end
-- Resolve only through a current native friend-list identity. A historical
-- numeric ID or a matching friendly display name is never a lookup authority.
-- Third result says whether native resolution was available/attempted.
function C.ResolveBattleNetRoute(thread)
    if type(thread)~="table" or type(thread.battleTag)~="string" or thread.battleTag=="" then
        return false,"This archived contact cannot be verified. Open their current live conversation to reply; your draft is kept.",false
    end
    local countFriends=BNGetNumFriends
    local getFriend=C_BattleNet and C_BattleNet.GetFriendAccountInfo
    if type(countFriends)~="function" or type(getFriend)~="function" then
        return false,"Wait for a new message from this contact to confirm their current Battle.net route.",false
    end
    local ok,count=pcall(countFriends)
    count=ok and tonumber(count) or nil
    if not count or count~=count or count<0 or count>10000 or count~=math.floor(count) then
        thread.routeNeedsConfirmation=true
        return false,"The current Battle.net friend list is unavailable. Your draft is kept; try again shortly.",true
    end
    local wanted=thread.battleTag:lower()
    for index=1,count do
        local success,info=pcall(getFriend,index)
        if success and type(info)=="table" and type(info.battleTag)=="string" and info.battleTag~="" and info.battleTag:lower()==wanted then
            local id=validAccountID(info.bnetAccountID)
            if id then
                thread.bnetAccountID=id; thread.routeNeedsConfirmation=false
                return true,nil,true
            end
        end
    end
    thread.routeNeedsConfirmation=true
    return false,"This Battle.net contact could not be matched in your current friend list. Your draft is kept; wait for their next message or try again when they are available.",true
end
function C.FailReply(thread,reason)
    if type(thread)~="table" then return false,reason or "Choose a conversation first." end
    local pending=thread.pendingReply
    if pending and C.NormalizeReplyText(thread.draft)=="" then thread.draft=pending.draft or pending.text end
    thread.pendingReply=nil
    thread.replyError=reason or "The game could not send this whisper. Your draft is kept."
    return false,thread.replyError
end
function C.CheckReplyTimeout(thread,now)
    if type(thread)~="table" or not thread.pendingReply then return true,nil end
    now=tonumber(now) or currentTime()
    if now-(thread.pendingReply.at or now)<C.REPLY_TIMEOUT then return true,nil end
    return C.FailReply(thread,"No send confirmation arrived. Your draft is kept; check the conversation before trying again.")
end
function C.AcknowledgeReply(thread,text)
    if type(thread)~="table" or not thread.pendingReply then return false end
    local pending=thread.pendingReply
    if C.NormalizeReplyText(text)~=pending.text then return false end
    pending.acknowledged=true
    if C.NormalizeReplyText(thread.draft)==pending.text then thread.draft="" end
    thread.pendingReply=nil; thread.replyError=nil; thread.lastReplyAcknowledged=currentTime()
    return true
end
function C.SendReply(thread,text)
    if type(thread)~="table" then return false,"Choose a conversation first." end
    if thread.key=="preview" or thread.demo or thread.sample then return false,"Samples cannot send messages. Choose a live conversation first." end
    if C.db and C.db.enabled==false then
        if type(text)=="string" then thread.draft=text end
        thread.replyError="Converse is paused. Enable it before sending a reply."
        return false,thread.replyError
    end
    C.CheckReplyTimeout(thread,currentTime())
    if thread.pendingReply then
        thread.replyError="Waiting for confirmation of your previous message."
        return false,thread.replyError
    end
    if type(text)~="string" then return C.FailReply(thread,"Write a reply first.") end
    -- Retain the user's draft even if validation or dispatch fails. Later edits
    -- remain independent of the immutable pending text and recipient snapshot.
    thread.draft=text
    local message=C.NormalizeReplyText(text)
    if message=="" then return C.FailReply(thread,"Write a reply first.") end
    if #message>255 then return C.FailReply(thread,"This reply is "..#message.." bytes. Shorten it to 255 bytes or fewer.") end
    local transport=thread.transport=="bnet" and "bnet" or "character"
    local target,send
    if transport=="bnet" then
        local hasTag=type(thread.battleTag)=="string" and thread.battleTag~=""
        if hasTag then
            -- Repeat verified identity resolution on every explicit send when
            -- available; reconnecting can change native numeric IDs mid-login.
            local resolved,reason,available=C.ResolveBattleNetRoute(thread)
            if not resolved and (available or thread.routeNeedsConfirmation) then return C.FailReply(thread,reason) end
        end
        if thread.routeNeedsConfirmation then
            return C.FailReply(thread,hasTag and "Wait for a new message from this contact to confirm their current Battle.net route." or "This archived contact cannot be verified. Open their current live conversation to reply; your draft is kept.")
        end
        target=validAccountID(thread.bnetAccountID)
        if not target then
            return C.FailReply(thread,"This Battle.net conversation has no valid account ID. Wait for another message before replying.")
        end
        send=C_BattleNet and C_BattleNet.SendWhisper
        if type(send)~="function" then send=BNSendWhisper end
        if type(send)~="function" then return C.FailReply(thread,"Battle.net whisper sending is unavailable in this client. Your draft is kept.") end
    else
        target=thread.sender
        -- Preserve the client's sender verbatim, including internal spaces.
        -- Never parse it as a command or guess a Battle.net account from it.
        if type(target)~="string" or target=="" or target:find("[/|%c]") or target:find("^%s") or target:find("%s$") then
            return C.FailReply(thread,"This conversation has no valid character recipient. Your draft is kept.")
        end
        send=C_ChatInfo and C_ChatInfo.SendChatMessage
        if type(send)~="function" then send=SendChatMessage end
        if type(send)~="function" then return C.FailReply(thread,"Character whisper sending is unavailable in this client. Your draft is kept.") end
    end
    -- Store before dispatch: some clients deliver their outgoing event inside
    -- the API call. Actual outgoing events alone update Replied/history.
    local pending={text=message,draft=text,at=currentTime(),transport=transport,target=target}
    thread.pendingReply=pending; thread.replyError=nil
    local ok,result
    if transport=="bnet" then ok,result=pcall(send,target,message)
    else ok,result=pcall(send,message,"WHISPER",nil,target) end
    -- An outgoing echo is authoritative, even if the API reports a failure
    -- afterwards. Never turn a confirmed send into a suggested retry.
    if pending.acknowledged then return true,nil end
    -- Character SendChatMessage is documented as returning nothing. Do not
    -- invent enum meanings for incidental numeric results; await its echo.
    if not ok or result==false then
        -- Do not try a second API after failure: the first may have dispatched
        -- before reporting an error, and automatic fallback could duplicate it.
        return C.FailReply(thread,"The game could not send this whisper. Your draft is kept; try again when ready.")
    end
    return true,nil
end

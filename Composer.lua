local _, C = ...
-- Sending happens only when the owned UI explicitly calls SendReply from a
-- user's Send/Enter action. This module never opens or parses a chat composer.
C.REPLY_TIMEOUT=10
function C.NormalizeReplyText(text)
    if type(text)~="string" then return "" end
    return (text:gsub("[%c]"," "):gsub("%s+"," "):gsub("^%s+",""):gsub("%s+$",""))
end
local function currentTime() return GetTime and GetTime() or 0 end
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
        target=tonumber(thread.bnetAccountID)
        if not target or target~=target or target<=0 or target>=math.huge or target~=math.floor(target) then
            return C.FailReply(thread,"This Battle.net conversation has no valid account ID. Wait for another message before replying.")
        end
        send=C_BattleNet and C_BattleNet.SendWhisper
        if type(send)~="function" then send=BNSendWhisper end
        if type(send)~="function" then return C.FailReply(thread,"Battle.net whisper sending is unavailable in this client. Your draft is kept.") end
    else
        target=thread.sender
        if type(target)~="string" or target=="" or target:find("[%s/|%c]") then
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

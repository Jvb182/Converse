-- Actual backend with controlled send APIs. No real chat is sent in this test.
local C={}; assert(loadfile("Core.lua"))("Converse",C)
local n,now,calls=0,100,{}
local function check(value,message) assert(value,message); n=n+1 end
local function eq(a,b,message) check(a==b,message..": expected "..tostring(b)..", got "..tostring(a)) end
function GetTime() return now end
ChatFrameUtil={OpenChat=function() error("native composer must never open") end,SendTell=function() error("native tell composer must never open") end,SendBNetTell=function() error("native BNet composer must never open") end}
function ChatFrame_OpenChat() error("native composer must never open") end
function RunMacroText() error("slash text must never execute") end
C_ChatInfo={SendChatMessage=function(...) calls[#calls+1]={api="modernChar",...} end}
SendChatMessage=function(...) calls[#calls+1]={api="legacyChar",...} end
C_BattleNet={SendWhisper=function(...) calls[#calls+1]={api="modernBN",...}; return true end}
BNSendWhisper=function(...) calls[#calls+1]={api="legacyBN",...} end
assert(loadfile("Composer.lua"))("Converse",C)
eq(#calls,0,"module loading never sends")
eq(C.SendReply({key="preview",sender="Example-Realm"},"preview"),false,"sample preview cannot send")
eq(#calls,0,"sample guard never dispatches")
local function char(name) return {sender=name or "Buyer-OtherRealm",transport="character",messages={},status="New"} end
local function bn(id) return {sender="First Last",transport="bnet",bnetAccountID=id or 123,messages={},status="New"} end
local t=char(); local ok,reason=C.SendReply(t," Hello\r\nthere\tfriend ")
check(ok and reason==nil,"modern character dispatch accepted")
eq(calls[1].api,"modernChar","modern character API preferred")
eq(calls[1][1],"Hello there friend","one normalized message")
eq(calls[1][2],"WHISPER","whisper transport explicit")
eq(calls[1][3],nil,"no promised language")
eq(calls[1][4],"Buyer-OtherRealm","realm recipient preserved exactly")
eq(t.pendingReply.text,"Hello there friend","immutable pending normalized text")
eq(t.pendingReply.target,"Buyer-OtherRealm","pending exact recipient snapshot")
eq(t.pendingReply.at,100,"pending timestamp recorded")
eq(t.status,"New","dispatch does not mark Replied")
eq(#t.messages,0,"dispatch does not invent outgoing history")
eq(t.draft," Hello\r\nthere\tfriend ","draft retained while waiting")
local again=C.SendReply(t,"repeat"); eq(again,false,"pending blocks repeat send"); eq(#calls,1,"pending guard prevents duplicate API call")
check(not C.AcknowledgeReply(t,"different"),"unrelated outgoing echo does not acknowledge")
check(t.pendingReply,"unrelated echo leaves pending")
check(C.AcknowledgeReply(t,"Hello there friend"),"matching normalized echo acknowledges")
eq(t.pendingReply,nil,"ack clears pending"); eq(t.draft,"","ack clears unchanged draft"); eq(t.replyError,nil,"ack clears error")
local b=bn(); C.SendReply(b,"BN hello")
eq(calls[2].api,"modernBN","modern BNet API preferred")
eq(calls[2][1],123,"BNet stable numeric ID used")
eq(calls[2][2],"BN hello","BNet text argument")
b.draft="a newer draft"; check(C.AcknowledgeReply(b,"BN hello"),"BNet echo acknowledged")
eq(b.draft,"a newer draft","new text typed pending preserved")
local modernChar=C_ChatInfo.SendChatMessage; C_ChatInfo.SendChatMessage=nil
local legacy=char("Exact-Home"); C.SendReply(legacy,"/dance")
eq(calls[3].api,"legacyChar","legacy character API fallback")
eq(calls[3][1],"/dance","slash commands are literal whisper text")
eq(calls[3][4],"Exact-Home","legacy exact recipient preserved")
C_ChatInfo.SendChatMessage=modernChar
local modernBN=C_BattleNet.SendWhisper; C_BattleNet.SendWhisper=nil
local lb=bn(456); C.SendReply(lb,"legacy BN")
eq(calls[4].api,"legacyBN","legacy BNet API fallback")
eq(calls[4][1],456,"legacy stable BNet ID preserved")
C_BattleNet.SendWhisper=modernBN
local before=#calls
local missing=bn(); missing.bnetAccountID=nil; eq(C.SendReply(missing,"hello"),false,"BNet friendly names never guessed")
eq(#calls,before,"missing BNet ID never sends")
local invalid=char("Bad|Name"); eq(C.SendReply(invalid,"hello"),false,"invalid character recipient rejected")
eq(C.SendReply(char()," \n\t "),false,"blank reply rejected")
local long=char(); eq(C.SendReply(long,string.rep("x",256)),false,"overlong reply rejected")
eq(#long.draft,256,"overlong draft preserved")
local utf=char(); eq(C.SendReply(utf,string.rep("\195\169",128)),false,"255 limit measured in bytes")
eq(#calls,before,"validation failures never dispatch")
local maximum=char(); check(C.SendReply(maximum,string.rep("a",255)),"255-byte reply accepted")
C.AcknowledgeReply(maximum,string.rep("a",255))
local spaced=char("Tracer Nine"); check(C.SendReply(spaced,"no ty"),"client sender with internal space can reply")
eq(calls[#calls][4],"Tracer Nine","spaced recipient passed exactly to native whisper API")
eq(spaced.pendingReply.target,"Tracer Nine","spaced recipient retained for confirmation")
eq(spaced.draft,"no ty","spaced recipient draft kept until acknowledgement")
check(C.AcknowledgeReply(spaced,"no ty"),"spaced recipient outgoing echo confirms reply")
eq(spaced.draft,"","confirmed spaced recipient draft clears")
local immediate=char(); C_ChatInfo.SendChatMessage=function(msg,_,_,target)
    check(immediate.pendingReply and immediate.pendingReply.target==target,"pending exists before synchronous event")
    C.AcknowledgeReply(immediate,msg)
end
check(C.SendReply(immediate,"sync"),"synchronous outgoing echo handled")
eq(immediate.pendingReply,nil,"synchronous echo not overwritten after dispatch")
eq(immediate.draft,"","synchronous echo clears draft")
local failed=char(); C_ChatInfo.SendChatMessage=function() error("blocked") end
local failuresBefore=#calls
eq(C.SendReply(failed,"keep me"),false,"API exception reported")
eq(#calls,failuresBefore,"API failure never retries through another sender")
eq(failed.pendingReply,nil,"failure clears pending")
eq(failed.draft,"keep me","failure retains draft")
check(type(failed.replyError)=="string","failure plain reason recorded")
C_ChatInfo.SendChatMessage=function() return false end
eq(C.SendReply(char(),"false"),false,"explicit false rejected")
C_ChatInfo.SendChatMessage=function() return 3 end
local numeric=char(); check(C.SendReply(numeric,"numeric result"),"undocumented numeric result awaits authoritative echo")
check(numeric.pendingReply,"numeric return does not invent acknowledgement")
C_ChatInfo.SendChatMessage=function() return 0 end
check(C.SendReply(char(),"zero"),"zero success enum accepted")
local noapi=char(); local legacyFn=SendChatMessage
C_ChatInfo.SendChatMessage=nil; SendChatMessage=nil
eq(C.SendReply(noapi,"missing API"),false,"missing character APIs reported")
eq(noapi.draft,"missing API","missing API retains draft")
SendChatMessage=legacyFn; C_ChatInfo.SendChatMessage=modernChar
local noBN=bn(); local legacyBN=BNSendWhisper; C_BattleNet.SendWhisper=nil; BNSendWhisper=nil
eq(C.SendReply(noBN,"missing BN"),false,"missing BNet APIs reported")
BNSendWhisper=legacyBN; C_BattleNet.SendWhisper=modernBN
local timeout=char(); C.SendReply(timeout,"waiting"); now=109.9
check(C.CheckReplyTimeout(timeout,now),"pending stays before timeout")
check(timeout.pendingReply,"pending retains before timeout")
now=110; local completed,errorText=C.CheckReplyTimeout(timeout,now)
eq(completed,false,"unconfirmed send times out after ten seconds")
check(type(errorText)=="string","timeout returns plain reason")
eq(timeout.pendingReply,nil,"timeout releases pending guard")
eq(timeout.draft,"waiting","timeout retains draft")
check(C.SendReply(timeout,"manual retry"),"explicit retry accepted after timeout")
eq(timeout.pendingReply.text,"manual retry","retry uses new user text")
timeout.draft="newer draft after retry"; C.FailReply(timeout,"Friend is offline.")
eq(timeout.pendingReply,nil,"asynchronous failure clears pending")
eq(timeout.draft,"newer draft after retry","asynchronous failure preserves newer draft")
eq(timeout.replyError,"Friend is offline.","asynchronous failure reason exposed")
local echoedFalse=char()
C_ChatInfo.SendChatMessage=function(msg) C.AcknowledgeReply(echoedFalse,msg); return false end
check(C.SendReply(echoedFalse,"confirmed despite false"),"authoritative echo wins over later false return")
eq(echoedFalse.replyError,nil,"confirmed false-return send has no retry error")
eq(echoedFalse.pendingReply,nil,"confirmed false-return send stays acknowledged")
local echoedError=char()
C_ChatInfo.SendChatMessage=function(msg) C.AcknowledgeReply(echoedError,msg); error("after outgoing event") end
check(C.SendReply(echoedError,"confirmed despite exception"),"authoritative echo wins over later exception")
eq(echoedError.replyError,nil,"confirmed exception send has no retry error")
eq(echoedError.draft,"","confirmed exception send does not restore already-sent draft")
C_ChatInfo.SendChatMessage=modernChar
C.db={enabled=false}; local paused=char(); local pausedBefore=#calls
eq(C.SendReply(paused,"paused draft"),false,"paused capture cannot dispatch a message")
eq(#calls,pausedBefore,"paused guard makes no API call")
eq(paused.draft,"paused draft","paused guard retains draft")
C.db=nil
local archived=bn(123); archived.key="btag:friend#1234"; archived.battleTag="Friend#1234"; archived.routeNeedsConfirmation=true
local archivedBefore=#calls
local archivedOK,archivedReason=C.SendReply(archived,"private restored draft")
eq(archivedOK,false,"saved numeric Battle.net route cannot send before confirmation")
check(archivedReason:find("confirm their current Battle.net route",1,true),"unconfirmed route explains how to resume")
eq(#calls,archivedBefore,"unconfirmed archived route never dispatches")
eq(archived.draft,"private restored draft","unconfirmed route preserves draft")
-- Only the parent's fresh native identity verification clears this flag and
-- supplies a current ID. The backend never resolves from the saved ID/name.
archived.routeNeedsConfirmation=false; archived.bnetAccountID=987
check(C.SendReply(archived,archived.draft),"fresh confirmed route can send")
eq(calls[#calls][1],987,"confirmed send uses refreshed native account ID")
local otherAccount=bn(123); otherAccount.key="btag:other#9999"; otherAccount.battleTag="Other#9999"
check(C.SendReply(otherAccount,"different contact"),"recycled old ID can address separately verified live contact")
eq(archived.pendingReply.target,987,"different live contact cannot retarget archived pending reply")
-- A saved durable identity can be used immediately after reload, but only by
-- finding that exact BattleTag in the CURRENT native friend list.
local currentRoute=42
BNGetNumFriends=function() return 2,1 end
C_BattleNet.GetFriendAccountInfo=function(index)
    if index==1 then return {battleTag="Other#9999",accountName="Same Name",bnetAccountID=123} end
    return {battleTag="FRIEND#1234",accountName="Renamed Display",bnetAccountID=currentRoute}
end
C_BattleNet.GetAccountInfoByID=function() error("saved numeric IDs must never be resolved directly") end
local savedFriend=bn(123); savedFriend.battleTag="Friend#1234"; savedFriend.routeNeedsConfirmation=true
local resolveBefore=#calls
check(C.ResolveBattleNetRoute(savedFriend),"saved BattleTag resolves through current native friend list")
eq(#calls,resolveBefore,"resolving route alone never sends chat")
eq(savedFriend.bnetAccountID,42,"current friend ID replaces historical saved ID")
eq(savedFriend.routeNeedsConfirmation,false,"exact current friend identity confirms route")
check(C.SendReply(savedFriend,"restored reply"),"restored durable contact can send without waiting for incoming chat")
eq(calls[#calls][1],42,"send uses resolved current ID rather than old saved ID")
C.AcknowledgeReply(savedFriend,"restored reply")
currentRoute=77
check(C.SendReply(savedFriend,"after reconnect"),"durable identity re-resolves on every explicit send")
eq(calls[#calls][1],77,"reconnected friend uses newest native ID")
local unmatched=bn(123); unmatched.battleTag="Missing#5555"; unmatched.routeNeedsConfirmation=false
local unmatchedBefore=#calls
eq(C.SendReply(unmatched,"must not reach recycled ID"),false,"missing BattleTag match blocks even previously confirmed route")
eq(#calls,unmatchedBefore,"missing tag never falls back to saved ID or same display name")
eq(unmatched.draft,"must not reach recycled ID","failed identity resolution retains draft")
eq(unmatched.routeNeedsConfirmation,true,"missing identity revokes old route confirmation")
local getFriend=C_BattleNet.GetFriendAccountInfo
C_BattleNet.GetFriendAccountInfo=nil
local unavailable=bn(123); unavailable.battleTag="Friend#1234"; unavailable.routeNeedsConfirmation=true
eq(C.SendReply(unavailable,"blocked without native list"),false,"unavailable resolver cannot authorize restored route")
unavailable.routeNeedsConfirmation=false
check(C.SendReply(unavailable,"fresh event route"),"unavailable resolver permits explicitly fresh live route")
eq(calls[#calls][1],123,"fresh live route uses current event ID when resolver unavailable")
C_BattleNet.GetFriendAccountInfo=getFriend
local countFriends=BNGetNumFriends; BNGetNumFriends=function() error("friend list unavailable") end
local listError=bn(999); listError.battleTag="Friend#1234"; listError.routeNeedsConfirmation=false
local listBefore=#calls
eq(C.SendReply(listError,"cannot verify now"),false,"native friend list error does not trust stale numeric route")
eq(#calls,listBefore,"native friend list error never dispatches")
BNGetNumFriends=countFriends
local numericArchive=bn(123); numericArchive.routeNeedsConfirmation=true
local numericOK,numericReason=C.SendReply(numericArchive,"numeric-only archived reply")
eq(numericOK,false,"numeric-only archive remains isolated")
check(numericReason:find("current live conversation",1,true),"numeric archive points to current live conversation")
print("PASS: "..n.." direct composer checks (modern/legacy APIs, pending/echo/timeout semantics)")

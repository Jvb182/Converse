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
local invalid=char("First Last"); eq(C.SendReply(invalid,"hello"),false,"invalid character recipient rejected")
eq(C.SendReply(char()," \n\t "),false,"blank reply rejected")
local long=char(); eq(C.SendReply(long,string.rep("x",256)),false,"overlong reply rejected")
eq(#long.draft,256,"overlong draft preserved")
local utf=char(); eq(C.SendReply(utf,string.rep("\195\169",128)),false,"255 limit measured in bytes")
eq(#calls,before,"validation failures never dispatch")
local maximum=char(); check(C.SendReply(maximum,string.rep("a",255)),"255-byte reply accepted")
C.AcknowledgeReply(maximum,string.rep("a",255))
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
print("PASS: "..n.." direct composer checks (modern/legacy APIs, pending/echo/timeout semantics)")

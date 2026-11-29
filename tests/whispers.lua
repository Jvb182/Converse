-- Transport/session regressions. Actual Core event handling, no frame mocks.
local C={}; assert(loadfile("Core.lua"))("Converse",C)
local n=0
local function check(value,message) assert(value,message); n=n+1 end
local function eq(a,b,message) check(a==b,message..": expected "..tostring(b)..", got "..tostring(a)) end
local db=C.Preferences({}); local s=C.NewSession(db,"Warlock-Home")
local serial=0
local function bn(id,name,text,outgoing,lineID)
    serial=serial+1
    return {event=outgoing and "CHAT_MSG_BN_WHISPER_INFORM" or "CHAT_MSG_BN_WHISPER",sender=name,text=text,transport="bnet",bnetAccountID=id,senderKey="bn:"..id,time=serial,lineID=lineID,group=outgoing and "outgoing" or "whisper"}
end
local r,t=C.Process(s,bn(123,"First Last","Hello there",false,17))
eq(r.classification,"conversation","Battle.net incoming classified as conversation")
eq(r.alert,true,"Battle.net uses whispers attention switch")
eq(#s.order,1,"one Battle.net conversation")
eq(s.order[1],"bn:123","stable account namespace")
eq(t.sender,"First Last","full Battle.net display name preserved")
eq(t.transport,"bnet","thread stores Battle.net transport")
eq(t.bnetAccountID,123,"thread stores native account target")
eq(s.current.transport,"bnet","Focus item preserves whisper transport")
eq(s.current.bnetAccountID,123,"Focus item preserves native target")
eq(t.status,"New","receiving and opening a future draft stays New")
C.Process(s,bn(123,"Updated Display Name","Another line",false,18))
eq(#s.order,1,"display name change retains same account thread")
eq(t.sender,"Updated Display Name","thread display name can update")
eq(#t.messages,2,"incoming messages append same thread")
C.Process(s,bn(123,"Updated Display Name","My reply",true,19))
eq(t.status,"Replied","Battle.net outgoing marks Replied")
eq(#t.messages,3,"Battle.net outgoing joins original thread")
eq(t.messages[3].outgoing,true,"outgoing direction stored")
eq(t.bnetAccountID,123,"outgoing preserves draft target metadata")
C.Process(s,bn(456,"Updated Display Name","Same name, other account",false,18))
eq(#s.order,2,"different Battle.net IDs remain separate")
eq(#s.threads["bn:456"].messages,1,"same line number on different sender is distinct")
C.Process(s,{event="CHAT_MSG_WHISPER",sender="Updated Display Name",text="Character-name counterpart",time=5,group="whisper"})
eq(#s.order,3,"character and Battle.net namespace stay separate")
eq(s.threads[C.Identity("Updated Display Name")].transport,"character","normal whisper keeps character transport")
C.Process(s,bn(789,"Warlock","same name as my character",false,20))
check(s.threads["bn:789"],"Battle.net display name matching player is not ignored as own ad")
db.whispers=false
local quiet=C.Classify(bn(123,"First Last","quiet"),db,s.player)
eq(quiet.classification,"conversation","disabled alerts still classify Battle.net whisper")
eq(quiet.alert,false,"Battle.net notification switch respected")
local fallback=C.NewSession(C.Preferences({}),"Warlock-Home")
C.Process(fallback,{event="CHAT_MSG_BN_WHISPER",sender="First Last",text="ID supplied without senderKey",bnetAccountID=999,time=1})
check(fallback.threads["bn:999"],"stable ID fallback supported")
local duplicate=C.Process(s,bn(456,"Updated Display Name","Same name, other account",false,18))
eq(duplicate.classification,"duplicate","same account and line are deduplicated")
print("PASS: "..n.." Battle.net and character whisper transport checks")

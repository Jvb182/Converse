-- Saved history is a separate per-character SavedVariable. Reload is modelled
-- with a freshly loaded addon namespace, never by sharing runtime thread tables.
local function namespace()
    local C={}; assert(loadfile("Core.lua"))("Converse",C); assert(loadfile("History.lua"))("Converse",C); return C
end
local C=namespace(); local n=0
local function check(value,message) assert(value,message); n=n+1 end
local function eq(a,b,message) check(a==b,message..": expected "..tostring(b)..", got "..tostring(a)) end
local wall=1795900000
function GetServerTime() return wall end
function time() return wall-100 end
function GetTime() return 12 end
eq(C.Now(),wall,"server wall clock preferred over uptime")
local server=GetServerTime; GetServerTime=nil; eq(C.Now(),wall-100,"local wall clock fallback")
GetServerTime=function() error("unavailable") end; eq(C.Now(),wall-100,"failed server clock falls back")
GetServerTime=server
local db=C.Preferences({inboxLimit=20,messageLimit=10}); local session=C.NewSession(db,"Warlock-Home")
local store=C.RestoreHistory(session,nil)
check(store~=db,"history store independent from preferences")
eq(store.version,1,"history schema version")
eq(#session.order,0,"new archive empty")
local function event(sender,text,kind,id)
    return {event=kind or "CHAT_MSG_WHISPER",sender=sender,text=text,time=wall,group="whisper",bnetAccountID=id,transport=id and "bnet" or "character",senderKey=id and "bn:"..id or nil}
end
C.Process(session,event("Buyer-Other","hello\nexact |Hitem:1|h[item]|h"))
local t=session.threads["buyer-other"]; t.draft="Draft with\nnewlines & exact text"; t.service=db.services[1]
t.requests.arcanite={text="original request",latest="latest",first=wall-2,time=wall-1,count=2,service="arcanite",reason="why",alerted=true,classification="strong"}
check(C.SaveHistoryThread(session,t),"captured thread saved")
eq(store.threads["buyer-other"].draft,t.draft,"draft exact text persisted")
check(store.threads["buyer-other"]~=t,"saved thread independent")
check(store.threads["buyer-other"].messages~=t.messages,"saved messages independent")
local original=t.messages[1].text; t.messages[1].text="runtime edit"
eq(store.threads["buyer-other"].messages[1].text,original,"runtime mutation cannot silently alter archive")
t.messages[1].text=original
C.Process(session,event("First Last","BNet incoming","CHAT_MSG_BN_WHISPER",123))
local b=session.threads["bn:123"]; b.status="Replied"; b.draft="BN draft"
check(C.SaveHistoryThread(session,b),"BNet thread saved")
t.pendingReply={text="pending text",draft="pending draft",at=12,target="Buyer-Other"}; t.replyError="temporary"; t.ui={}; t.callback=function() end
check(C.SaveHistoryThread(session,t),"pending send snapshot saved safely")
local saved=store.threads[t.key]
check(saved.pendingReply==nil and saved.replyError==nil and saved.ui==nil and saved.callback==nil,"no transient thread data serialized")
check(store.queue==nil and store.seen==nil and store.deferred==nil and store.db==nil,"no runtime session data serialized")
eq(saved.unconfirmed,true,"unconfirmed send only persists recovery flag")
eq(saved.draft,t.draft,"newer draft wins over unconfirmed sent text")
t.draft=""; C.SaveHistoryThread(session,t); eq(store.threads[t.key].draft,"pending draft","empty draft recovers interrupted pending text")
local D=namespace(); local restored=D.NewSession(db,"Warlock-Home"); local restoredStore=D.RestoreHistory(restored,store)
eq(#restored.order,2,"reload restores both conversations")
eq(restored.order[1],"buyer-other","original order kept")
eq(restored.order[2],"bn:123","BNet order kept")
local rt=restored.threads["buyer-other"]; local rb=restored.threads["bn:123"]
eq(rt.messages[1].text,original,"reload preserves exact message")
eq(rt.messages[1].time,wall,"persisted timestamp is wall time")
eq(rt.requests.arcanite.latest,"latest","request metadata restored")
eq(rt.service,db.services[1],"service ID resolves live preference definition")
eq(rb.status,"Replied","status restored")
eq(rb.draft,"BN draft","BNet draft restored")
eq(rb.bnetAccountID,123,"historical BNet account ID retained for archive validation")
eq(rb.transport,"bnet","BNet transport restored")
eq(rb.routeNeedsConfirmation,true,"restored numeric Battle.net route is never automatically trusted")
eq(rt.pendingReply,nil,"reload never restores pending dispatch")
check(rt.replyError and rt.replyError:find("unconfirmed",1,true),"interrupted send restores uncertainty guidance")
eq(#restored.queue,0,"reload never alerts old history")
eq(restored.current,nil,"reload has no stale Focus card")
check(restoredStore~=store and rt~=store.threads["buyer-other"],"reload data independent from old archive and runtime")
-- No age or count pruning: archive retention is deliberately unbounded.
local many=D.NewSession(db,"Warlock-Home"); D.RestoreHistory(many,nil)
for i=1,250 do
    local key="p"..i.."-home"; local thread={key=key,sender="P"..i.."-Home",transport="character",updated=1,messages={},requests={},draft="draft"..i,status="New"}
    for j=1,50 do thread.messages[j]={text="old message "..j,time=1,outgoing=false} end
    many.threads[key]=thread; many.order[#many.order+1]=key
end
check(D.SaveHistory(many),"large archive saved")
local after=D.NewSession(db,"Warlock-Home"); D.RestoreHistory(after,many.historyStore)
eq(#after.order,250,"no thread count or age expiration")
eq(#after.threads["p1-home"].messages,50,"no message count or age expiration")
eq(after.threads["p250-home"].draft,"draft250","older drafts retained")
-- Defensive validation strips malformed entries, duplicate order and raw state.
local malformed={version=1,threads={
    ["good-home"]={sender="Good-Home",status="invalid",unread=-4,updated=0/0,messages={[1]={text="one",time="7"},[3]={text="three",time=9},[4]={text=function() end}},requests={},draft="keep",pendingReply=nil},
    ["bad-home"]={sender=123,messages={}},
    ["bn:99"]={sender="BN",transport="bnet",bnetAccountID="99",messages={},requests={},draft="safe"},
    ["bn:bad"]={sender="Bad ID",transport="bnet",bnetAccountID=-1,messages={}}
},order={"good-home","good-home","missing","bn:99"},queue={"never restore"}}
local defensive=D.NewSession(db,"Warlock-Home"); local clean=D.RestoreHistory(defensive,malformed)
eq(#defensive.order,2,"invalid records and duplicate order removed")
eq(defensive.threads["good-home"].status,"New","invalid status safely defaults")
eq(defensive.threads["good-home"].unread,0,"negative unread sanitized")
eq(defensive.threads["good-home"].updated,0,"NaN time sanitized")
eq(#defensive.threads["good-home"].messages,2,"sparse valid messages retained")
eq(defensive.threads["bn:99"].bnetAccountID,99,"numeric stable account ID canonicalized")
eq(clean.queue,nil,"transient top-level fields not restored")
local future={version=999,threads=clean.threads,order=clean.order,futureField="preserve"}
local futureSession=D.NewSession(db,"Warlock-Home"); eq(D.RestoreHistory(futureSession,future),future,"unknown archive preserved untouched")
check(futureSession.historyReadOnly and futureSession.historyWarning,"unknown version exposes read-only guidance")
eq(D.SaveHistory(futureSession),false,"unknown archive not overwritten on logout")
eq(future.futureField,"preserve","unknown future fields preserved")
-- Explicit clear edits the store in place, and stale closures cannot resurrect it.
rt.pendingReply={text="in flight",at=12}; local preferences=restored.db; local oldStore=restored.historyStore
eq(D.ClearHistory(restored),oldStore,"clear retains SavedVariable reference")
eq(#restored.order,0,"clear removes runtime conversations")
eq(next(restored.threads),nil,"clear removes runtime drafts")
eq(#oldStore.order,0,"clear empties saved order")
eq(next(oldStore.threads),nil,"clear empties saved records")
eq(restored.db,preferences,"clear preserves preferences")
eq(restored.clearedReplyTargets[rt.key],wall+10,"clear leaves payload-free late-echo tombstone")
eq(D.SaveHistoryThread(restored,rt),false,"stale thread cannot repopulate cleared archive")
local empty=D.NewSession(db,"Warlock-Home"); D.RestoreHistory(empty,oldStore)
eq(#empty.order,0,"clear then reload truly stays empty")
D.ClearHistory(futureSession); check(not futureSession.historyReadOnly,"explicit clear can reset unsupported archive")
eq(future.version,1,"explicit clear starts supported empty archive")
local otherCharacter=D.NewSession(db,"Other-OtherRealm"); D.RestoreHistory(otherCharacter,nil)
eq(#otherCharacter.order,0,"separate per-character store has no mixed account history")
-- Durable BattleTags bind history; old/session-local numeric IDs never do.
local identities=D.NewSession(db,"Warlock-Home"); D.RestoreHistory(identities,nil)
local durable={key="btag:friend#1234",sender="Old Display",transport="bnet",bnetAccountID=123,battleTag="Friend#1234",draft="private saved reply",messages={{text="private history",time=wall}},requests={},status="New"}
local localOnly={key="bn:live:sessionA:123",sender="No BattleTag",transport="bnet",bnetAccountID=123,messages={},requests={},draft="isolated"}
local noID={key="bn:live:sessionA:name:friendlyname",sender="Friendly Name",transport="bnet",messages={},requests={},draft="not routable"}
identities.threads[durable.key]=durable; identities.order[#identities.order+1]=durable.key
identities.threads[localOnly.key]=localOnly; identities.order[#identities.order+1]=localOnly.key
identities.threads[noID.key]=noID; identities.order[#identities.order+1]=noID.key
check(D.SaveHistory(identities),"durable and session-local identities can be archived")
local nextLogin=D.NewSession(db,"Warlock-Home"); D.RestoreHistory(nextLogin,identities.historyStore)
local oldFriend=nextLogin.threads[durable.key]
eq(oldFriend.battleTag,"Friend#1234","verified BattleTag persisted independently from display name")
eq(oldFriend.routeNeedsConfirmation,true,"even durable restored thread requires fresh route confirmation")
eq(nextLogin.threads[localOnly.key].routeNeedsConfirmation,true,"old session-local record restored read-only")
eq(nextLogin.threads[noID.key].draft,"not routable","missing-ID session-local history remains readable")
eq(nextLogin.threads[noID.key].routeNeedsConfirmation,true,"missing-ID restored history remains unsendable")
local newPerson={key="btag:someoneelse#9999",sender="Old Display",transport="bnet",bnetAccountID=123,battleTag="SomeoneElse#9999",messages={},requests={},draft=""}
nextLogin.threads[newPerson.key]=newPerson; nextLogin.order[#nextLogin.order+1]=newPerson.key
check(D.SaveHistoryThread(nextLogin,newPerson),"recycled numeric ID belongs to distinct durable account")
eq(nextLogin.threads[durable.key].draft,"private saved reply","recycled ID cannot inherit previous contact draft")
eq(#nextLogin.threads[durable.key].messages,1,"recycled ID cannot mix old contact messages")
check(nextLogin.threads[durable.key]~=nextLogin.threads[newPerson.key],"same display label and numeric ID do not merge different BattleTags")
local badTag={version=1,threads={["btag:other#2222"]={sender="Mismatch",transport="bnet",bnetAccountID=123,battleTag="Actual#1111",messages={},requests={}}},order={"btag:other#2222"}}
local badSession=D.NewSession(db,"Warlock-Home"); D.RestoreHistory(badSession,badTag)
eq(#badSession.order,0,"mismatched durable key and BattleTag are rejected")
check(identities.historyStore.threads[durable.key].routeNeedsConfirmation==nil,"route trust is never persisted")
-- Archive is independent of reply status; delete targets only one conversation.
local M=namespace(); local chats=M.NewSession(M.Preferences({}),"Warlock-Home"); M.RestoreHistory(chats,nil)
M.Process(chats,event("Archive-Home","first message")); M.Process(chats,event("Keeper-Home","keep me"))
local a=chats.threads["archive-home"]; a.draft="unfinished draft"; M.SaveHistoryThread(chats,a)
check(M.ArchiveChat(chats,a.key,true),"archive succeeds")
check(a.archived and a.status=="New" and a.unread==0,"archive flag independent from reply status")
check(a.draft=="unfinished draft" and #a.messages==1,"archive retains draft and transcript")
check(chats.current.key=="keeper-home" and #chats.queue==0,"archive removes only its notifications")
check(chats.historyStore.threads[a.key].archived,"archive state saved immediately")
local N=namespace(); local again=N.NewSession(chats.db,"Warlock-Home"); N.RestoreHistory(again,chats.historyStore)
a=again.threads["archive-home"]
check(a.archived and a.draft=="unfinished draft","archived chat and draft survive reload")
check(N.ArchiveChat(again,a.key,false) and not a.archived,"restore returns chat without changing contents")
N.ArchiveChat(again,a.key,true); N.Process(again,event("Archive-Home","new incoming"))
check(not a.archived and #a.messages==2 and a.draft=="unfinished draft","new incoming reactivates archived chat and keeps draft")
N.ArchiveChat(again,a.key,true); N.Process(again,event("Archive-Home","previous outgoing echo","CHAT_MSG_WHISPER_INFORM"))
check(a.archived,"outgoing acknowledgement does not reactivate archived chat")
a.pendingReply={text="pending outgoing",draft="pending outgoing",at=12}; N.SaveHistoryThread(again,a)
check(N.DeleteChat(again,a.key),"delete succeeds")
check(not again.threads[a.key] and not again.historyStore.threads[a.key],"delete removes live and saved thread")
eq(#again.order,1,"delete removes live order entry"); eq(#again.historyStore.order,1,"delete removes saved order entry")
check(a.draft=="" and not a.pendingReply and #a.messages==0,"delete clears detached draft and pending data")
check(not N.SaveHistoryThread(again,a) and not N.SaveHistoryDraft(again,a),"stale UI writes cannot resurrect deleted chat")
local late=N.Process(again,event("Archive-Home","pending outgoing","CHAT_MSG_WHISPER_INFORM"))
check(late.classification=="ignored" and not again.threads[a.key],"late send confirmation cannot resurrect deleted chat")
N.Process(again,event("Archive-Home","fresh start")); local fresh=again.threads[a.key]
check(#fresh.messages==1 and fresh.messages[1].text=="fresh start" and not fresh.draft,"new incoming after delete starts clean")
eq(again.threads["keeper-home"].messages[1].text,"keep me","other chat retained")
local O=namespace(); local reloaded=O.NewSession(again.db,"Warlock-Home"); O.RestoreHistory(reloaded,again.historyStore)
eq(#reloaded.threads[a.key].messages,1,"deleted old messages stay gone after reload")
reloaded.historyReadOnly=true
check(not O.ArchiveChat(reloaded,a.key,true) and not O.DeleteChat(reloaded,a.key),"unknown history format stays protected from single-chat mutations")
print("PASS: "..n.." persistent history checks (reload, drafts, archive/restore/delete, BNet IDs, retention, explicit clear)")

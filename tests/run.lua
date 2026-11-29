local C={}; assert(loadfile("Core.lua"))("Converse",C)
assert(loadfile("Professions.lua"))("Converse",C)
local n=0
local function eq(a,b,label) assert(a==b,(label or "value")..": expected "..tostring(b)..", got "..tostring(a)); n=n+1 end
local db=C.Preferences({servicesEnabled=true})
local function match(s,availability) return C.Match({text=s},db.services,availability or "available") end
eq(match("WTB Arcanite transumution, my mats + tip").classification,"strong","typo")
eq(match("LF alch for arcanite xmute").service.id,"arcanite","shorthand")
eq(match("WTS Arcanite xmute, my CD is up").classification,"ignored","seller")
eq(match("WTB Arcanite Bars x10").classification,"ignored","bars")
eq(match("How much is an Arcanite transmute?").classification,"possible","price")
eq(match("Arcanite").alert,false,"bare mention")
eq(match("WTB and WTS Arcanite xmute").classification,"possible","contradiction")
eq(match("WTB |cff0070dd|Hitem:123:0|h[Arcanite]|h|r xmute").classification,"strong","visible link")
eq(match("WTB arcanite xmute","on cooldown").alert,false,"cooldown")
eq(match("WTB arcanite xmute","off duty").alert,false,"off duty")
eq(C.Mention("Hi Warlockish", "Warlock-Home"),false,"substring")
eq(C.Mention("Warlock, hello", "Warlock-Home"),true,"name token")
eq(C.IsSelf("Warlock-Other","Warlock-Home"),false,"other realm same name")
local s=C.NewSession(db,"Warlock-Home")
local serial=0
local function event(sender,txt,kind,line)
    serial=serial+1; return {event=kind or "CHAT_MSG_CHANNEL",sender=sender,text=txt,group="channel",channel="Trade",time=serial,lineID=line}
end
C.Process(s,event("One-Home","WTB Arcanite xmute")); C.Process(s,event("One-Home","WTB Arcanite xmute"))
eq(#s.order,1,"same buyer one thread"); eq(s.threads["one-home"].requests.arcanite.count,2,"repeat count"); eq(#s.queue,0,"repeat no extra queue")
C.Process(s,event("Two-Home","LF alch arcanite")); eq(#s.order,2,"separate buyers")
eq(s.current.sender,"One-Home","first card")
C.Process(s,event("Leader-Home","MOVE","CHAT_MSG_RAID_WARNING")); eq(s.current.kind,"warning","raid preemption")
C.Advance(s); eq(s.current.sender,"One-Home","original survives preemption")
local t=s.threads["one-home"]; eq(t.status,"New","draft not sent")
C.Process(s,event("One-Home","Hey","CHAT_MSG_WHISPER_INFORM")); eq(t.status,"Replied","outgoing marks replied")
C.Process(s,event("One-Home","Thanks","CHAT_MSG_WHISPER")); eq(#t.messages,2,"conversation messages"); eq(#s.order,3,"no duplicate whisper thread")
eq(t.requests.arcanite.text,"WTB Arcanite xmute","request preserved")
C.Process(s,event("Three-Home","hi Warlock","CHAT_MSG_SAY",900)); local before=#s.order
local duplicate=C.Process(s,event("Three-Home","hi Warlock","CHAT_MSG_SAY",900)); eq(duplicate.classification,"duplicate","line dedup"); eq(#s.order,before,"duplicate no thread")
C.Process(s,event("Warlock-Home","WTB Arcanite xmute")); eq(#s.order,before,"own ad ignored")
local fresh=C.NewSession(db,"Warlock-Home"); C.SetCombat(fresh,true,1)
C.Process(fresh,event("Buyer-Other","WTB Arcanite xmute")); eq(fresh.current,nil,"quiet combat"); eq(#fresh.order,1,"combat saved")
C.SetCombat(fresh,false,5); eq(fresh.current.kind,"summary","combat summary"); C.Advance(fresh); C.SetCombat(fresh,false,6); eq(fresh.current,nil,"one summary")
local test=C.NewSession(db,"Warlock-Home"); local e=event("Buyer-Other","WTB Arcanite transumution")
local r=C.Classify(e,db,test.player); eq(#test.order,0,"tester no threads"); eq(test.current,nil,"tester no cards"); eq(next(test.seen),nil,"tester no dedup side effect")
eq(C.Process(test,e).classification,r.classification,"live same matcher")
db.enabled=false; eq(C.Classify(e,db,test.player).classification,"ignored","paused tester matches live"); db.enabled=true
local ce=event("Another-Other","WTB Arcanite xmute"); ce.combat=true
eq(C.Classify(ce,db,test.player).alert,false,"combat tester quiet")
db.inboxLimit=20; db.messageLimit=10
local bound=C.NewSession(db,"Warlock-Home")
for i=1,100 do C.Process(bound,event("P"..i.."-Home","hi","CHAT_MSG_WHISPER")) end
eq(#bound.order,20,"bounded threads"); eq(#bound.queue<=20,true,"bounded queue")
for i=1,100 do C.Process(bound,event("P100-Home","message "..i,"CHAT_MSG_WHISPER")) end
eq(#bound.threads["p100-home"].messages,10,"bounded messages")
local custom=C.Copy(db.services); custom[#custom+1]={id="port",enabled=true,aliases="portal,port",verbs="mage,portal,port"}
eq(C.Match("LF mage portal",custom,"available").service.id,"port","custom service")
local quiet=C.NewSession(C.Preferences({servicesEnabled=true}),"Warlock-Home")
C.Process(quiet,event("Buyer-Home","WTB Arcanite xmute")); quiet.db.availability="off duty"; C.Reconcile(quiet)
eq(quiet.current,nil,"off duty immediately clears active service card"); eq(#quiet.order,1,"off duty preserves inbox")
quiet.db.availability="available"; C.Process(quiet,event("Other-Home","hello","CHAT_MSG_WHISPER")); quiet.db.enabled=false; C.Reconcile(quiet)
eq(quiet.current,nil,"pausing immediately clears focus"); eq(#quiet.queue,0,"pausing clears queue")
local combatBound=C.NewSession(C.Preferences({servicesEnabled=true,inboxLimit=20}),"Warlock-Home")
C.SetCombat(combatBound,true,1)
for i=1,80 do local ce=event("B"..i.."-Home","WTB Arcanite xmute"); ce.combat=true; C.Process(combatBound,ce) end
local deferredCount=0; for _ in pairs(combatBound.deferred) do deferredCount=deferredCount+1 end
eq(deferredCount,20,"combat deferred map bounded to retained threads")
C.Dismiss(combatBound,"b80-home"); eq(combatBound.deferred["b80-home"],nil,"dismissed request removed from summary")
local protected=C.NewSession(C.Preferences({inboxLimit=20}),"Warlock-Home")
C.Process(protected,event("Draft-Home","hello","CHAT_MSG_WHISPER")); protected.threads["draft-home"].draft="Keep this unsent reply"
for i=1,70 do C.Process(protected,event("Flood"..i.."-Home","hello","CHAT_MSG_WHISPER")) end
eq(protected.threads["draft-home"].draft,"Keep this unsent reply","bounded inbox preserves actively drafted conversation")
eq(#protected.order,20,"draft protection keeps inbox bounded")
for _,thread in pairs(protected.threads) do thread.draft="unsent" end
local dropped=C.Process(protected,event("OneMore-Home","hello","CHAT_MSG_WHISPER"))
eq(dropped.classification,"ignored","new message yields when all retained conversations have drafts")
eq(protected.threads["onemore-home"],nil,"overflow creates no orphan thread")
local orphan=false; for _,item in ipairs(protected.queue) do if not protected.threads[item.key] then orphan=true end end
eq(orphan,false,"overflow creates no queued alert without a thread")
protected.db.inboxLimit=5
C.Process(protected,event("Draft-Home","Another line","CHAT_MSG_WHISPER"))
eq(#protected.order,20,"lowering capacity does not erase existing protected drafts")
eq(protected.threads["draft-home"].draft,"unsent","protected draft survives lower retention setting")
print("PASS: "..n.." matcher and event-engine checks (Lua ".._VERSION..")")

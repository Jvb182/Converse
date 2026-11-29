-- Product regressions: actual session/matcher code, no WoW frame mocks.
local C = {}; assert(loadfile("Core.lua"))("Converse", C)
assert(loadfile("Professions.lua"))("Converse", C)
local count = 0
local function check(name, condition)
    assert(condition, name); count = count + 1
end
local function fresh()
    local db = C.Preferences({servicesEnabled=true})
    return C.NewSession(db, "Warlock-Home"), db
end
local function event(sender, text, time, kind)
    return {event=kind or "CHAT_MSG_CHANNEL", sender=sender, text=text,
        time=time or 1, group="channel", channel="Trade"}
end

local s = fresh()
C.Process(s,event("Buyer-Other", "Arcanite"))
check("ambiguous message stays quiet", s.current == nil)
C.Process(s,event("Buyer-Other", "WTB Arcanite transmute",2))
check("clear request after ambiguous mention can alert", s.current and s.current.sender == "Buyer-Other")
check("upgrade keeps one conversation", #s.order == 1)

s = fresh(); s.db.availability = "cooldown"
C.Process(s,event("Buyer-Other", "WTB Arcanite transmute"))
check("cooldown saves quietly", #s.order == 1 and s.current == nil)
s.db.availability = "available"
C.Process(s,event("Buyer-Other", "WTB Arcanite transmute",2))
check("newly available request may alert", s.current and s.current.sender == "Buyer-Other")

s = fresh()
C.Process(s,event("One-Other", "WTB Arcanite transmute"))
C.Process(s,event("Two-Other", "WTB Arcanite transmute",2))
C.SetCombat(s,true,3)
check("combat entry suppresses current and queued profession cards", not s.current or s.current.kind ~= "strong")
C.SetCombat(s,false,4)
check("combat entry preserves one catch-up summary", s.current and s.current.kind == "summary")
C.Advance(s); C.SetCombat(s,false,5)
check("catch-up summary does not repeat", s.current == nil)

s = fresh()
C.Process(s,event("Buyer-Other", "WTB Arcanite transmute"))
C.Process(s,event("Buyer-Other", "Still need that?",2,"CHAT_MSG_WHISPER"))
C.Process(s,event("Buyer-Other", "Yes, I can help",3,"CHAT_MSG_WHISPER_INFORM"))
local t = s.threads[C.Identity("Buyer-Other")]
check("incoming and outgoing share original request thread", #s.order == 1 and t.requests.arcanite and #t.messages == 2)
check("outgoing whisper marks replied", t.status == "Replied")
C.Process(s,event("Buyer-Elsewhere", "Hello",4,"CHAT_MSG_WHISPER"))
check("same name on another realm stays separate", #s.order == 2)
C.Process(s,event("Warlock-Elsewhere", "Hello",5,"CHAT_MSG_WHISPER"))
check("different realm same own name is another person", #s.order == 3)

s = fresh()
C.Process(s,event("Buyer-Other", "WTB Arcanite transmute"))
C.Process(s,event("Leader-Home", "Move out!",2,"CHAT_MSG_RAID_WARNING"))
check("raid warning preempts buyer", s.current and s.current.kind == "warning")
C.Advance(s)
check("preempted buyer survives warning", s.current and s.current.sender == "Buyer-Other")

s = fresh()
C.Process(s,event("One-Other", "WTB Arcanite transmute"))
C.Process(s,event("Two-Other", "WTB Arcanite transmute",2))
s.db.availability = "off duty"; C.Reconcile(s)
check("off duty removes active and queued buyer cards immediately", s.current == nil and #s.queue == 0)
check("attention setting changes preserve inbox", #s.order == 2)
s.db.availability = "available"
C.Process(s,event("Friend-Other", "Hello",3,"CHAT_MSG_WHISPER"))
s.db.enabled = false; C.Reconcile(s)
check("pausing removes current interruptions", s.current == nil and #s.queue == 0)
local r = C.Classify(event("Buyer-Other", "WTB Arcanite transmute"), s.db, s.player)
check("paused tester agrees with live ignore", r.classification == "ignored" and not r.alert)
s.db.enabled = true
local e = event("New-Other", "WTB Arcanite transmute"); e.combat = true
r = C.Classify(e,s.db,s.player)
check("combat tester reports quiet buyer request", r.classification == "strong" and not r.alert)

-- Permanent archives must not turn the short repeat-ad quiet window into a
-- lifetime ban on notifications from a returning customer.
assert(loadfile("History.lua"))("Converse", C)
s = fresh(); C.RestoreHistory(s,nil)
local start=1795900000
C.Process(s,event("Returning-Other","WTB Arcanite transmute",start))
local buyer=s.threads["returning-other"]
check("first buyer alerts", s.current and buyer.unread==1)
C.Process(s,event("Returning-Other","Happy to help",start+1,"CHAT_MSG_WHISPER_INFORM"))
check("sending does not change unread", buyer.status=="Replied" and buyer.unread==1)
C.MarkChatRead(s,buyer.key)
local function reload(old)
    local D={}
    for _,file in ipairs({"Core.lua","Professions.lua","History.lua"}) do assert(loadfile(file))("Converse",D) end
    local restored=D.NewSession(D.Preferences(C.Copy(old.db)),"Warlock-Home")
    D.RestoreHistory(restored,C.Copy(old.historyStore))
    return D,restored
end
local D; D,s=reload(s); buyer=s.threads["returning-other"]
check("alert anchor survives reload", buyer.requests.arcanite.lastAlertAt==start)
local repeated=D.Process(s,event("Returning-Other","WTB Arcanite transmute please",start+60))
check("near repeat after reload stays quiet", repeated.repeated and not s.current and buyer.unread==0 and buyer.status=="Replied")
check("repeat does not extend quiet window", buyer.requests.arcanite.lastAlertAt==start)
local renewed=D.Process(s,event("Returning-Other","WTB Arcanite transmute again",start+180))
check("quiet window boundary alerts anew", not renewed.repeated and s.current and buyer.status=="New" and buyer.unread==1)
D.Process(s,event("Returning-Other","Done again",start+181,"CHAT_MSG_WHISPER_INFORM"))
D.MarkChatRead(s,buyer.key)
D,s=reload(s); buyer=s.threads["returning-other"]
D.Process(s,event("Returning-Other","WTB Arcanite transmute next week",start+7*86400))
check("returning buyer after week and reload alerts", s.current and buyer.status=="New" and buyer.unread==1)
check("renewal keeps archive and original request", #s.order==1 and #buyer.messages==2 and buyer.requests.arcanite.text=="WTB Arcanite transmute")
-- Existing 0.4.0 archives lack the new timestamps.
buyer.requests.arcanite.lastAlertAt=nil; buyer.requests.arcanite.cycleStartedAt=nil
buyer.requests.arcanite.time=start; buyer.requests.arcanite.alerted=true
buyer.status="Dismissed"; buyer.unread=0; D.SaveHistory(s)
D,s=reload(s); buyer=s.threads["returning-other"]
D.Process(s,event("Returning-Other","WTB Arcanite transmute legacy archive",start+8*86400))
check("legacy archived dismissed buyer can return", s.current and buyer.status=="New" and buyer.unread==1)

print("PASS: " .. count .. " product regression checks")

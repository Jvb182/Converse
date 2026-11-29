local function namespace()
    local C={}; for _,f in ipairs({"Core.lua","Professions.lua","Composer.lua","Conversations.lua","History.lua"}) do assert(loadfile(f))("Converse",C) end; return C
end
local C=namespace(); local n=0
local function check(v,s) assert(v,s); n=n+1 end
function GetServerTime() return 1800000000 end
C.CanonicalSender=function(name) return name:find("-",1,true) and name or name.."-Home" end
local s=C.NewSession(C.Preferences({}),"Warlock-Home"); C.RestoreHistory(s,nil)
local function event(kind,text,sender,group,channel)
    return {event=kind,text=text,sender=sender or "Friend-Home",group=group or "whisper",channel=channel,time=1800000000}
end
C.Process(s,event("CHAT_MSG_WHISPER","hello")); local t=s.threads["friend-home"]
C.Dismiss(s,t.key); check(t.unread==1 and t.status=="New" and not s.current,"popup dismissal preserves unread and workflow")
C.Process(s,event("CHAT_MSG_WHISPER_INFORM","reply")); check(t.unread==1 and t.status=="Replied","sending does not pretend older messages were read")
C.Process(s,event("CHAT_MSG_WHISPER","another message")); check(t.status=="New" and t.unread==2,"new incoming restores needs-reply status")
check(C.ChatMatches(t,"","All text",false,"Unread"),"unread view is based on unread count")
C.MarkChatRead(s,t.key); check(t.unread==0 and t.readCount==3 and t.status=="New","reading does not claim replied")
check(not C.ChatMatches(t,"","All text",false,"Unread"),"read chat leaves unread view")
local fresh=C.CreateChat(s,"Fresh-Other"); check(fresh and fresh.status=="Draft" and fresh.unread==0 and #fresh.messages==0,"new chat is an unsent empty draft")
local spaced=C.CreateChat(s,"Tracer Nine"); check(spaced.sender=="Tracer Nine-Home","client-compatible spaced name canonicalizes exactly")
check(not C.CreateChat(s,"TracerNine-Home"),"space normalization collision cannot silently choose a different saved recipient")
check(not C.CreateChat(s,"bn:123"),"character input cannot address reserved transport keys")
fresh.draft="keep my draft"; C.ArchiveChat(s,fresh.key,true)
check(C.CreateChat(s,"Fresh-Other")==fresh and fresh.draft=="keep my draft" and not fresh.archived,"new-chat existing recipient restores its draft")
for _,name in ipairs({""," ","/run something","Bad|Name","Tag#1234","Bad\nName"}) do check(not C.CreateChat(s,name),"invalid recipient cannot create chat: "..name) end
t.messages[1].text="Need health potion, please"; t.messages[2].text="Literal [.*] search"; t.messages[3].text="health potion later"
check(C.ChatMatches(t,"HEALTH POTION","Messages",false,"All"),"message search accepts phrases case-insensitively")
check(C.ChatMatches(t,"[.*]","Messages",false,"All"),"search uses literal text rather than pattern execution")
check(not C.ChatMatches(t,"health potion","People",false,"All"),"people search does not accidentally search message bodies")
check(C.ChatMatches(t,"Friend","People",false,"All"),"people search finds names")
t.draft="unsent"; t.status="Replied"; check(C.ChatMatches(t,"","All text",false,"Draft"),"draft filter includes existing replied conversations with drafts")
t.draft="  \n "; check(not C.ChatMatches(t,"","All text",false,"Draft"),"draft filter excludes blank-only drafts")
local hits=C.FindMessages(t,"health potion"); check(#hits==2 and hits[1]==1 and hits[2]==3,"search navigation returns precise message indexes")
C.ArchiveChat(s,t.key,true)
check(not C.ChatMatches(t,"potion","Messages",false,"All") and C.ChatMatches(t,"potion","Messages",true,"All"),"archived search scope is explicit")
check(C.ChatMatches(t,"potion","Messages",false,"Archived"),"Archived view remains searchable")
C.Process(s,event("CHAT_MSG_GUILD","Warlock, want an enchant?","Guildmate-Home","guild","Guild"))
local guild=s.threads["guildmate-home"]; check(guild and C.MessageContext(guild.messages[1])=="Guild","public mention retains source context")
check(C.MessageContext({kind="mention"}):find("unavailable",1,true),"old public messages do not pretend their source is known")
check(C.MessageContext({kind="warning"})=="Raid warning","old warning retains honest context")
t.viewStart=11; t.viewScroll=77; t.viewFollowing=false; t.viewCount=3; C.SaveHistoryView(s,t)
local D=namespace(); local loaded=D.NewSession(s.db,"Warlock-Home"); D.RestoreHistory(loaded,s.historyStore)
check(loaded.threads[t.key].viewStart==11 and loaded.threads[t.key].viewScroll==77 and not loaded.threads[t.key].viewFollowing,"reading position survives independent reload")
check(loaded.threads[guild.key].messages[1].sourceGroup=="guild" and D.MessageContext(loaded.threads[guild.key].messages[1])=="Guild","public context survives history roundtrip")
local contacts={{accountName="Shared Name",battleTag="Safe#1234",bnetAccountID=17}}
function BNGetNumFriends() return #contacts end
C_BattleNet={GetFriendAccountInfo=function(i) return contacts[i] end}
local picked=C.BattleNetContacts()[1]; contacts[1].bnetAccountID=33
local bn=C.CreateChat(s,picked); check(bn.key=="btag:safe#1234" and bn.bnetAccountID==33,"stale picker numeric ID is reverified against durable identity")
contacts={{accountName="Shared Name",battleTag="Other#5555",bnetAccountID=33}}
check(not C.CreateChat(s,picked),"reused ID and display name cannot create the wrong BNet chat")
BNGetNumFriends=nil; check(#C.BattleNetContacts()==0 and not C.CreateChat(s,picked),"unavailable friend API disables guessing")
s.historyReadOnly=true; check(not C.CreateChat(s,"Blocked-Home"),"future history schema blocks new writes")
print("PASS: "..n.." natural conversation checks (read state, new chat, search, context, view persistence, safe recipients)")

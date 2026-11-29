-- Offline WoW surface mock. Validates wiring and state, never proves rendered/live behavior.
local n,now=0,100
local function check(v,s) assert(v,s); n=n+1 end
local all={}; local methods={}
local function obj(kind,parent,name)
    local f=setmetatable({kind=kind,parent=parent,name=name,scripts={},shown=true,width=400,height=30,text="",events={}}, {__index=methods})
    all[#all+1]=f; if name then _G[name]=f end; return f
end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:RegisterEvent(e) check(not self.events[e],"duplicate event registration "..e); self.events[e]=true end
function methods:CreateFontString() return obj("FontString",self) end
function methods:CreateTexture() return obj("Texture",self) end
function methods:GetThumbTexture() return obj("Texture",self) end
function methods:SetVertexColor() end
function methods:SetPoint(...) self.point={...} end
function methods:ClearAllPoints() self.point=nil end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetCenter() return 960,540 end
function methods:GetEffectiveScale() return 1 end
function methods:GetParent() return self.parent end
function methods:SetText(t) self.text=t end
function methods:GetText() return self.text end
function methods:SetFont(_,size) self.fontSize=size end
function methods:GetStringHeight() return math.max(1,math.ceil(#self.text/math.max(1,math.floor(self.width/((self.fontSize or 14)*0.55)))))*(self.fontSize or 14) end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:Show() self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsMouseOver() return false end
function methods:HasFocus() return self.focus end
function methods:ClearFocus() if self.focus then self.focus=false; if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end end end
function methods:SetFocus() self.focus=true end
function methods:SetVerticalScroll(v) self.scroll=v end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:SetFrameStrata(v) self.strata=v end
function methods:SetAlpha(v) self.alpha=v end
function methods:SetBackdropColor(...) self.background={...} end
for _,name in ipairs({"SetBackdrop","SetBackdropBorderColor","SetJustifyH","SetJustifyV","SetHighlightTexture","SetMovable","SetClampedToScreen","EnableMouse","RegisterForDrag","StartMoving","StopMovingOrSizing","SetScale","SetScrollChild","EnableMouseWheel","SetAutoFocus","SetFontObject","SetMaxLetters","SetMultiLine","SetTextColor","SetTexture","SetFrameLevel","SetIgnoreParentAlpha","RegisterForClicks","SetOwner","AddLine","SetMinMaxValues","SetValue","SetValueStep","SetOrientation","SetThumbTexture"}) do methods[name]=function() end end
function CreateFrame(kind,name,parent) return obj(kind,parent,name) end
UIParent=obj("Frame"); Minimap=obj("Frame"); GameTooltip=obj("Frame"); DEFAULT_CHAT_FRAME={AddMessage=function() end}
STANDARD_TEXT_FONT="Fonts\\FRIZQT__.TTF"; UISpecialFrames={}; SlashCmdList={}
function GetTime() return now end
function time() return now end
function UnitName() return "Warlock" end
function GetNormalizedRealmName() return "Home" end
function InCombatLockdown() return false end
function GetCursorPosition() return 960,540 end
local drafts,sounds=0,0
ChatFrameUtil={OpenChat=function(command) drafts=drafts+1; check(command=="/w Buyer-Other Hey! Still need help?","whisper draft targets realm sender") end}
function SendChatMessage() error("Converse must never send chat") end
function PlaySound() sounds=sounds+1 end
local C={}; assert(loadfile("Core.lua"))("Converse",C); assert(loadfile("UI.lua"))("Converse",C); assert(loadfile("Runtime.lua"))("Converse",C)
C.HandleEvent("ADDON_LOADED","NotConverse"); check(not C.db,"other addon ignored")
C.HandleEvent("ADDON_LOADED","Converse"); check(C.db and C.pendingSetup and not C.wizard:IsShown(),"first run waits for loading screen")
C.HandleEvent("PLAYER_ENTERING_WORLD"); check(C.wizard:IsShown() and not C.pendingSetup,"first run starts visibly after entering world")
C.wizard:Hide(); SlashCmdList.CONVERSE("")
check(C.wizard:IsShown() and not C.inbox:IsShown(),"first open guides unfinished users instead of bypassing setup")
C.ShowSetup(3); C.wizard:Hide(); C.minimap.scripts.OnClick(C.minimap,"LeftButton")
check(C.wizard:IsShown() and C.setupPage==3,"minimap resumes unfinished setup")
check(not C.db.servicesEnabled and C.db.whispers and not C.db.sound,"conversation-first silent defaults")
check(C.CanonicalSender("Buyer")=="Buyer-Home","short names canonicalized")
check(C.CanonicalSender("Buyer-Other")=="Buyer-Other","cross realm preserved")
for i=1,4 do C.ShowSetup(i); check(C.wizard.body:GetHeight()>0,"setup page "..i) end
C.wizard.next.scripts.OnClick()
check(C.db.setupComplete and C.inbox:IsShown(),"finish permits ordinary inbox navigation")
for _,category in ipairs({"Conversations","Attention","Services","Appearance","Test & Help"}) do C.OpenSettings(category); check(C.settingCategory==category,"settings "..category) end
-- Widget pooling after a complete cycle must stop growing.
local count=#all
for i=1,5 do for _,cat in ipairs({"Conversations","Attention","Services","Appearance","Test & Help"}) do C.OpenSettings(cat) end end
check(#all==count,"settings widgets are pooled")
C.db.width=300; C.db.fontSize=20; C.Preview(); check(C.focus:IsShown() and C.focus.strata=="TOOLTIP","preview visible over setup")
check(not C.focus.whisper:IsShown(),"sample cannot whisper")
check(#C.session.order==0 and sounds==0,"preview no live effects")
C.focus.scripts.OnUpdate(C.focus,0.1)
local viewRight=C.focus.view.point[2]+C.focus.view.width
local dismissLeft=C.db.width-14-C.focus.dismiss.width
check(viewRight<=dismissLeft,"minimum-width actions do not overlap")
C.DismissFocus(); check(not C.focus:IsShown(),"preview dismissed")
C.db.servicesEnabled=true
C.HandleEvent("CHAT_MSG_CHANNEL","WTB Arcanite xmute","Buyer-Other","", "Trade",nil,nil,nil,nil,"Trade",nil,44)
check(#C.session.order==1 and C.session.current,"live buyer handled")
local t=C.session.threads["buyer-other"]; C.OpenWhisper("Buyer-Other","Hey! Still need help?")
check(drafts==1 and t.status=="New","draft stays New")
C.HandleEvent("CHAT_MSG_WHISPER_INFORM","Hello","Buyer-Other","",nil,nil,nil,nil,nil,nil,nil,45)
check(t.status=="Replied","real outgoing event marks Replied")
C.HandleEvent("CHAT_MSG_WHISPER","Thanks","Buyer-Other","",nil,nil,nil,nil,nil,nil,nil,46)
check(#t.messages==2,"reply joins thread")
C.ToggleInbox("buyer-other"); check(C.inbox:IsShown(),"open selected conversation")
-- Reproduce the real Inbox > Settings click: only one main view may draw.
local function click(parent,caption)
    for _,widget in ipairs(all) do
        if widget.parent==parent and widget.label and widget.label:GetText()==caption then
            widget.scripts.OnClick(widget); return
        end
    end
    error("Missing button: "..caption)
end
C.inboxFilter="New"
click(C.inbox,"Settings")
check(C.settings:IsShown() and not C.inbox:IsShown() and not C.wizard:IsShown(),"settings replaces inbox rather than drawing over it")
click(C.settings,"Inbox")
check(C.inbox:IsShown() and not C.settings:IsShown() and not C.wizard:IsShown(),"settings Inbox button restores one clean view")
check(C.selected=="buyer-other" and C.inboxFilter=="New","settings roundtrip retains conversation and filter")
click(C.inbox,"Setup")
check(C.wizard:IsShown() and not C.inbox:IsShown() and C.setupPage==1,"visible inbox Setup button starts walkthrough")
C.OpenSettings(); click(C.settings,"Setup")
check(C.wizard:IsShown() and not C.settings:IsShown(),"visible settings header Setup button starts walkthrough")
C.inboxFilter="All"
C.ShowSetup(1)
check(C.wizard:IsShown() and not C.inbox:IsShown() and not C.settings:IsShown(),"setup replaces other main views")
SlashCmdList.CONVERSE("settings")
check(C.settings:IsShown() and not C.inbox:IsShown() and not C.wizard:IsShown(),"settings command leaves setup cleanly")
C.minimap.scripts.OnClick(C.minimap,"LeftButton")
check(C.inbox:IsShown() and not C.settings:IsShown() and not C.wizard:IsShown(),"minimap inbox replaces settings")
C.HandleEvent("CHAT_MSG_CHANNEL","WTB Arcanite xmute","Buyer-Other","", "Trade",nil,nil,nil,nil,"Trade",nil,44)
check(#C.session.order==1,"event duplicate no extra person")
local before=#C.session.order; C.OpenSettings("Test & Help")
for _,b in ipairs(C.settings.body.pools.button) do if b.label:GetText()=="Classify sample" then b.scripts.OnClick(b) end end
check(#C.session.order==before and sounds==0,"tester creates no live side effects")
check(not C.db.threads and not C.db.queue and not C.db.messages,"saved prefs do not contain session history")
C.ShowSetup(4); C.wizard.next.scripts.OnClick(); check(C.db.setupComplete and not C.wizard:IsShown() and C.inbox:IsShown(),"finish setup saves completion and opens inbox")
SlashCmdList.CONVERSE("setup"); check(C.wizard:IsShown() and C.setupPage==1,"setup replay command")
C.OpenSettings("Attention"); local input=C.settings.body.pools.edit[1]; input:SetText("Nickname"); input:SetFocus(); C.settings:Hide(); check(C.db.nameAliases=="Nickname","closing settings commits focused edits")
C.OpenSettings("Appearance"); local editStart
C.OpenSettings("Services"); local title=C.settings.body.pools.text[3]; local field=C.settings.body.pools.edit[1]
check(field.point[3]<title.point[3],"field lays out beneath its title")
-- A fresh addon instance simulates reload during combat.
local D={}; ConverseDB=nil
function InCombatLockdown() return true end
assert(loadfile("Core.lua"))("Converse",D); assert(loadfile("UI.lua"))("Converse",D); assert(loadfile("Runtime.lua"))("Converse",D)
D.HandleEvent("ADDON_LOADED","Converse"); check(D.pendingSetup and not D.wizard:IsShown(),"first run in combat defers walkthrough")
D.HandleEvent("PLAYER_ENTERING_WORLD"); check(D.pendingSetup and not D.wizard:IsShown(),"entering world during combat keeps setup deferred")
function InCombatLockdown() return false end
D.HandleEvent("PLAYER_REGEN_ENABLED"); check(not D.pendingSetup and D.wizard:IsShown(),"walkthrough appears after combat")
-- Incomplete progress survives reload; explicit skip/completion is respected.
D.ShowSetup(3); local saved=D.db
local E={}; ConverseDB=saved
assert(loadfile("Core.lua"))("Converse",E); assert(loadfile("UI.lua"))("Converse",E); assert(loadfile("Runtime.lua"))("Converse",E)
E.HandleEvent("ADDON_LOADED","Converse"); E.HandleEvent("PLAYER_ENTERING_WORLD")
check(E.wizard:IsShown() and E.setupPage==3,"reload resumes saved unfinished step")
click(E.wizard,"Skip setup")
local F={}; ConverseDB=E.db
assert(loadfile("Core.lua"))("Converse",F); assert(loadfile("UI.lua"))("Converse",F); assert(loadfile("Runtime.lua"))("Converse",F)
F.HandleEvent("ADDON_LOADED","Converse"); F.HandleEvent("PLAYER_ENTERING_WORLD")
check(not F.wizard:IsShown() and not F.pendingSetup,"explicit skip prevents repeated first-run prompts")
print("PASS: "..n.." mocked UI/runtime checks (not in-game observation)")

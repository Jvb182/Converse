-- Offline WoW surface mock. Validates wiring and state, never proves rendered/live behavior.
local n,now=0,100
local function check(v,s) assert(v,s); n=n+1 end
local all={}; local methods={}
local function obj(kind,parent,name)
    local f=setmetatable({kind=kind,parent=parent,name=name,scripts={},shown=true,width=400,height=30,text="",events={}}, {__index=methods})
    all[#all+1]=f; if name then _G[name]=f end; return f
end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:GetScript(k) return self.scripts[k] end
function methods:RegisterEvent(e) check(not self.events[e],"duplicate event registration "..e); self.events[e]=true end
function methods:IsEventRegistered(e) return self.events[e] or false end
function methods:CreateFontString() return obj("FontString",self) end
function methods:CreateTexture() return obj("Texture",self) end
function methods:GetThumbTexture() return obj("Texture",self) end
function methods:SetVertexColor(...) self.vertex={...} end
function methods:SetPoint(...) self.point={...} end
function methods:ClearAllPoints() self.point=nil end
function methods:SetSize(w,h)
    local changed=self.width~=w or self.height~=h; self.width=w;self.height=h
    if changed and self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,w,h) end
end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetCenter() return self.centerX or 960,self.centerY or 540 end
function methods:GetEffectiveScale() return 1 end
function methods:GetParent() return self.parent end
function methods:SetText(t) self.text=t; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self,false) end end
function methods:SetEnabled(value) self.enabled=value end
function methods:Insert(value) self:SetText(self.text..value) end
function methods:GetText() return self.text end
function methods:SetFont(path,size,flags) self.fontPath=path; self.fontSize=size; self.fontFlags=flags end
function methods:SetSpacing(value) self.spacing=value end
function methods:SetScale(value) self.scale=value end
function methods:SetTextColor(...) self.color={...} end
function methods:GetStringHeight()
    local lines=0; local perLine=math.max(1,math.floor(self.width/((self.fontSize or 14)*0.55)))
    for line in (self.text.."\n"):gmatch("(.-)\n") do lines=lines+math.max(1,math.ceil(#line/perLine)) end
    return lines*(self.fontSize or 14)+math.max(0,lines-1)*(self.spacing or 0)
end
function methods:GetStringWidth() return math.min(self.width,#self.text*(self.fontSize or 14)*0.55) end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:Show() self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:IsMouseOver() return false end
function methods:HasFocus() return self.focus end
function methods:ClearFocus() if self.focus then self.focus=false; if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end end end
function methods:SetFocus() self.focus=true end
function methods:SetVerticalScroll(v) self.scroll=v end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:SetMinMaxValues(low,high) self.low=low; self.high=high end
function methods:SetValue(value)
    self.value=math.max(self.low or 0,math.min(self.high or value,value))
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,self.value) end
end
function methods:SetFrameStrata(v) self.strata=v end
function methods:SetAlpha(v) self.alpha=v end
function methods:SetBackdropColor(...) self.background={...} end
for _,name in ipairs({"SetBackdrop","SetBackdropBorderColor","SetJustifyH","SetJustifyV","SetHighlightTexture","SetMovable","SetClampedToScreen","EnableMouse","RegisterForDrag","StartMoving","StopMovingOrSizing","SetScrollChild","EnableMouseWheel","SetAutoFocus","SetFontObject","SetMaxLetters","SetMultiLine","SetTexture","SetFrameLevel","SetIgnoreParentAlpha","RegisterForClicks","SetOwner","AddLine","SetValueStep","SetOrientation","SetThumbTexture","SetResizable","SetResizeBounds","StartSizing","SetTexCoord"}) do methods[name]=function() end end
function CreateFrame(kind,name,parent) return obj(kind,parent,name) end
function methods:StartMoving() self.moving=true end
function methods:StartSizing(direction) self.sizing=direction end
function methods:StopMovingOrSizing() self.moving=nil; self.sizing=nil end
function methods:SetTexCoord(...) self.coords={...} end
function methods:SetResizeBounds(...) self.resizeBounds={...} end
UIParent=obj("Frame"); Minimap=obj("Frame"); GameTooltip=obj("Frame"); DEFAULT_CHAT_FRAME={AddMessage=function() end}
STANDARD_TEXT_FONT="Fonts\\FRIZQT__.TTF"; UISpecialFrames={}; SlashCmdList={}
function GetTime() return now end
function time() return now end
function UnitName() return "Warlock" end
function GetNormalizedRealmName() return "Home" end
function InCombatLockdown() return false end
local cursorX,cursorY=960,540
function GetCursorPosition() return cursorX,cursorY end
local drafts,sounds=0,0
local sends={}
ChatFrameUtil={OpenChat=function() drafts=drafts+1; error("Converse must keep its composer inside its own UI") end}
C_ChatInfo={SendChatMessage=function(message,kind,language,target) sends[#sends+1]={message=message,target=target,kind=kind} end}
C_BattleNet={SendWhisper=function(target,message) sends[#sends+1]={message=message,target=target,kind="BN_WHISPER"} end}
C_BattleNet.GetAccountInfoByID=function(id) return {battleTag="Example#"..id} end
function SendChatMessage() error("Legacy API should not be selected when modern API exists") end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function PlaySound() sounds=sounds+1 end
local function loadAddon(namespace)
    for _,file in ipairs({"Core.lua","Professions.lua","Shapes.lua","Theme.lua","Appearance.lua","Composer.lua","Conversations.lua","History.lua","UI.lua","Runtime.lua"}) do assert(loadfile(file))("Converse",namespace) end
end
local C={}; loadAddon(C)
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
check(drafts==0 and t.status=="New" and C.inbox.reply.editor:GetText()=="Hey! Still need help?","owned composer opens editable draft while status stays New")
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
-- Battle.net is a separate event transport, with multi-word display names.
ChatFrameUtil.SendBNetTell=function() error("Native Battle.net composer must not open") end
ChatFrameUtil.GetLastTellTarget=function() return "Private Name", "BN_WHISPER" end
check(C.eventFrame:IsEventRegistered("CHAT_MSG_BN_WHISPER") and C.eventFrame:IsEventRegistered("CHAT_MSG_BN_WHISPER_INFORM"),"both Battle.net events subscribed")
C.eventFrame.scripts.OnEvent(C.eventFrame,"CHAT_MSG_BN_WHISPER","Hello there","Friend Example","",nil,nil,nil,nil,nil,nil,nil,901,nil,12345,false)
local bn=C.session.threads["btag:example#12345"]
check(bn and bn.sender=="Friend Example" and bn.transport=="bnet","raw BN event captures full display name without realm suffix")
check(bn.status=="New" and C.receivedCounts.CHAT_MSG_BN_WHISPER==1,"raw BN event recorded and counted")
C.OpenWhisper(bn.sender,"An editable draft",bn)
check(C.inbox.reply.editor.boundKey==bn.key and C.inbox.reply.editor:GetText()=="An editable draft" and C.inbox.reply.editor:HasFocus(),"Battle.net reply focuses the owned account-bound composer")
check(bn.status=="New","opening native BN composer does not mark replied")
C.eventFrame.scripts.OnEvent(C.eventFrame,"CHAT_MSG_BN_WHISPER_INFORM","My reply","Friend Example","",nil,nil,nil,nil,nil,nil,nil,902,nil,12345,false)
check(bn.status=="Replied" and #bn.messages==2,"raw outgoing BN event joins same account thread")
local diagnosticLines={}; DEFAULT_CHAT_FRAME.AddMessage=function(_,line) diagnosticLines[#diagnosticLines+1]=line end
SlashCmdList.CONVERSE("diagnostics")
local diagnosticText=table.concat(diagnosticLines,"\n")
check(diagnosticText:find("BN_WHISPER",1,true) and diagnosticText:find("listening, received 1",1,true),"built-in diagnostics show live transport subscriptions and counts")
check(not diagnosticText:find("Friend Example",1,true) and not diagnosticText:find("Private Name",1,true) and not diagnosticText:find("Hello there",1,true),"diagnostics omit sender names and message text")
check(not C.db.receivedCounts and not C.db.eventErrors,"transport diagnostics remain session-only")
-- Only an explicit editor send dispatches. Incoming messages never retarget it.
local editor=C.inbox.reply.editor
editor:SetText("Draft for Battle.net")
C.OpenWhisper(t.sender,"",t)
editor:SetText("Draft for character")
C.HandleEvent("CHAT_MSG_BN_WHISPER","Another incoming message","Friend Example","",nil,nil,nil,nil,nil,nil,nil,903,nil,12345,false)
check(editor.boundKey==t.key and editor:GetText()=="Draft for character","incoming other-thread message cannot retarget or replace editor")
C.OpenSettings("Appearance"); C.ToggleInbox(t.key)
check(editor:GetText()=="Draft for character" and t.draft=="Draft for character","settings roundtrip retains draft")
C.OpenWhisper(bn.sender,"",bn)
check(editor:GetText()=="Draft for Battle.net","switching threads restores each exact draft")
local sendCount=#sends
editor.scripts.OnEnterPressed(editor)
check(#sends==sendCount+1 and sends[#sends].target==12345 and sends[#sends].kind=="BN_WHISPER","Enter sends through exact Battle.net account API")
check(bn.pendingReply and editor:GetText()=="Draft for Battle.net" and not C.inbox.reply.send.enabled,"pending send retains draft and disables duplicate Send")
C.SendCurrentReply(); check(#sends==sendCount+1,"repeated Send while pending does not duplicate")
editor:SetText("My next draft")
C.HandleEvent("CHAT_MSG_BN_WHISPER_INFORM","Draft for Battle.net","Friend Example","",nil,nil,nil,nil,nil,nil,nil,904,nil,12345,false)
check(not bn.pendingReply and editor:GetText()=="My next draft","acknowledgement preserves newer text typed while pending")
C.SendCurrentReply()
C.HandleEvent("CHAT_MSG_BN_WHISPER_INFORM","My next draft","Friend Example","",nil,nil,nil,nil,nil,nil,nil,905,nil,12345,false)
check(editor:GetText()=="" and bn.status=="Replied","acknowledged unchanged draft clears and real outgoing state is Replied")
C.OpenWhisper(t.sender,"",t); editor:SetText("Exact realm reply"); C.inbox.reply.send.scripts.OnClick()
check(sends[#sends].target=="Buyer-Other" and sends[#sends].kind=="WHISPER","Send button routes character reply with realm intact")
C.HandleEvent("CHAT_MSG_WHISPER_INFORM","Exact realm reply","Buyer-Other","",nil,nil,nil,nil,nil,nil,nil,906)
check(editor:GetText()=="","character outgoing echo clears acknowledged editor")
function IsShiftKeyDown() return true end
editor:SetText("One line"); local beforeShift=#sends; editor.scripts.OnEnterPressed(editor)
check(editor:GetText()=="One line\n" and #sends==beforeShift,"Shift+Enter adds a line without dispatch")
function IsShiftKeyDown() return false end
C.OpenWhisper(bn.sender,"",bn); editor:SetText("Offline draft"); C.SendCurrentReply()
C.HandleEvent("CHAT_MSG_BN_WHISPER_PLAYER_OFFLINE","","Friend Example","",nil,nil,nil,nil,nil,nil,nil,907,nil,12345,false)
check(not bn.pendingReply and editor:GetText()=="Offline draft" and bn.replyError:find("offline",1,true),"offline event retains draft and shows recipient-scoped failure")
check(drafts==0 and not C.db.drafts and not C.db.pendingReply,"whole conversation stays in own UI with session-only drafts")
C.ToggleInbox(t.key)
for i=1,12 do C.HandleEvent("CHAT_MSG_WHISPER",string.rep("Words ",35)..i,"Buyer-Other","",nil,nil,nil,nil,nil,nil,nil,1000+i) end
local transcript=C.inbox.detail
transcript.scrollbar:SetValue(0)
C.HandleEvent("CHAT_MSG_WHISPER","Latest message while reading older ones","Buyer-Other","",nil,nil,nil,nil,nil,nil,nil,1100)
check(transcript.scroller:GetVerticalScroll()==0,"incoming message preserves position when reading older messages")
transcript.scrollbar:SetValue(math.max(0,transcript:GetHeight()-transcript.viewHeight))
C.HandleEvent("CHAT_MSG_WHISPER","Latest message at bottom","Buyer-Other","",nil,nil,nil,nil,nil,nil,nil,1101)
check(transcript.scroller:GetVerticalScroll()==math.max(0,transcript:GetHeight()-transcript.viewHeight),"conversation follows latest messages when already at bottom")
local before=#C.session.order; local beforeSampleSends=#sends; C.OpenSettings("Test & Help")
click(C.settings.body,"Advanced: test a specific message")
click(C.settings.body,"Check what Converse would do")
check(#C.session.order==before and sounds==0,"tester creates no live side effects")
local beforeQueue=#C.session.queue; local beforeStatus=t.status
C.ShowSetup(4); click(C.wizard.body,"Show me a sample whisper")
check(C.demoState and C.demoState.outcome:find("Focus card",1,true),"guided sample explains card and conversation")
check(C.preview and C.preview.sender=="Example-Realm","guided sample shows labeled preview")
check(#C.session.order==before and #C.session.queue==beforeQueue and t.status==beforeStatus and sounds==0 and #sends==beforeSampleSends,"guided demo does not mutate live history queue or status or send chat")
check(not C.wizard.body.pools.edit or not C.wizard.body.pools.edit[1]:IsShown(),"guided demo does not expose technical tester fields")
check(not C.db.threads and not C.db.queue and not C.db.messages,"saved prefs do not contain session history")
C.ShowSetup(4); C.wizard.next.scripts.OnClick(); check(C.db.setupComplete and not C.wizard:IsShown() and C.inbox:IsShown(),"finish setup saves completion and opens inbox")
SlashCmdList.CONVERSE("setup"); check(C.wizard:IsShown() and C.setupPage==1,"setup replay command")
C.OpenSettings("Attention"); local input=C.settings.body.pools.edit[1]; input:SetText("Nickname"); input:SetFocus(); C.settings:Hide(); check(C.db.nameAliases=="Nickname","closing settings commits focused edits")
C.OpenSettings("Appearance"); local editStart
C.OpenSettings("Services"); local title
for _,candidate in ipairs(C.settings.body.pools.text) do if candidate:GetText()=="Offer name" then title=candidate end end
local field=C.settings.body.pools.edit[1]
check(field.point[3]<title.point[3],"field lays out beneath its title")
C.OpenSettings("Services"); click(C.settings.body,"+ Add a profession, recipe, or custom offer"); click(C.settings.body,"Add: Blacksmithing")
local offer=C.db.services[#C.db.services]
check(offer.profession=="Blacksmithing" and offer.professionWide,"profession template adds a configurable broad offer")
check(offer.id~="blacksmithing","added offer has its own saved identity")
click(C.settings.body,"Find: People hiring my service")
check(offer.matchMode=="goods","offer mode control switches to finished-goods buyers")
C.OpenSettings("Appearance")
click(C.settings.body,"Theme: Charcoal")
check(C.choiceMenu:IsShown() and C.db.theme=="Charcoal","theme menu shows direct choices without cycling")
check(#C.choiceMenu.items==25 and C.choiceMenu:GetHeight()<=314,"all themes use a bounded menu")
C.choiceMenu.scroller.scripts.OnMouseWheel(C.choiceMenu.scroller,-1)
check(C.choiceMenu.scroller:GetVerticalScroll()>0,"theme choices scroll with mouse wheel")
C.choiceMenu.bar:SetValue(C.choiceMenu.maxScroll)
check(C.choiceMenu.scroller:GetVerticalScroll()==C.choiceMenu.maxScroll,"last theme is reachable by scrollbar")
click(C.choiceMenu.content,"Midnight")
check(C.db.theme=="Midnight" and C.layoutDirty,"theme control applies immediately and schedules layout")
C.settings.scripts.OnUpdate(C.settings,0)
check(not C.layoutDirty and C.settings.background[3]==C.Themes.Midnight.panel[3],"layout refresh retains selected full palette")
click(C.settings.body,"Font family: Friz Quadrata")
for i,name in ipairs(C.FontNames) do check(C.choiceMenu.items[i].label.fontPath==C.Fonts[name],"font name previews its own typeface: "..name) end
C.ApplyAppearance()
check(C.choiceMenu.items[3].label.fontPath==C.Fonts.Morpheus,"font samples keep own typeface after theme repaint")
click(C.choiceMenu.content,"Arial Narrow")
C.settings.scripts.OnUpdate(C.settings,0)
check(C.settings.body.pools.button[1].label.fontPath==C.Fonts["Arial Narrow"],"font control updates existing settings widgets")
-- Appearance must affect actual UI widgets, not just preference values.
C.db.theme="Light"; C.db.fontFace="Arial Narrow"; C.db.baseFontSize=18; C.db.focusFontSize=20; C.db.fontSize=22; C.ApplyAppearance()
C.Preview(); C.RefreshInbox(); C.OpenSettings("Appearance")
check(C.focus.original.fontPath==C.Fonts["Arial Narrow"] and C.focus.original.fontSize==20,"card renders selected font and card size")
check(C.inbox.background[1]>0.9 and C.focus.original.color[1]<0.2,"light theme updates panels and readable text")
check(C.settings.body.pools.button[1].label.fontSize==18,"settings controls use chosen interface text size")
check(C.focus:GetHeight()>212,"large card typography reflows its frame")
for _,action in ipairs({C.focus.whisper,C.focus.view,C.focus.dismiss}) do
    check(action:GetHeight()>=action.label:GetStringHeight()+12,"large-font card actions fit their labels")
end
C.db.theme="Charcoal"; C.db.baseFontSize=13; C.ApplyAppearance()
-- Layout presets must change structure, with safe previews and measured bounds.
local realCount=#C.session.order; local realDraft=t.draft; local realSends=#sends
C.db.width=300; C.db.baseFontSize=18; C.db.smallFontSize=16; C.db.focusFontSize=20; C.ApplyAppearance()
local popupHeights={}
for _,style in ipairs(C.PopupStyles) do
    C.db.popupStyle=style; C.Preview(); popupHeights[style]=C.focus:GetHeight()
    check(C.focus.view.point[2]+C.focus.view.width<=C.db.width-14-C.focus.dismiss.width,"popup actions fit at minimum width: "..style)
    if style=="Spotlight" then check(-C.focus.head.point[3]>=-C.focus.sender.point[3]+C.focus.sender:GetStringHeight(),"Spotlight headline follows sender height") end
end
check(popupHeights.Minimal<popupHeights.Glass and popupHeights.Glass<popupHeights.Spotlight,"popup presets produce genuinely different layouts")
check(C.focus.icon.parent==C.focus.avatar,"service icon shares avatar frame layer")
for _,style in ipairs(C.PanelStyles) do
    C.db.panelStyle=style; C.ApplyAppearance(); C.PreviewChatPanel()
    local outgoing=C.inbox.detail.pools.message[2]
    check(style=="Messenger" and outgoing.point[2]>0 or style=="Clean rows" and outgoing.point[2]==0,"panel preset changes message alignment: "..style)
    local person=C.inbox.people.pools.person[1]
    check(person.name.point[2]+person.name.width<=person.width-8-person.badge.width,"people name leaves unread badge room at large font")
    check(-person.meta.point[3]>=-person.snippet.point[3]+person.snippet:GetHeight(),"people row metadata does not overlap snippet")
end
check(C.panelPreview and not C.inbox.reply.send.enabled and not C.SendCurrentReply(),"full-panel sample cannot send")
check(#C.session.order==realCount and t.draft==realDraft and #sends==realSends and not ConverseHistoryDB.threads["sample:avery"],"style previews do not alter real history drafts or dispatch")
click(C.inbox,"My chats"); check(not C.panelPreview,"preview has a direct return to live chats")
-- The style studio stays beside the controls and never borrows live state.
local stylePrefs=C.Copy(C.db); local styleSelected=C.selected; local styleDraft=t.draft
local styleCount=#C.session.order; local styleQueue=#C.session.queue; local styleSends=#sends; local stylePreview=C.preview
C.OpenSettings("Appearance")
local studio=C.settings.studio; local revision=studio.revision
check(studio:IsShown() and not C.settings.guide:IsShown(),"appearance opens persistent live samples automatically")
check(studio.card~=C.focus and studio.messages~=C.inbox.detail,"studio uses independent preview widgets")
check(studio.card.sender:GetText()=="Avery" and studio.messages.used.message==2,"both previews populated without clicking a test action")
local function selectStyle(title,value)
    local found
    for _,b in ipairs(C.settings.body.pools.button) do if b:IsShown() and b.label:GetText():find(title..": ",1,true)==1 then found=b; break end end
    assert(found,"style control "..title); found.scripts.OnClick()
    for _,option in ipairs(C.choiceMenu.items) do
        if option:IsShown() and (option.label:GetText()==value or option.label:GetText()=="• "..value) then option.scripts.OnClick(); return end
    end
    error("Missing direct choice "..value)
end
selectStyle("Notification popup","Minimal")
check(studio.revision>revision and not studio.card.avatar:IsShown(),"popup choice redraws sample immediately")
check(C.settings:IsShown() and not C.choiceMenu:IsShown(),"style selection keeps settings open and closes its menu")
selectStyle("Full chat panel","Messenger"); selectStyle("Full chat panel","Clean rows")
check(studio.messages.pools.message[1].rule:IsShown(),"chat layout choice redraws real message renderer immediately")
selectStyle("Theme","Light")
check(studio.card.background[1]==C.Palette().panel[1],"live popup adopts selected theme")
local slider
for _,control in ipairs(C.settings.body.pools.step) do
    if control.caption:GetText():find("Conversation messages:",1,true)==1 then slider=control.slider end
end
assert(slider,"message size slider exists"); slider:SetValue(19)
check(C.db.fontSize==19 and studio.messages.pools.message[1].message.fontSize==19,"dragging size slider redraws chat before any reflow tick")
check(C.settings:IsShown() and studio:IsShown(),"live slider never closes the style studio")
local scroll=120; C.settings.body.scrollbar:SetValue(scroll)
C.settings.scripts.OnUpdate(C.settings,0)
check(C.settings.body.scroller:GetVerticalScroll()==scroll,"style reflow retains control scroll")
local oldPicker=ColorPickerFrame
ColorPickerFrame={SetupColorPickerAndShow=function(self,info) self.info=info end,GetColorRGB=function() return 0.12,0.14,0.16 end}
C.CustomizeThemeColors(); local oldBackground=C.Copy(C.db.customBackground)
check(C.OpenAppearanceColor("customBackground"),"studio supports native live color picker")
ColorPickerFrame.info.swatchFunc()
check(studio.card.background[1]==0.12,"native color swatch updates embedded popup immediately")
ColorPickerFrame.info.cancelFunc()
check(studio.card.background[1]==oldBackground[1],"cancel restores preview color immediately")
ColorPickerFrame=oldPicker
C.UseThemeColors(); ColorPickerFrame={SetupColorPickerAndShow=function(self,info) self.info=info end,GetColorRGB=function() return 0.64,0,0.66 end}
local themeBefore=C.db.theme; local draftBeforePicker=t.draft
check(C.OpenAppearanceColor("customBackground") and C.db.useCustomColors,"choosing a color directly activates overrides from theme mode")
ColorPickerFrame.info.swatchFunc()
check(C.Palette().panel[1]==0.64 and studio.card.background[1]==0.64,"direct color pick changes palette and live preview")
ColorPickerFrame.info.cancelFunc()
check(not C.db.useCustomColors and C.db.theme==themeBefore and t.draft==draftBeforePicker,"cancel direct color pick restores theme mode without changing drafts")
ColorPickerFrame=oldPicker
click(C.settings.body,"Apply warm gold look")
check(C.db.useCustomColors and C.db.customAccent[1]==1 and studio.card.background[1]==C.Palette().card[1] and C.settings:IsShown(),"warm gold preset updates preview without leaving studio")
C.db.baseFontSize=18; C.db.smallFontSize=16; C.db.focusFontSize=20; C.db.lineSpacing=10; C.db.width=520; C.ApplyAppearance()
check(studio.card:GetWidth()*studio.card.scale<=studio.cardHost:GetWidth()-24+0.001,"widest sample remains inside preview rail")
check(studio.card:GetHeight()*studio.card.scale<=studio.cardHost:GetHeight()-24+0.001,"large text popup remains inside preview stage")
check(-studio.cardHost.point[3]+studio.cardHost:GetHeight()<=380,"popup stage stays above chat preview heading")
check(studio.messages:GetHeight()>=studio.messages.viewHeight,"large text chat stays in scrollable viewport")
click(C.settings.body,"−  Typography")
check(C.styleSections.Typography==false,"style groups collapse independently")
click(C.settings.body,"+  Typography")
check(C.styleSections.Typography==true,"style groups expand again")
studio.card.dismiss.scripts.OnClick()
check(C.preview==stylePreview and C.selected==styleSelected and t.draft==styleDraft,"embedded actions cannot dismiss a live alert or alter selection and draft")
check(#C.session.order==styleCount and #C.session.queue==styleQueue and #sends==styleSends,"style edits neither create history nor enqueue or send messages")
C.PreviewChatPanel(true)
check(C.settings:IsShown() and C.inbox:IsShown() and C.panelPreview,"full-size sample can stay open alongside settings")
check(not C.SendCurrentReply() and #sends==styleSends,"full-size studio sample cannot send")
C.db.fontSize=21; C.ApplyAppearance()
check(C.inbox.detail.pools.message[1].message.fontSize==21,"full-size sample follows appearance edits too")
C.OpenSettings("Attention")
check(not studio:IsShown() and C.settings.guide:IsShown(),"other settings show contextual guidance instead of studio samples")
C.OpenSettings("Appearance")
C.db.chatShape="Rounded"; C.db.panelStyle="Messenger"; C.db.notificationAlpha=.45; C.db.chatAlpha=.55; C.db.messageOpacity=.35; C.db.composerOpacity=.25
C.ApplyAppearance(); C.Preview()
check(C.inbox.alpha==.55 and studio.chatRoot.alpha==.55,"whole chat transparency matches full and embedded previews")
C.focus.scripts.OnUpdate(C.focus,.1)
check(C.focus.alpha==.45 and studio.card.alpha==.45,"notification transparency survives live timer updates")
C.settings:Hide(); C.db.pauseHover=false; C.focusElapsed=C.db.duration-.5; C.focus.scripts.OnUpdate(C.focus,0)
check(math.abs(C.focus.alpha-.225)<.00001,"notification fade multiplies configured opacity")
C.OpenSettings("Appearance"); C.focus.scripts.OnUpdate(C.focus,0)
check(C.focus.alpha==.45,"editing preview restores configured opacity without becoming opaque")
local beforeOpacity=C.db.opacity; C.db.opacity=0; C.ApplyAppearance(); C.Preview()
check(C.focus.shadow.background[4]==0,"transparent notification background also removes its shadow")
C.db.opacity=beforeOpacity; C.ApplyAppearance()
check(studio.messages.pools.message[1].shapeParts.fill[1].vertex[4]==.35,"rounded message fill obeys background opacity")
check(studio.reply.shapeParts.fill[1].vertex[4]==.25,"rounded composer fill obeys background opacity")
for _,shape in ipairs({"Square","Soft corners","Rounded","Pill bubbles"}) do
    C.db.chatShape=shape; C.ApplyAppearance()
    check(C.Preferences(C.Copy(C.db)).chatShape==shape,"chat shape survives preference reload: "..shape)
    check((C.inbox.shapeRadius>0)==(shape~="Square"),"chat panel uses selected native shape: "..shape)
end
check(studio.messages.pools.message[1].shapeName=="Capsule" and studio.messages.pools.message[1].meta.point[2]==32,"pill bubbles inset text from curved ends")
C.db.chatShape="Rounded"; C.ApplyAppearance()
C.db.messageOpacity=0; C.ApplyAppearance()
check(studio.messages.pools.message[1].shapeParts.fill[1].vertex[4]==0,"message background supports fully transparent fill")
for _,shape in ipairs({"Square","Soft corners","Rounded","Capsule"}) do
    C.db.popupShape=shape
    for _,layout in ipairs(C.PopupStyles) do
        C.db.popupStyle=layout; C.Preview()
        check((C.focus.shapeRadius>0)==(shape~="Square"),"native shape is rendered: "..shape.." / "..layout)
        check(C.focus.dismiss:GetHeight()>=C.focus.dismiss.label:GetStringHeight()+14,"shape changes preserve action text height: "..shape.." / "..layout)
        if shape=="Capsule" then check(C.focus.original.point[2]>=32 and C.focus.dismiss.point[2]==32,"capsule content stays inset from curved ends") end
    end
end
C.db.popupShape="Square"; C.Preview()
check(not C.focus.shapeParts.fill[1]:IsShown(),"switching back to square hides rounded textures")
C.db.popupShape="Rounded"; C.Preview()
local scaleBefore=C.db.scale; C.db.locked=false
C.focus.resizeGrip.scripts.OnMouseDown(C.focus.resizeGrip,"LeftButton"); cursorX=cursorX+60
C.focus.scripts.OnUpdate(C.focus,20)
check(C.db.scale>scaleBefore and C.preview and C.focus:IsShown(),"corner resize changes notification size without sample expiry")
cursorX=100000; C.focus.scripts.OnUpdate(C.focus,.1); check(C.db.scale==1.6,"notification resize clamps maximum scale")
cursorX=-100000; C.focus.scripts.OnUpdate(C.focus,.1); check(C.db.scale==.65,"notification resize clamps minimum scale")
C.focus.resizeGrip.scripts.OnMouseUp(); cursorX,cursorY=960,540
check(not C.notificationResize,"releasing corner ends notification resize")
click(C.settings.body,"Large notification")
check(C.db.width==460 and C.db.scale==1.2 and studio.card:GetWidth()==460,"notification size preset updates sample immediately")
C.Preview(); C.focus.scripts.OnUpdate(C.focus,C.db.duration+5)
check(C.preview and C.focus:IsShown(),"floating sample stays available while editing appearance")
check(#sends==styleSends and t.draft==styleDraft,"shape opacity and resize previews cannot send or edit live drafts")
C.panelPreview=nil; C.db=stylePrefs; C.session.db=C.db; C.ApplyAppearance()
C.db.panelStyle="Messenger"; C.db.popupStyle="Glass"; C.db.baseFontSize=13; C.db.smallFontSize=11; C.db.focusFontSize=14; C.ApplyAppearance()
C.ToggleInbox(t.key); C.RefreshComposer()
for _,surface in ipairs({C.inbox.reply.inputBackground,C.inbox.reply.scroll}) do
    C.inbox.reply.editor:ClearFocus(); surface.scripts.OnMouseDown(surface,"LeftButton")
    check(C.inbox.reply.editor:HasFocus(),"whole reply input surface focuses bound editor")
end
C.inbox.reply.editor:ClearFocus(); C.panelPreview=true
C.inbox.reply.inputBackground.scripts.OnMouseDown(C.inbox.reply.inputBackground,"LeftButton")
check(not C.inbox.reply.editor:HasFocus(),"sample input surface never focuses live editor")
C.panelPreview=nil
local draftBeforeResize=t.draft; local sendsBeforeResize=#sends
C.inbox.dragHeader.scripts.OnDragStart()
check(C.inbox.moving,"header starts native window drag")
C.inbox.centerX=1100; C.inbox.centerY=600; C.inbox.dragHeader.scripts.OnDragStop()
check(not C.inbox.moving and C.db.inboxX==140 and C.db.inboxY==60,"header drag stores position")
C.inbox.resizeGrip.scripts.OnMouseDown(C.inbox.resizeGrip,"LeftButton")
check(C.inbox.sizing=="BOTTOMRIGHT","resize grip starts native corner resize")
check(C.inbox.resizeBounds[1]==760 and C.inbox.resizeBounds[4]==1000,"native resize has usable minimum and maximum dimensions")
C.inbox:SetSize(1024,760)
check(C.inbox.detail.width==1024-352 and C.inbox.people.viewHeight==584,"resize reflows transcript width and people viewport")
check(C.inbox.reply:GetWidth()==698 and C.inbox.reply.editor:GetWidth()==658,"resize reflows entire composer input")
C.inbox.resizeGrip.scripts.OnMouseUp()
check(C.db.inboxWidth==1024 and C.db.inboxHeight==760 and not C.inbox.sizing,"resize stores dimensions on release")
check(t.draft==draftBeforeResize and #sends==sendsBeforeResize,"moving resizing and focusing do not send or alter draft")
C.db.smallFontSize=16; C.db.lineSpacing=10; C.ApplyAppearance(); C.inbox:SetSize(760,560)
t.replyError="This Battle.net contact could not be matched in your current friend list. Your draft is kept; wait for their next message or try again when they are available."
C.RefreshComposer()
local composer=C.inbox.reply
check(composer:GetHeight()>172,"wrapped send errors expand composer")
check(-composer.point[3]+120+composer.status:GetStringHeight()<=C.inbox:GetHeight()-34,"wrapped send error stays above window footer")
check(C.inbox.detail.viewHeight>0,"expanded error leaves a usable transcript viewport")
t.replyError=nil; C.db.smallFontSize=11; C.db.lineSpacing=3; C.ApplyAppearance(); C.RefreshComposer(); C.inbox:SetSize(1024,760)
C.inbox:Hide()
C.db.inboxLimit=20; C.db.messageLimit=10
for i=1,45 do C.HandleEvent("CHAT_MSG_WHISPER","Saved conversation "..i,"Archive"..i.."-Home","",nil,nil,nil,nil,nil,nil,nil,3000+i) end
for i=1,35 do C.HandleEvent("CHAT_MSG_WHISPER","Saved older message "..i,"Archive1-Home","",nil,nil,nil,nil,nil,nil,nil,4000+i) end
local archived=C.session.threads["archive1-home"]
check(#C.session.order>20 and #archived.messages==36,"persistent archive ignores visible page-size pruning")
C.ToggleInbox(archived.key)
check(C.inbox.people.used.person<=20 and C.inbox.detail.used.message<=10,"history pages bound UI rendering only")
C.db.messageLimit=100; C.followReply=true; C.RefreshInbox()
C.inbox.detail.scrollbar:SetValue(math.max(0,C.inbox.detail:GetHeight()-C.inbox.detail.viewHeight))
C.inbox:SetSize(1024,560)
check(C.inbox.detail.scroller:GetVerticalScroll()==math.max(0,C.inbox.detail:GetHeight()-C.inbox.detail.viewHeight),"shrinking window keeps latest messages at bottom")
C.inbox:SetSize(1024,760); C.db.messageLimit=10; C.RefreshInbox()
C.inbox.people.scrollbar:SetValue(150)
check(C.inbox.people.scroller:GetVerticalScroll()==150,"people list regression starts scrolled")
local refreshInbox=C.RefreshInbox; local refreshCount=0
C.RefreshInbox=function(...) refreshCount=refreshCount+1; return refreshInbox(...) end
local servicesEnabled=C.db.servicesEnabled; C.db.servicesEnabled=false
C.HandleEvent("CHAT_MSG_CHANNEL","WTS unrelated goods","Unrelated-Home","Trade",nil,nil,nil,nil,"Trade",nil,9000)
check(refreshCount==0 and C.inbox.people.scroller:GetVerticalScroll()==150,"ignored public chat does not rebuild or reset people list")
C.HandleEvent("CHAT_MSG_WHISPER","Scroll regression incoming","Archive2-Home","",nil,nil,nil,nil,nil,nil,nil,9001)
check(refreshCount==1 and C.inbox.people.scroller:GetVerticalScroll()==150,"accepted whisper preserves people list scroll")
C.HandleEvent("CHAT_MSG_WHISPER","Scroll regression incoming","Archive2-Home","",nil,nil,nil,nil,nil,nil,nil,9001)
check(refreshCount==1 and C.inbox.people.scroller:GetVerticalScroll()==150,"duplicate event does not rebuild or reset people list")
C.RefreshInbox=refreshInbox; C.db.servicesEnabled=servicesEnabled
click(C.inbox.detail,"Older messages")
local oldPage=C.messagePages[archived.key]
C.inbox:SetSize(1024,560)
check(C.messagePages[archived.key]==oldPage,"resizing preserves explicit older-message page")
C.inbox:SetSize(1024,760)
C.inbox.detail.scrollbar:SetValue(math.max(0,C.inbox.detail:GetHeight()-C.inbox.detail.viewHeight))
C.HandleEvent("CHAT_MSG_WHISPER","While reading older messages","Archive2-Home","",nil,nil,nil,nil,nil,nil,nil,5000)
check(C.messagePages[archived.key]==oldPage,"other incoming chat cannot jump an older message page")
C.HandleEvent("CHAT_MSG_WHISPER","New message in this archive","Archive1-Home","",nil,nil,nil,nil,nil,nil,nil,5001)
check(C.messagePages[archived.key]==oldPage,"same-thread incoming chat preserves older page")
C.OpenWhisper(archived.sender,"",archived); C.inbox.reply.editor:SetText("Draft that must survive reload")
C.HandleEvent("PLAYER_LOGOUT")
local retainedPrefs=C.Copy(C.db); local retainedHistory=C.Copy(ConverseHistoryDB)
-- A fresh addon instance simulates reload during combat.
local D={}; ConverseDB=nil; ConverseHistoryDB=nil
function InCombatLockdown() return true end
loadAddon(D)
D.HandleEvent("ADDON_LOADED","Converse"); check(D.pendingSetup and not D.wizard:IsShown(),"first run in combat defers walkthrough")
D.HandleEvent("PLAYER_ENTERING_WORLD"); check(D.pendingSetup and not D.wizard:IsShown(),"entering world during combat keeps setup deferred")
function InCombatLockdown() return false end
D.HandleEvent("PLAYER_REGEN_ENABLED"); check(not D.pendingSetup and D.wizard:IsShown(),"walkthrough appears after combat")
-- Incomplete progress survives reload; explicit skip/completion is respected.
D.ShowSetup(3); local saved=D.db
local E={}; ConverseDB=saved
loadAddon(E)
E.HandleEvent("ADDON_LOADED","Converse"); E.HandleEvent("PLAYER_ENTERING_WORLD")
check(E.wizard:IsShown() and E.setupPage==3,"reload resumes saved unfinished step")
click(E.wizard,"Skip setup")
local F={}; ConverseDB=E.db
loadAddon(F)
F.HandleEvent("ADDON_LOADED","Converse"); F.HandleEvent("PLAYER_ENTERING_WORLD")
check(not F.wizard:IsShown() and not F.pendingSetup,"explicit skip prevents repeated first-run prompts")
-- Restore a real archive through Runtime's actual lifecycle, then clear it.
local G={}; ConverseDB=retainedPrefs; ConverseHistoryDB=retainedHistory; loadAddon(G)
G.HandleEvent("ADDON_LOADED","Converse"); G.HandleEvent("PLAYER_ENTERING_WORLD")
check(G.session.threads[archived.key].draft=="Draft that must survive reload","runtime reload restores exact per-thread draft")
check(G.inbox:GetWidth()==1024 and G.inbox:GetHeight()==760,"reload restores resized chat window")
check(G.inbox.point[4]==140 and G.inbox.point[5]==60,"reload restores dragged window position")
check(#G.session.threads[archived.key].messages==37 and #G.session.order==#retainedHistory.order,"runtime reload restores complete paged history")
check(not G.session.current and #G.session.queue==0,"restored history does not replay old notifications")
local restoredBN=G.session.threads[bn.key]
check(restoredBN and restoredBN.routeNeedsConfirmation,"restored Battle.net routes require fresh identity resolution")
G.OpenSettings("Conversations"); click(G.settings.body,"Reset chat window position and size")
check(G.inbox:GetWidth()==900 and G.inbox:GetHeight()==660 and G.db.inboxX==0 and G.db.inboxY==0,"window layout can be reset from settings")
check(G.session.threads[archived.key].draft=="Draft that must survive reload","window reset keeps saved drafts")
G.ToggleInbox(archived.key); local chatsBefore=#G.session.order
click(G.inbox,"Archive")
check(G.session.threads[archived.key].archived and G.selected==nil,"archive toolbar moves selected chat out of main inbox")
G.inbox.filter.scripts.OnClick(); click(G.inbox.filterMenu,"Archived")
check(G.inboxFilter=="Archived" and G.inbox.people.used.person==1,"archived view is directly selectable and lists archived chat")
G.inbox.people.pools.person[1].scripts.OnClick()
check(G.inbox.reply.editor:GetText()=="Draft that must survive reload","opening archived chat keeps its exact draft")
click(G.inbox,"Restore")
check(not G.session.threads[archived.key].archived and G.inboxFilter=="All","restore toolbar returns chat to main inbox")
click(G.inbox,"Delete")
check(G.deleteChatKey==archived.key and G.session.threads[archived.key],"delete toolbar requests confirmation before removing data")
click(G.inbox.detail,"Cancel delete")
check(G.session.threads[archived.key] and not G.deleteChatKey,"cancel delete keeps chat")
click(G.inbox,"Delete"); click(G.inbox.detail,"Delete chat and draft")
check(not G.session.threads[archived.key] and not G.session.historyStore.threads[archived.key] and #G.session.order==chatsBefore-1,"confirmed delete removes only chosen chat")
check(G.inbox.reply.editor:GetText()=="" and not G.inbox.reply.editor.boundKey,"delete clears composer binding and draft text")
G.PreviewChatPanel(true); local countBeforePreview=#G.session.order
G.inbox.archivePeer.scripts.OnClick(); G.inbox.deletePeer.scripts.OnClick()
check(not G.inbox.archivePeer:IsShown() and not G.inbox.deletePeer:IsShown() and #G.session.order==countBeforePreview,"sample preview cannot archive or delete live chats")
G.ToggleInbox()
G.OpenSettings("Conversations"); click(G.settings.body,"Clear history")
check(#G.session.order>0,"clear history asks before deleting")
click(G.settings.body,"Cancel"); check(#G.session.order>0,"cancel keeps saved conversations")
G.OpenSettings("Conversations"); click(G.settings.body,"Clear history"); click(G.settings.body,"Delete conversations and drafts")
check(#G.session.order==0 and next(ConverseHistoryDB.threads)==nil and G.inbox.reply.editor:GetText()=="","confirmed clear wipes saved/live history and editor drafts")
check(#G.db.services==#retainedPrefs.services and G.db.theme==retainedPrefs.theme,"clear preserves services and appearance")
G.HandleEvent("PLAYER_LOGOUT")
local H={}; loadAddon(H); H.HandleEvent("ADDON_LOADED","Converse")
check(#H.session.order==0,"cleared archive stays empty after next reload")
-- Exercise the six conversation improvements through the actual UI/runtime.
local J={}; ConverseDB={setupComplete=true,messageLimit=10}; ConverseHistoryDB=nil; loadAddon(J); J.HandleEvent("ADDON_LOADED","Converse")
local line=20000
local function receive(kind,body,sender,channel)
    line=line+1; J.HandleEvent(kind,body,sender,"",nil,nil,nil,nil,nil,channel,nil,line)
end
receive("CHAT_MSG_WHISPER","First hello","Natural-Home")
local natural=J.session.threads["natural-home"]
J.DismissFocus(); check(natural.unread==1 and natural.status=="New","hiding alert does not mark chat read or dismissed")
J.ToggleInbox(natural.key); check(natural.unread==0,"opening chat from notification marks visible latest messages read")
receive("CHAT_MSG_WHISPER","Visible live message","Natural-Home")
check(natural.unread==0 and not J.session.current,"selected latest conversation reads live incoming without redundant popup")
J.inbox.reply.editor:ClearFocus(); J.inbox.search:SetFocus()
receive("CHAT_MSG_WHISPER","Other conversation","Other-Home")
check(J.inbox.search:HasFocus() and not J.inbox.reply.editor:HasFocus(),"incoming message never steals search focus")
J.SelectChat("other-home",true)
check(J.inbox.reply.editor:HasFocus() and not J.inbox.search:HasFocus(),"explicit chat selection focuses composer consistently")
receive("CHAT_MSG_WHISPER_INFORM","Replied","Other-Home"); J.inbox:Hide(); receive("CHAT_MSG_WHISPER","Needs another reply","Other-Home")
check(J.session.threads["other-home"].status=="New" and J.session.threads["other-home"].unread==1,"new message resets replied workflow while hidden")
J.ToggleInbox("other-home"); UIParent:Hide(); receive("CHAT_MSG_WHISPER","While UI hidden","Other-Home")
check(J.session.threads["other-home"].unread==1,"hidden UI ancestor never marks incoming messages read")
UIParent:Show(); J.inbox.scripts.OnUpdate(J.inbox,.6)
check(J.session.threads["other-home"].unread==0,"reshown UI renders dirty transcript before marking latest read")
J.inbox:Hide()
for i=1,36 do receive("CHAT_MSG_WHISPER",i==1 and "Need health potion" or i==22 and "Another health potion" or "History line "..i,"Natural-Home") end
J.ToggleInbox(natural.key); J.messagePages[natural.key]=1; J.manualMessagePage=true; J.RefreshInbox()
J.inbox.detail.scrollbar:SetValue(50); local readingScroll=J.inbox.detail.scroller:GetVerticalScroll()
J.SelectChat("other-home",true); receive("CHAT_MSG_WHISPER","New below while away","Natural-Home"); J.SelectChat(natural.key,true)
check(J.messagePages[natural.key]==1 and J.inbox.detail.scroller:GetVerticalScroll()==readingScroll,"switching conversations restores older page and scroll")
check(natural.unread>0 and J.inbox.jumpLatest:IsShown(),"older reading position keeps unread state and visible catch-up control")
J.inbox.reply.editor:ClearFocus(); J.inbox.search:SetFocus(); receive("CHAT_MSG_WHISPER","More below","Natural-Home")
check(J.messagePages[natural.key]==1 and J.inbox.search:HasFocus() and not J.inbox.reply.editor:HasFocus(),"incoming preserves old reading page and keyboard focus")
J.JumpToLatest()
check(J.messagePages[natural.key]==math.ceil(#natural.messages/10) and natural.unread==0 and not J.inbox.jumpLatest:IsShown(),"jump latest catches up and clears unread only after display")
J.inbox.scope.scripts.OnClick(); click(J.inbox.scopeMenu,"Messages")
check(J.searchScope=="Messages","message search mode directly controls search scope")
J.ArchiveChat(J.session,natural.key,true); J.inbox.search:SetText("health potion")
J.SelectChat("other-home",false)
check(J.inbox.people.used.person==nil,"normal search excludes archived conversations by default")
J.inbox.searchArchived.scripts.OnClick()
check(J.inbox.people.used.person==1 and J.inbox.people.pools.person[1].snippet:GetText():find("Match:",1,true),"message search includes archived chats on request with matching snippet")
J.inbox.people.pools.person[1].scripts.OnClick()
check(J.messagePages[natural.key]==1 and J.inbox.detail.pools.message[3].message:GetText()=="Need health potion","search result opens the page containing the exact historical message")
local firstMatchPage=J.messagePages[natural.key]; click(J.inbox.detail,"Next matching message")
check(J.messagePages[natural.key]>firstMatchPage,"next search match navigates to its actual message page")
J.JumpToLatest(); J.SelectChat("other-home",false); J.inbox.search.scripts.OnEnterPressed()
check(J.selected==natural.key and J.messagePages[natural.key]==1 and J.inbox.reply.editor:HasFocus(),"keyboard search result overrides another chat's saved latest-page position")
check(J.inbox.searchHint.parent==J.inbox.searchSurface,"search placeholder is drawn above its search surface")
J.inbox.search:SetText(""); receive("CHAT_MSG_GUILD","Warlock, want an enchant?","Guildmate-Home","Guild")
J.ToggleInbox("guildmate-home")
check(J.inbox.detail.pools.message[1].meta:GetText():find("Guild",1,true) and J.inbox.reply.recipient:GetText():find("Reply privately",1,true),"public mention shows source and private reply intent")
J.inbox.reply.editor:SetText("Yes please"); local sendsBeforePrivate=#sends; J.SendCurrentReply()
check(#sends==sendsBeforePrivate+1 and sends[#sends].kind=="WHISPER" and sends[#sends].target=="Guildmate-Home","reply to public mention uses exact private whisper target")
J.PreviewChatPanel(); J.OpenNewChat(); J.inbox.newChat.recipient.scripts.OnEscapePressed(J.inbox.newChat.recipient)
check(not J.panelPreview and J.inbox.detail.threadKey==J.selected and not J.inbox.reply.editor:GetText():find("Your reply belongs",1,true),"canceling New chat from sample restores real transcript and draft")
J.OpenNewChat(); local newDialog=J.inbox.newChat; local sendsBeforeNew=#sends
newDialog.recipient:SetText("/run invalid"); newDialog.recipient.scripts.OnEnterPressed()
check(newDialog:IsShown() and newDialog.error:GetText()~="","invalid recipient stays in dialog with useful feedback")
newDialog.recipient:SetText("Fresh-Other"); newDialog.recipient.scripts.OnEnterPressed()
check(J.selected=="fresh-other" and J.session.threads[J.selected].status=="Draft" and J.inbox.reply.editor:HasFocus(),"New chat opens empty unsent conversation and focuses composer")
check(#sends==sendsBeforeNew,"starting a chat never sends automatically")
J.inbox.reply.editor:SetText("draft preserved"); J.OpenNewChat(); newDialog.recipient:SetText("Fresh-Other"); J.StartNewChat()
check(J.inbox.reply.editor:GetText()=="draft preserved","starting existing chat preserves its exact draft")
local oldCountFriends,oldGetFriend=BNGetNumFriends,C_BattleNet.GetFriendAccountInfo
local friend={accountName="Verified Friend",battleTag="Verified#1234",bnetAccountID=17}
BNGetNumFriends=function() return 1 end; C_BattleNet.GetFriendAccountInfo=function() return friend end
J.OpenNewChat(); friend.bnetAccountID=33; click(newDialog.contacts,"Verified Friend (Verified#1234)")
check(J.selected=="btag:verified#1234" and J.session.threads[J.selected].bnetAccountID==33,"friend picker revalidates native ID before opening BNet chat")
J.inbox.reply.editor:SetText("safe BN reply"); J.SendCurrentReply()
check(sends[#sends].kind=="BN_WHISPER" and sends[#sends].target==33,"explicit BNet reply resolves current verified native ID")
BNGetNumFriends,C_BattleNet.GetFriendAccountInfo=oldCountFriends,oldGetFriend
J.db.baseFontSize=18; J.db.lineSpacing=10; J.ApplyAppearance()
check(J.inbox.scope.label:GetStringHeight()+7<=J.inbox.scope:GetHeight() and J.inbox.searchArchived.label:GetStringHeight()+7<=J.inbox.searchArchived:GetHeight(),"search toolbar labels fit maximum supported text settings")
J.inbox:Hide(); J.db.servicesEnabled=true
receive("CHAT_MSG_CHANNEL","WTB Arcanite transmute","RequestBuyer-Home","Trade")
for i=1,21 do receive("CHAT_MSG_WHISPER","Unrelated follow-up "..i,"RequestBuyer-Home") end
J.ToggleInbox("requestbuyer-home"); J.SelectChat("other-home",false); J.inbox.search:SetText("Arcanite"); J.inbox.search.scripts.OnEnterPressed()
local requestHeader
for _,item in ipairs(J.inbox.detail.pools.text) do if item:IsShown() and item:GetText():find("Original request",1,true) then requestHeader=item:GetText(); break end end
check(J.selected=="requestbuyer-home" and J.messagePages[J.selected]==1 and J.inbox.detail.scroller:GetVerticalScroll()<=8,"request-only search jumps to its public request despite saved latest position")
check(requestHeader and requestHeader:find("Trade",1,true),"original service request shows captured source channel")
J.inbox:Hide(); J.session.current=nil; J.session.queue={}; J.preview=nil; J.db.popupStyle="Minimal"
receive("CHAT_MSG_GUILD","Warlock, fresh guild mention","PopupGuild-Home","Guild")
check(J.focus.age:GetText():find("Guild",1,true) and not J.focus.footer:IsShown(),"Minimal popup source stays visible without footer")
J.db.popupStyle="Spotlight"; J.db.width=300; J.db.smallFontSize=16; J.db.lineSpacing=10; J.ApplyAppearance(); J.RefreshFocus()
check(-J.focus.avatar.point[3]>=-J.focus.age.point[3]+J.focus.age:GetStringHeight(),"Spotlight source metadata reflows above avatar at large font")
print("PASS: "..n.." mocked UI/runtime checks (not in-game observation)")

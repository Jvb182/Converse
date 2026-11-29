local _, C = ...
local white="Interface\\Buttons\\WHITE8X8"
local colors={teal={0.25,0.85,0.75},gold={1,0.76,0.34},blue={0.35,0.65,1},purple={0.75,0.55,1}}
local function frame(kind,parent,w,h)
    local f=CreateFrame(kind or "Frame",nil,parent,"BackdropTemplate"); f:SetSize(w,h)
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
    f:SetBackdropColor(0.045,0.06,0.08,0.98); f:SetBackdropBorderColor(0.14,0.20,0.24,1)
    if C.StyleFrame then C.StyleFrame(f,kind=="Button" and "button" or "panel") end; return f
end
local function text(parent,s,x,y,w,size)
    local f=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    f:SetPoint("TOPLEFT",x,y); f:SetWidth(w or 400); f:SetJustifyH("LEFT"); f:SetJustifyV("TOP"); f:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size or 14,""); f:SetText(s)
    if C.StyleText then C.StyleText(f,(size or 14)>=20 and "title" or (size or 14)<=12 and "small" or "body") end; return f
end
local function button(parent,s,x,y,w,fn)
    local b=frame("Button",parent,w or 120,28); b:SetPoint("TOPLEFT",x,y)
    b.label=text(b,s,9,-7,(w or 120)-16,12)
    if C.StyleText then C.StyleText(b.label,"button") end
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight"); b:SetScript("OnClick",fn); return b
end
local function movable(f,save)
    f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) if not C.db.locked or self~=C.focus then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing(); if save then local x,y=self:GetCenter(); local px,py=UIParent:GetCenter(); C.db.x=x-px/C.db.scale; C.db.y=y-py/C.db.scale end end)
end
local function applyFocusPosition()
    if not C.focus then return end
    C.focus:SetScale(C.db.scale); C.focus:ClearAllPoints(); C.focus:SetPoint("CENTER",UIParent,"CENTER",C.db.x,C.db.y)
end
function C.ResetPosition() C.db.x=C.defaults.x; C.db.y=C.defaults.y; applyFocusPosition() end
function C.DismissFocus()
    if C.preview then C.preview=nil else if C.session.current then C.Dismiss(C.session,C.session.current.key) end end
    C.focusItem=nil; C.RefreshFocus(); C.RefreshInbox()
end
function C.Preview(sample)
    if type(sample)~="table" or not sample.demo then sample=nil end
    C.preview={key="preview",sender=sample and sample.sender or "Example-Realm",kind=sample and sample.kind or "conversation",text=sample and sample.text or "Hey! Are you free for a quick chat?",reason="Sample only - nothing is sent or added to your inbox",time=GetTime()}; C.focusItem=nil; C.RefreshFocus()
end
local function headline(item)
    if item.key=="preview" then return "SAMPLE PREVIEW - drag to position" end
    if item.kind=="strong" then return "Buyer request: "..(item.service and item.service.name or "service") end
    if item.kind=="warning" then return "Raid warning" end
    if item.kind=="mention" then return "Someone mentioned you" end
    if item.kind=="summary" then return "Catch up after combat" end
    return "A conversation is waiting"
end
function C.RefreshFocus()
    if not C.focus then return end
    local f=C.focus; local item=C.preview or C.session.current
    if not item then f:Hide(); C.focusItem=nil; return end
    if C.focusItem~=item then C.focusItem=item; C.focusElapsed=0 end
    f:SetWidth(C.db.width); f:SetHeight(C.db.showOriginal and 212 or 160); f:SetAlpha(1)
    if C.StyleFrame then C.StyleFrame(f,"card") else f:SetBackdropColor(0.045,0.06,0.08,C.db.opacity) end
    f:SetFrameStrata(C.preview and "TOOLTIP" or "HIGH")
    applyFocusPosition()
    local palette=C.Palette and C.Palette()
    local rgb=item.kind=="warning" and (palette and palette.warning or {1,0.35,0.30}) or item.kind=="strong" and (palette and palette.strong or colors.gold) or palette and palette.accent or colors[C.db.accent] or colors.teal
    f:SetBackdropBorderColor(rgb[1],rgb[2],rgb[3],1)
    f.icon:SetTexture(item.service and item.service.icon or "Interface\\Icons\\INV_Misc_Note_01")
    f.sender:SetText(item.sender); f.sender:SetWidth(C.db.width-100)
    f.age:SetText(math.max(0,math.floor(GetTime()-item.time)).."s ago")
    f.head:SetText(headline(item)); f.head:SetWidth(C.db.width-30)
    f.original:SetWidth(C.db.width-30); f.original:SetText(C.db.showOriginal and item.text or "")
    if C.StyleText then C.StyleText(f.head,"focus"); C.StyleText(f.original,"focus") end
    f.footer:SetShown(C.db.showOriginal)
    f.whisper:SetShown(item.kind~="summary" and not C.preview)
    f.view.label:SetText(C.preview and "Sample only" or "Open inbox")
    -- Reflow the card for the selected fonts instead of clipping large text.
    local y=15+math.max(22,f.sender:GetStringHeight())+6
    f.age:ClearAllPoints(); f.age:SetPoint("TOPLEFT",15,-y); y=y+f.age:GetStringHeight()+10
    f.head:ClearAllPoints(); f.head:SetPoint("TOPLEFT",15,-y)
    local headHeight=math.max(32,f.head:GetStringHeight()); f.head:SetHeight(headHeight); y=y+headHeight+8
    if C.db.showOriginal then
        f.original:ClearAllPoints(); f.original:SetPoint("TOPLEFT",15,-y)
        local bodyHeight=(C.db.focusFontSize or 14)*3+(C.db.lineSpacing or 0)*2
        f.original:SetHeight(bodyHeight); y=y+bodyHeight+8
        f.footer:ClearAllPoints(); f.footer:SetPoint("TOPLEFT",15,-y); f.footer:SetWidth(C.db.width-30); y=y+f.footer:GetStringHeight()+10
    end
    local actionHeight=28
    for _,b in ipairs({f.whisper,f.view,f.dismiss}) do actionHeight=math.max(actionHeight,b.label:GetStringHeight()+14) end
    f.actionsY=-y
    for _,b in ipairs({f.whisper,f.view,f.dismiss}) do b:SetHeight(actionHeight) end
    f.whisper:ClearAllPoints(); f.whisper:SetPoint("TOPLEFT",14,f.actionsY)
    f.view:ClearAllPoints(); f.view:SetPoint("TOPLEFT",98,f.actionsY)
    f.dismiss:ClearAllPoints(); f.dismiss:SetPoint("TOPRIGHT",-14,f.actionsY)
    f:SetHeight(y+actionHeight+12); f:Show()
end
-- Pooled settings widgets keep repeated category changes bounded.
local function canvas(parent,w,h,x,y)
    local sf=CreateFrame("ScrollFrame",nil,parent); sf:SetPoint("TOPLEFT",x,y); sf:SetSize(w,h)
    local body=CreateFrame("Frame",nil,sf); body:SetSize(w-20,h); sf:SetScrollChild(body)
    local bar=CreateFrame("Slider",nil,parent,"BackdropTemplate"); bar:SetPoint("TOPLEFT",x+w-12,y); bar:SetSize(8,h); bar:SetOrientation("VERTICAL"); bar:SetMinMaxValues(0,0); bar:SetValueStep(1)
    bar:SetBackdrop({bgFile=white}); bar:SetBackdropColor(0.10,0.15,0.18,1); bar:SetThumbTexture(white)
    local thumb=bar:GetThumbTexture(); if thumb then thumb:SetSize(8,32); thumb:SetVertexColor(0.25,0.65,0.61) end
    bar:SetScript("OnValueChanged",function(_,v) sf:SetVerticalScroll(v) end)
    sf:EnableMouseWheel(true); sf:SetScript("OnMouseWheel",function(self,d) bar:SetValue(math.max(0,math.min(math.max(0,body:GetHeight()-h),self:GetVerticalScroll()-d*38))) end)
    body.pools={}; body.used={}; body.y=-4; body.width=w-26; body.scroller=sf; body.scrollbar=bar; body.viewHeight=h; return body
end
local function pooled(body,kind,factory)
    body.used[kind]=(body.used[kind] or 0)+1; local i=body.used[kind]; local p=body.pools[kind] or {}; body.pools[kind]=p
    if not p[i] then p[i]=factory() end; p[i]:Show(); return p[i]
end
local function flushEdits(body)
    for kind,pool in pairs(body.pools) do if kind=="edit" or kind=="multi" then for _,w in ipairs(pool) do if w:HasFocus() then w:ClearFocus() end end end end
end
local function clear(body)
    flushEdits(body)
    for _,pool in pairs(body.pools) do for _,w in ipairs(pool) do w:Hide() end end
    body.used={}; body.y=-4; body.scroller:SetVerticalScroll(0)
end
local function label(body,s,small)
    local t=pooled(body,"text",function() return text(body,"",0,0,body.width,14) end)
    t:ClearAllPoints(); t:SetPoint("TOPLEFT",0,body.y); t:SetWidth(body.width-8); t:SetText(s)
    if C.StyleText then C.StyleText(t,small and "small" or "section") else t:SetFont(STANDARD_TEXT_FONT,small and 12 or 16,"") end
    local gap=C.LayoutGap and C.LayoutGap(6,12) or 12
    body.y=body.y-math.max(small and 24 or 28,t:GetStringHeight()+gap); return t
end
local function rowButton(body,s,fn)
    local b=pooled(body,"button",function() return button(body,"",0,0,body.width-10,function() end) end)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,body.y); b:SetWidth(body.width-10); b.label:SetWidth(body.width-28); b.label:SetText(s)
    local height=math.max(28,b.label:GetStringHeight()+14); b:SetHeight(height)
    b:SetScript("OnClick",fn); body.y=body.y-height-(C.LayoutGap and C.LayoutGap(4,8) or 8); return b
end
local function changed()
    C.Reconcile(C.session)
    if C.ApplyAppearance then C.ApplyAppearance() end
    C.RefreshFocus(); C.RefreshInbox(); C.layoutDirty=true
    if C.RefreshMinimap then C.RefreshMinimap() end
end
local function check(body,s,key,obj)
    obj=obj or C.db
    local b=pooled(body,"check",function() local c=CreateFrame("CheckButton",nil,body,"UICheckButtonTemplate"); c:SetSize(26,26); c.caption=text(c,"",32,-5,body.width-44,13); return c end)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,body.y); b.caption:SetText(s); b:SetChecked(obj[key]); b:SetScript("OnClick",function(self) obj[key]=self:GetChecked() and true or false; changed() end)
    body.y=body.y-math.max(28,b.caption:GetStringHeight()+10)-(C.LayoutGap and C.LayoutGap(2,4) or 4)
end
local function edit(body,title,obj,key,multi)
    label(body,title,true)
    local b=pooled(body,multi and "multi" or "edit",function()
        local e=CreateFrame("EditBox",nil,body,"InputBoxTemplate"); e:SetAutoFocus(false); e:SetFontObject("ChatFontNormal"); e:SetMaxLetters(multi and 500 or 200); e:SetMultiLine(multi and true or false); return e
    end)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",6,body.y); b:SetSize(body.width-24,multi and 54 or 28); b:SetText(tostring(obj[key] or ""))
    if C.StyleText then C.StyleText(b,"body") end
    local function save(self) if obj[key]~=self:GetText() then obj[key]=self:GetText(); changed() end end
    b:SetScript("OnEditFocusLost",save); b:SetScript("OnEnterPressed",function(self) save(self); self:ClearFocus() end)
    b:SetScript("OnEscapePressed",function(self) self:SetText(tostring(obj[key] or "")); self:ClearFocus() end)
    body.y=body.y-(multi and 68 or 40); return b
end
local function step(body,title,key,min,max,amount,fmt)
    local box=pooled(body,"step",function()
        local f=CreateFrame("Frame",nil,body); f:SetSize(body.width,32); f.caption=text(f,"",0,-7,body.width-110,13)
        f.minus=button(f,"-",body.width-100,0,38,function() end); f.plus=button(f,"+",body.width-50,0,38,function() end); return f
    end)
    box:ClearAllPoints(); box:SetPoint("TOPLEFT",0,body.y)
    local function update(delta)
        C.db[key]=math.max(min,math.min(max,C.db[key]+delta)); box.caption:SetText(title..": "..string.format(fmt or "%d",C.db[key]))
        if delta~=0 then changed() end
    end
    box.minus:SetScript("OnClick",function() update(-amount) end); box.plus:SetScript("OnClick",function() update(amount) end); update(0)
    local height=math.max(32,box.caption:GetStringHeight()+14); box:SetHeight(height)
    body.y=body.y-height-(C.LayoutGap and C.LayoutGap(4,6) or 6)
end
local function choice(body,title,key,options,obj)
    obj=obj or C.db; local b
    b=rowButton(body,title..": "..tostring(obj[key]),function()
        local nextIndex=1; for i,v in ipairs(options) do if v==obj[key] then nextIndex=i%#options+1 end end
        obj[key]=options[nextIndex]; b.label:SetText(title..": "..tostring(obj[key])); changed()
    end)
end
local function finishBody(body)
    body:SetHeight(math.max(body.viewHeight,-body.y+20)); body.scrollbar:SetMinMaxValues(0,math.max(0,body:GetHeight()-body.viewHeight)); body.scrollbar:SetValue(0)
end
local function appearance(body)
    C.AppearanceSettings(body,{label=label,check=check,step=step,choice=choice,rowButton=rowButton})
end
local function refreshServiceView(body)
    if body==C.wizard.body then C.ShowSetup(3) else C.RenderSettings("Services") end
end
local function serviceTemplates(body)
    rowButton(body,C.showServiceTemplates and "Hide profession templates" or "+ Add a profession, recipe, or custom offer",function()
        C.showServiceTemplates=not C.showServiceTemplates; refreshServiceView(body)
    end)
    if C.showServiceTemplates then
        label(body,"Start with a template, then edit it to fit what you offer.",true)
        for _,entry in ipairs(C.ServiceTemplates) do
            local template=entry
            rowButton(body,"Add: "..template.name,function()
                local service=C.NewService(template.id,C.db.services)
                C.db.services[#C.db.services+1]=service; C.serviceSelected=#C.db.services
                C.showServiceTemplates=false; changed(); refreshServiceView(body)
            end)
        end
    end
end
local function services(body)
    label(body,"Find customers for what you offer")
    label(body,"Any profession, named recipe, enchant, cooldown, or custom offer. Start with a template and customize its terms. Matching is optional; normal conversations work without it.",true)
    check(body,"Find matching requests in chat","servicesEnabled")
    if not C.db.servicesEnabled then label(body,"Matching is off. Configure your offers, then turn on the switch above when you want Converse to look for customers.",true) end
    choice(body,"My availability","availability",{"available","on cooldown","off duty"})
    serviceTemplates(body)
    label(body,"Your offers")
    C.serviceSelected=math.max(1,math.min(#C.db.services,C.serviceSelected or 1))
    for index,entry in ipairs(C.db.services) do
        local selected=index
        rowButton(body,(selected==C.serviceSelected and "> " or "")..entry.name..(entry.enabled and "  [enabled]" or "  [off]"),function()
            C.serviceSelected=selected; C.RenderSettings("Services")
        end)
    end
    local s=C.db.services[C.serviceSelected]
    if not s then label(body,"Add your first offer above.",true); return end
    label(body,"Customize: "..s.name); check(body,"Enable this offer","enabled",s)
    edit(body,"Offer name",s,"name")
    local modes={service="People hiring my service",goods="People buying finished goods",both="Service requests and finished goods"}
    local mode
    mode=rowButton(body,"Find: "..(modes[s.matchMode or "service"] or modes.service),function()
        s.matchMode=(s.matchMode or "service")=="service" and "goods" or s.matchMode=="goods" and "both" or "service"
        changed(); C.RenderSettings("Services")
    end)
    edit(body,"Matching names (profession, recipe or item; separate with commas)",s,"aliases")
    if #C.Parts(s.aliases)==0 then label(body,"Add at least one matching name before this offer can find requests.",true) end
    edit(body,"Service words (craft, enchant, make, portal, cooldown...)",s,"verbs")
    check(body,"Also match requests by profession name alone (e.g. LF tailor)","professionWide",s)
    label(body,"For a specific recipe, turn that off: buying an item should not automatically mean hiring you to craft it. Price checks and uncertain intent stay quiet.",true)
    edit(body,"Your reply draft - editable before you send it",s,"draft",true)
    rowButton(body,"Remove this offer",function()
        table.remove(C.db.services,C.serviceSelected); C.serviceSelected=1; changed(); C.RenderSettings("Services")
    end)
end
local function tester(body)
    label(body,"Try Converse safely")
    label(body,"See how a whisper becomes a card and a conversation. Samples never send messages or add anything to your real inbox.",true)
    rowButton(body,"Try the guided conversation demo",function() C.ShowSetup(4) end)
    rowButton(body,C.showAdvancedTest and "Hide advanced message test" or "Advanced: test a specific message",function()
        C.showAdvancedTest=not C.showAdvancedTest; C.RenderSettings("Test & Help")
    end)
    if not C.showAdvancedTest then return end
    label(body,"Advanced message test")
    label(body,"Paste a message to check your current attention and service rules. This is a safe test, not a message to another player.",true)
    C.testInput=C.testInput or {text="Hey! Got a moment for a quick chat?",sender="Example-Realm",channel="Trade",kind="Whisper"}
    local function sample(kind,line)
        C.testInput.kind=kind; C.testInput.text=line
        if body==C.wizard.body then C.ShowSetup(4) else C.RenderSettings("Test & Help") end
    end
    rowButton(body,"Load sample: direct whisper",function() sample("Whisper","Hey! Got a moment for a quick chat?") end)
    rowButton(body,"Load sample: misspelled buyer request",function() sample("Channel","WTB Arcanite transumution, my mats + tip") end)
    choice(body,"Message type","kind",{"Channel","Whisper","Raid warning","Say","Guild"},C.testInput)
    edit(body,"Original chat text",C.testInput,"text",true); edit(body,"Sender",C.testInput,"sender"); edit(body,"Channel name",C.testInput,"channel")
    local result
    rowButton(body,"Check what Converse would do",function()
        local types={Channel={"CHAT_MSG_CHANNEL","channel"},Whisper={"CHAT_MSG_WHISPER","whisper"},["Raid warning"]={"CHAT_MSG_RAID_WARNING","raid"},Say={"CHAT_MSG_SAY","say"},Guild={"CHAT_MSG_GUILD","guild"}}
        local selected=types[C.testInput.kind] or types.Channel
        local e={event=selected[1],group=selected[2],text=C.testInput.text,sender=C.testInput.sender,channel=C.testInput.channel,combat=C.session.combat}
        local r=C.Classify(e,C.db,C.session.player)
        result:SetText((r.alert and "Would show an alert card" or r.classification=="possible" and "Possible lead: inbox only, no alert" or r.classification~="ignored" and "Saved quietly in your inbox" or "Would leave this in normal chat").."\n"..r.reason..(r.service and "\nOffer: "..r.service.name or ""))
    end)
    result=label(body,"Click Check above to see what would happen.",true); body.y=body.y-50
    rowButton(body,"Preview a conversation card",C.Preview)
    rowButton(body,"Replay setup walkthrough",function() C.settings:Hide(); C.ShowSetup(1) end)
end
function C.RenderSettings(category)
    C.settingCategory=category or C.settingCategory or "Conversations"; local b=C.settings.body; clear(b)
    local palette=C.Palette()
    for cat,tab in pairs(C.settings.tabs) do
        C.StyleFrame(tab,"button")
        if cat==C.settingCategory then tab:SetBackdropBorderColor(palette.accent[1],palette.accent[2],palette.accent[3],1) end
    end
    if C.settingCategory=="Conversations" then
        label(b,"A calmer place to talk")
        label(b,"Converse keeps session conversations separate from normal chat. Only preferences and services survive a reload.",true)
        check(b,"Enable Converse","enabled"); check(b,"Show minimap launcher","minimap")
        check(b,"Send replies with Enter (Shift+Enter for a new line)","enterToSend")
        step(b,"People kept in inbox","inboxLimit",20,200,20); step(b,"Messages per conversation","messageLimit",10,100,10)
        label(b,"Unsent replies are kept if you lower the inbox limit. Send or clear those drafts to free their places.",true)
        label(b,"Inbox keybinding",false); label(b,"Open Game Menu > Key Bindings > Converse to bind the inbox and dismiss actions. No key is assigned automatically.",true)
        rowButton(b,"Replay first-time setup",function() C.settings:Hide(); C.ShowSetup(1) end)
        rowButton(b,"Clear session conversations",function() C.confirmClear=not C.confirmClear; if C.confirmClear then C.RenderSettings("Conversations") end end)
        if C.confirmClear then rowButton(b,"Confirm: clear inbox now",function() C.session=C.NewSession(C.db,C.session.player); C.confirmClear=nil; C.RefreshFocus(); C.RefreshInbox(); C.RenderSettings("Conversations") end) end
    elseif C.settingCategory=="Attention" then
        label(b,"What interrupts you")
        check(b,"Direct whispers","whispers"); check(b,"Character-name mentions","mentions"); check(b,"Raid warnings (highest priority)","raid")
        check(b,"Keep service leads quiet during combat","quietCombat"); check(b,"Play a sound for a new card","sound")
        edit(b,"Additional names / nicknames to notice",C.db,"nameAliases")
        label(b,"Chat types checked for mentions and services")
        for _,key in ipairs({"say","yell","party","raid","guild","officer","instance","channel"}) do check(b,key:sub(1,1):upper()..key:sub(2),key,C.db.channels) end
        edit(b,"Service channel names (comma separated; blank = all)",C.db,"serviceChannels")
        label(b,"Whispers and raid warnings use their own switches. Other channel chat stays in the normal chat frames.",true)
    elseif C.settingCategory=="Services" then services(b)
    elseif C.settingCategory=="Appearance" then appearance(b)
    else tester(b) end
    finishBody(b)
end
-- These are alternative main views, not overlapping dialogs. Hiding the old
-- view also commits focused edits through its OnHide handler.
local function showPanel(panel)
    for _,other in ipairs({C.inbox,C.settings,C.wizard}) do
        if other~=panel and other:IsShown() then other:Hide() end
    end
    panel:Show()
end
function C.OpenSettings(category)
    showPanel(C.settings); C.RenderSettings(category)
end
function C.RefreshComposer()
    local ui=C.inbox and C.inbox.reply
    if not ui then return end
    local thread=C.session.threads[C.selected or ""]
    if not thread then ui.editor:ClearFocus(); ui.editor.boundKey=nil; ui:Hide(); return end
    C.CheckReplyTimeout(thread,GetTime())
    if ui.editor.boundKey~=thread.key then ui.editor:ClearFocus() end
    ui.editor.boundKey=thread.key
    local draft=thread.draft or ""
    if ui.editor:GetText()~=draft then
        ui.binding=true; ui.editor:SetText(draft); ui.binding=nil
    end
    ui.recipient:SetText("Reply to "..thread.sender..(thread.transport=="bnet" and "  (Battle.net)" or ""))
    local top=16+math.max(20,ui.recipient:GetStringHeight())
    ui.scroll:ClearAllPoints(); ui.scroll:SetPoint("TOPLEFT",12,-top); ui.scroll:SetHeight(math.max(44,106-top))
    ui.inputBackground:ClearAllPoints(); ui.inputBackground:SetPoint("TOPLEFT",10,-top+2); ui.inputBackground:SetHeight(ui.scroll:GetHeight()+4)
    C.StyleText(ui.editor,"message")
    local pending=thread.pendingReply~=nil
    ui.send.label:SetText(pending and "Sending..." or "Send")
    local length=#ui.editor:GetText()
    ui.send:SetEnabled(not pending and ui.editor:GetText():find("%S")~=nil and length<=255)
    ui.status:SetText(thread.replyError or (pending and "Waiting for the game's outgoing confirmation..." or length.." / 255  |  "..(C.db.enterToSend and "Enter sends; Shift+Enter adds a line" or "Click Send or press Ctrl+Enter")))
    local p=C.Palette(); local color=thread.replyError and p.warning or p.muted
    ui.status:SetTextColor(color[1],color[2],color[3])
    ui:Show()
end
function C.SendCurrentReply()
    local ui=C.inbox.reply; local thread=C.session.threads[ui.editor.boundKey or ""]
    if not thread or thread.key~=C.selected then return false end
    local text=ui.editor:GetText(); thread.draft=text
    local sent,reason=C.SendReply(thread,text)
    if sent then C.followReply=true end
    if not sent then thread.replyError=reason end
    C.RefreshComposer()
    return sent
end
function C.RefreshInbox()
    if not C.inbox or not C.inbox:IsShown() then return end
    local detail=C.inbox.detail
    local oldScroll=detail.scroller:GetVerticalScroll()
    local previousKey=detail.threadKey
    local following=previousKey~=C.selected or C.followReply or oldScroll>=math.max(0,detail:GetHeight()-detail.viewHeight)-24
    local b=C.inbox.people; clear(b)
    local list={}; for _,key in ipairs(C.session.order) do local t=C.session.threads[key]; if C.inboxFilter=="All" or t.status==C.inboxFilter then list[#list+1]=t end end
    table.sort(list,function(a,b) return a.updated>b.updated end)
    if #list==0 then label(b,"No conversations yet.",true); label(b,"Messages received since this login or reload appear here, including character and Battle.net whispers. Earlier chat is not imported.",true) end
    for _,t in ipairs(list) do
        local key=t.key
        rowButton(b,t.sender..(t.unread>0 and "  ("..t.unread..")" or ""),function() C.selected=key; t.unread=0; C.RefreshInbox() end)
        label(b,t.status.."  |  "..math.max(0,math.floor(GetTime()-t.updated)).."s ago",true)
    end
    finishBody(b)
    local d=C.inbox.detail; clear(d); local t=C.session.threads[C.selected or ""]
    if t then
        label(d,t.sender); label(d,t.status.."  |  "..(t.transport=="bnet" and "Battle.net" or "Character").."  |  Session only",true)
        rowButton(d,"Reply here",function() C.OpenWhisper(t.sender,t.service and t.service.draft or "",t) end)
        rowButton(d,t.status=="Dismissed" and "Reopen conversation" or "Dismiss conversation",function()
            if t.status=="Dismissed" then t.status="New" else C.Dismiss(C.session,t.key) end; C.RefreshInbox(); C.RefreshFocus()
        end)
        local requests={}; for _,request in pairs(t.requests) do requests[#requests+1]=request end
        table.sort(requests,function(a,b) return a.time<b.time end)
        for _,request in ipairs(requests) do
            label(d,"Original request ("..request.count.." seen)")
            local tx=label(d,request.text,true); local p=C.Palette(); tx:SetTextColor(p.strong[1],p.strong[2],p.strong[3])
            if request.latest~=request.text then label(d,"Latest repeat: "..request.latest,true) end
            label(d,request.reason,true)
        end
        for _,m in ipairs(t.messages) do
            label(d,(m.outgoing and "You" or t.sender).."  |  "..math.max(0,math.floor(GetTime()-m.time)).."s ago",true)
            local tx=label(d,m.text,true); local oldHeight=tx:GetStringHeight(); C.StyleText(tx,"message"); d.y=d.y-math.max(0,tx:GetStringHeight()-oldHeight)
        end
    else label(d,"Your conversations, in one place"); label(d,"Select a person to read the conversation and reply below. Your reply stays in Converse until you press Send or Enter.",true) end
    finishBody(d)
    d.threadKey=C.selected; C.followReply=nil
    d.scrollbar:SetValue(following and math.max(0,d:GetHeight()-d.viewHeight) or math.min(oldScroll,math.max(0,d:GetHeight()-d.viewHeight)))
    C.RefreshComposer()
end
function C.OpenWhisper(sender,draft,target)
    local key=target and target.key or target and target.transport=="bnet" and target.bnetAccountID and "bn:"..target.bnetAccountID or C.Identity(sender)
    local thread=C.session.threads[key]
    if not thread then return false end
    if not thread.draft or thread.draft=="" then thread.draft=draft or "" end
    C.selected=key
    if C.inboxFilter~="All" and C.inboxFilter~=thread.status then C.inboxFilter="All"; C.inbox.filter.label:SetText("All") end
    showPanel(C.inbox); C.RefreshInbox()
    C.inbox.reply.editor:SetFocus()
    if C.inbox.reply.editor.SetCursorPosition then C.inbox.reply.editor:SetCursorPosition(#C.inbox.reply.editor:GetText()) end
    return true
end
function C.ToggleInbox(key)
    if not C.db.setupComplete then C.ShowSetup(C.db.setupStep); return end
    if C.inbox:IsShown() and not key then C.inbox:Hide(); return end
    if key then C.selected=key end
    showPanel(C.inbox)
    C.RefreshInbox()
end
function C.RunDemo(kind)
    local event={event="CHAT_MSG_WHISPER",group="whisper",sender="Example-Realm",text="Hey! Got a moment for a quick chat?",channel="Trade",combat=C.session.combat}
    if kind=="mention" then
        event.event="CHAT_MSG_SAY"; event.group="say"; event.text="Hey "..(C.session.player:match("^[^-]+") or "friend")..", are you around?"
    elseif kind=="buyer" then
        for _,s in ipairs(C.db.services) do
            if s.enabled and #C.Parts(s.aliases)>0 then
                event.event="CHAT_MSG_CHANNEL"; event.group="channel"
                event.text="WTB "..C.Parts(s.aliases)[1]..(s.matchMode=="goods" and "" or " "..(C.Parts(s.verbs)[1] or "craft")..", my mats")
                break
            end
        end
        if event.event~="CHAT_MSG_CHANNEL" then
            C.preview=nil; C.RefreshFocus()
            C.demoState={text="Add an offer and its matching names in Services to try a buyer example.",outcome="Whispers and conversations still work without any offers."}; return
        end
    end
    local result=C.Classify(event,C.db,C.session.player)
    local outcome=result.alert and "A real message would show a Focus card like this. Reply opens its conversation and editor inside Converse; Open inbox lets you read the thread." or result.classification~="ignored" and "This would stay in your inbox quietly. Your current attention settings do not show a card for it." or "Your current rules would leave this in normal chat. You can change those rules in Attention."
    C.demoState={text='Example message: "'..event.text..'"',outcome=outcome}
    if result.alert then C.Preview({demo=true,sender=event.sender,text=event.text,kind=result.classification})
    else C.preview=nil; C.RefreshFocus() end
    return result
end
function C.ShowSetup(page)
    C.db.setupStep=math.max(1,math.min(4,tonumber(page) or 1))
    if InCombatLockdown and InCombatLockdown() then C.pendingSetup=true; return end
    C.pendingSetup=nil
    C.setupPage=C.db.setupStep; showPanel(C.wizard); local b=C.wizard.body; clear(b)
    C.wizard.progress:SetText("SETUP  "..C.setupPage.." / 4  -  "..({"Welcome","Your look","Optional offers","Try a conversation"})[C.setupPage])
    if C.setupPage==1 then
        label(b,"Welcome to Converse")
        label(b,"Notice a message. Reply to the person. Keep the conversation together.",true)
        label(b,"A small card brings whispers and mentions into view. Your inbox keeps each person's messages in one place, so you can follow up without reading every line of chat.",true)
        check(b,"Notify me about direct whispers","whispers"); check(b,"Notify me when my character is mentioned","mentions"); check(b,"Show raid warnings first","raid"); check(b,"Play alert sounds","sound")
        label(b,"Preferences save automatically. Conversation history lasts only for this login session. Your normal chat frames stay available.",true)
    elseif C.setupPage==2 then
        label(b,"Make Converse comfortable to read")
        label(b,"Choose a look, then show the sample card and drag it where you want messages to appear. Everything here is a preview; nothing is sent.",true)
        choice(b,"Theme","theme",C.ThemeNames); choice(b,"Font","fontFace",C.FontNames)
        step(b,"Interface text size","baseFontSize",11,18,1)
        step(b,"Card text size","focusFontSize",11,20,1)
        rowButton(b,"Show sample card - drag to position",function() C.Preview() end)
        rowButton(b,"Reset card position",C.ResetPosition)
        label(b,"More controls are in Appearance: separate message sizes, colors, outlines, spacing, window scale, and card timing.",true)
    elseif C.setupPage==3 then
        label(b,"Want help finding customers?")
        label(b,"This is optional. Add any profession or custom offer. Converse can notice requests for crafting, enchants, cooldowns, gathering, or finished goods while you play.",true)
        check(b,"Find customers for my offers","servicesEnabled")
        choice(b,"My availability","availability",{"available","on cooldown","off duty"})
        serviceTemplates(b)
        for _,s in ipairs(C.db.services) do check(b,s.name,"enabled",s) end
        label(b,"Available shows clear requests as cards. On cooldown and Off duty save matches quietly. Edit recipes, matching words, and reply drafts under Services later. Leave matching off to use Converse just for chat.",true)
    else
        label(b,"See what Converse does")
        label(b,"Imagine someone whispers you. Converse brings their message into view; your inbox keeps the conversation together. Try a sample below.",true)
        rowButton(b,"Show me a sample whisper",function() C.RunDemo("whisper"); C.ShowSetup(4) end)
        rowButton(b,"Try someone mentioning my name",function() C.RunDemo("mention"); C.ShowSetup(4) end)
        if C.db.servicesEnabled then rowButton(b,"Try a customer request for my offer",function() C.RunDemo("buyer"); C.ShowSetup(4) end) end
        if C.demoState then label(b,C.demoState.text,true); label(b,C.demoState.outcome,true)
        else label(b,"Click a sample to see whether your current rules would show a card or save it quietly.",true) end
        label(b,"When it is real")
        label(b,"Reply opens the conversation inside Converse. Type below the messages, then press Send or Enter. Character and Battle.net replies both stay here. Dismiss puts only the alert card away.",true)
        label(b,"These are samples. No chat is sent and no real conversation is created. Finish whenever you are ready; you do not have to run a test.",true)
    end
    finishBody(b); C.wizard.back:SetShown(C.setupPage>1); C.wizard.next.label:SetText(C.setupPage==4 and "Open my inbox" or "Next")
end
function C.CreateUI()
    local f=frame("Frame",UIParent,380,212); C.focus=f; f:SetFrameStrata("HIGH"); movable(f,true)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetSize(24,24); f.icon:SetPoint("TOPLEFT",14,-14)
    f.sender=text(f,"",48,-15,260,13); f.age=text(f,"",15,-44,320,11)
    f.head=text(f,"",15,-66,350,14); f.head:SetHeight(36)
    f.original=text(f,"",15,-106,350,14); f.original:SetHeight(42)
    f.footer=text(f,"Full message and history in inbox",15,-150,270,10)
    f.whisper=button(f,"Reply",14,-176,76,function() local item=C.preview or C.session.current; if item and not C.preview then C.OpenWhisper(item.sender,item.service and item.service.draft or "",item) end end)
    f.view=button(f,"Open inbox",98,-176,104,function() if not C.preview and C.session.current then C.ToggleInbox(C.session.current.key) end end)
    f.dismiss=button(f,"Dismiss",210,-176,76,C.DismissFocus)
    local function hover(value) C.focusHovered=value end
    f:SetScript("OnEnter",function() hover(true) end); f:SetScript("OnLeave",function() hover(false) end)
    for _,b in ipairs({f.whisper,f.view,f.dismiss}) do b:SetScript("OnEnter",function() hover(true) end); b:SetScript("OnLeave",function() hover(false) end) end
    f:SetScript("OnUpdate",function(_,elapsed)
        local hovered=C.db.pauseHover and (C.focusHovered or f:IsMouseOver())
        if not hovered then C.focusElapsed=(C.focusElapsed or 0)+elapsed end
        f:SetAlpha(hovered and 1 or math.max(0,math.min(1,C.db.duration-(C.focusElapsed or 0))))
        if (C.focusElapsed or 0)>=C.db.duration then if C.preview then C.preview=nil else C.Advance(C.session) end; C.focusItem=nil; C.RefreshFocus() end
        local item=C.preview or C.session.current; if item then f.age:SetText(math.max(0,math.floor(GetTime()-item.time)).."s ago") end
    end); f:Hide()
    local inbox=frame("Frame",UIParent,820,660); C.inbox=inbox; inbox:SetPoint("CENTER"); inbox:SetFrameStrata("DIALOG"); movable(inbox)
    text(inbox,"Converse",22,-20,220,22); text(inbox,"Conversations stay here for this session.",22,-50,520,12)
    button(inbox,"Setup",490,-18,100,function() C.ShowSetup(1) end)
    button(inbox,"Settings",600,-18,100,function() C.OpenSettings() end); button(inbox,"Close",710,-18,90,function() inbox:Hide() end)
    C.inboxFilter="All"; local filter=button(inbox,"All",22,-79,210,function()
        local options={"All","New","Replied","Dismissed","Possible Leads"}; local idx=1; for i,v in ipairs(options) do if C.inboxFilter==v then idx=i%#options+1 end end; C.inboxFilter=options[idx]; C.inbox.filter.label:SetText(C.inboxFilter); C.RefreshInbox()
    end); inbox.filter=filter
    text(inbox,"Read above. Reply below. Your recipient stays selected.",260,-87,500,12)
    inbox.people=canvas(inbox,224,520,22,-120); inbox.detail=canvas(inbox,530,330,264,-120)
    local reply=frame("Frame",inbox,530,172); inbox.reply=reply; reply:SetPoint("TOPLEFT",264,-470)
    reply.recipient=text(reply,"",12,-10,500,13)
    reply.inputBackground=frame("Frame",reply,506,74); C.StyleFrame(reply.inputBackground,"button"); reply.inputBackground:SetPoint("TOPLEFT",10,-34)
    reply.scroll=CreateFrame("ScrollFrame",nil,reply); reply.scroll:SetPoint("TOPLEFT",12,-36); reply.scroll:SetSize(502,70)
    reply.editor=CreateFrame("EditBox",nil,reply.scroll); reply.editor:SetSize(490,70); reply.editor:SetMultiLine(true); reply.editor:SetAutoFocus(false); reply.editor:SetMaxLetters(1024)
    C.StyleText(reply.editor,"message"); reply.scroll:SetScrollChild(reply.editor)
    reply.editor:SetScript("OnTextChanged",function(self)
        if reply.binding then return end
        local thread=C.session.threads[self.boundKey or ""]
        if thread then thread.draft=self:GetText(); thread.replyError=nil end
        C.RefreshComposer()
    end)
    reply.editor:SetScript("OnCursorChanged",function(_,_,y,_,height)
        local offset=reply.scroll:GetVerticalScroll(); local cursor=-y
        if cursor<offset then reply.scroll:SetVerticalScroll(cursor)
        elseif cursor+height>offset+reply.scroll:GetHeight() then reply.scroll:SetVerticalScroll(cursor+height-reply.scroll:GetHeight()) end
    end)
    reply.editor:SetScript("OnEnterPressed",function(self)
        if (IsShiftKeyDown and IsShiftKeyDown()) or (not C.db.enterToSend and not (IsControlKeyDown and IsControlKeyDown())) then self:Insert("\n")
        else C.SendCurrentReply() end
    end)
    reply.editor:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    reply.send=button(reply,"Send",414,-120,100,C.SendCurrentReply)
    reply.status=text(reply,"",12,-120,390,11); reply:Hide()
    inbox:SetScript("OnHide",function() reply.editor:ClearFocus() end)
    inbox:SetScript("OnUpdate",function(_,elapsed)
        C.replyTick=(C.replyTick or 0)+elapsed
        if C.replyTick<0.5 then return end; C.replyTick=0
        for _,thread in pairs(C.session.threads) do C.CheckReplyTimeout(thread,GetTime()) end
        C.RefreshComposer()
    end)
    inbox:Hide()
    local settings=frame("Frame",UIParent,820,600); C.settings=settings; settings:SetPoint("CENTER"); settings:SetFrameStrata("DIALOG"); movable(settings)
    text(settings,"Converse / Settings",22,-20,550,22); text(settings,"Changes save automatically. Scroll the panel for more options.",22,-52,650,12)
    button(settings,"Setup",490,-18,100,function() C.ShowSetup(1) end)
    button(settings,"Inbox",600,-18,100,function() C.ToggleInbox() end)
    button(settings,"Close",710,-18,90,function() settings:Hide() end)
    settings.tabs={}; for i,cat in ipairs({"Conversations","Attention","Services","Appearance","Test & Help"}) do settings.tabs[cat]=button(settings,cat,20,-92-(i-1)*40,160,function() C.RenderSettings(cat) end) end
    settings.body=canvas(settings,590,470,208,-92); settings:SetScript("OnHide",function() flushEdits(settings.body) end); settings:Hide()
    local wizard=frame("Frame",UIParent,650,620); C.wizard=wizard; wizard:SetPoint("CENTER"); wizard:SetFrameStrata("FULLSCREEN_DIALOG"); movable(wizard)
    wizard.progress=text(wizard,"",22,-22,600,15); wizard.body=canvas(wizard,604,486,22,-62)
    button(wizard,"Skip setup",22,-574,120,function() C.db.setupComplete=true; C.preview=nil; C.RefreshFocus(); wizard:Hide(); C.inbox:Show(); C.RefreshInbox() end)
    wizard.back=button(wizard,"Back",360,-574,100,function() C.ShowSetup(C.setupPage-1) end)
    wizard.next=button(wizard,"Next",474,-574,150,function() if C.setupPage==4 then C.db.setupComplete=true; C.preview=nil; C.RefreshFocus(); wizard:Hide(); C.inbox:Show(); C.RefreshInbox() else C.ShowSetup(C.setupPage+1) end end)
    wizard:SetScript("OnHide",function() flushEdits(wizard.body) end); wizard:Hide()
    local function reflow(self)
        if not C.layoutDirty then return end
        C.layoutDirty=false
        local body=self==settings and settings.body or wizard.body
        local scroll=body.scroller:GetVerticalScroll()
        if self==settings then C.RenderSettings() else C.ShowSetup(C.setupPage) end
        body.scrollbar:SetValue(math.min(scroll,math.max(0,body:GetHeight()-body.viewHeight)))
    end
    settings:SetScript("OnUpdate",reflow); wizard:SetScript("OnUpdate",reflow)
    C.ApplyAppearance()
    -- Escape support requires stable global names even though every frame is owned here.
    _G.ConverseInbox=inbox; _G.ConverseSettings=settings; _G.ConverseSetup=wizard
    for _,name in ipairs({"ConverseInbox","ConverseSettings","ConverseSetup"}) do UISpecialFrames[#UISpecialFrames+1]=name end
end

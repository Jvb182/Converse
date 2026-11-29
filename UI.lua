local _, C = ...
local white="Interface\\Buttons\\WHITE8X8"
local colors={teal={0.25,0.85,0.75},gold={1,0.76,0.34},blue={0.35,0.65,1},purple={0.75,0.55,1}}
local function frame(kind,parent,w,h)
    local f=CreateFrame(kind or "Frame",nil,parent,"BackdropTemplate"); f:SetSize(w,h)
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
    f:SetBackdropColor(0.045,0.06,0.08,0.98); f:SetBackdropBorderColor(0.14,0.20,0.24,1); return f
end
local function text(parent,s,x,y,w,size)
    local f=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    f:SetPoint("TOPLEFT",x,y); f:SetWidth(w or 400); f:SetJustifyH("LEFT"); f:SetJustifyV("TOP"); f:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size or 14,""); f:SetText(s); return f
end
local function button(parent,s,x,y,w,fn)
    local b=frame("Button",parent,w or 120,28); b:SetPoint("TOPLEFT",x,y)
    b.label=text(b,s,9,-7,(w or 120)-16,12)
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
function C.Preview()
    C.preview={key="preview",sender="Example-Realm",kind="conversation",text="Hey! Are you free for a quick chat?",reason="Preview only - drag this card to move it",time=GetTime()}; C.focusItem=nil; C.RefreshFocus()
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
    f:SetWidth(C.db.width); f:SetHeight(C.db.showOriginal and 212 or 160); f:SetAlpha(1); f:SetBackdropColor(0.045,0.06,0.08,C.db.opacity)
    f:SetFrameStrata(C.preview and "TOOLTIP" or "HIGH")
    applyFocusPosition()
    local rgb=item.kind=="warning" and {1,0.35,0.30} or item.kind=="strong" and colors.gold or colors[C.db.accent] or colors.teal
    f:SetBackdropBorderColor(rgb[1],rgb[2],rgb[3],1)
    f.icon:SetTexture(item.service and item.service.icon or "Interface\\Icons\\INV_Misc_Note_01")
    f.sender:SetText(item.sender); f.sender:SetWidth(C.db.width-100)
    f.age:SetText(math.max(0,math.floor(GetTime()-item.time)).."s ago")
    f.head:SetText(headline(item)); f.head:SetWidth(C.db.width-30); f.head:SetFont(STANDARD_TEXT_FONT,C.db.fontSize,"")
    f.original:SetWidth(C.db.width-30); f.original:SetText(C.db.showOriginal and item.text or ""); f.original:SetFont(STANDARD_TEXT_FONT,C.db.fontSize,"")
    f.footer:SetShown(C.db.showOriginal)
    f.whisper:SetShown(item.kind~="summary" and not C.preview)
    f.view.label:SetText(C.preview and "Sample only" or "Open inbox"); f:Show()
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
    t:SetFont(STANDARD_TEXT_FONT,small and 12 or 16,""); t:SetTextColor(small and 0.65 or 0.9,small and 0.73 or 0.97,small and 0.78 or 1)
    body.y=body.y-math.max(small and 26 or 30,t:GetStringHeight()+12); return t
end
local function rowButton(body,s,fn)
    local b=pooled(body,"button",function() return button(body,"",0,0,body.width-10,function() end) end)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,body.y); b:SetWidth(body.width-10); b.label:SetWidth(body.width-28); b.label:SetText(s); b:SetScript("OnClick",fn); body.y=body.y-36; return b
end
local function changed() C.Reconcile(C.session); C.RefreshFocus(); if C.RefreshMinimap then C.RefreshMinimap() end end
local function check(body,s,key,obj)
    obj=obj or C.db
    local b=pooled(body,"check",function() local c=CreateFrame("CheckButton",nil,body,"UICheckButtonTemplate"); c:SetSize(26,26); c.caption=text(c,"",32,-5,body.width-44,13); return c end)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,body.y); b.caption:SetText(s); b:SetChecked(obj[key]); b:SetScript("OnClick",function(self) obj[key]=self:GetChecked() and true or false; changed() end); body.y=body.y-32
end
local function edit(body,title,obj,key,multi)
    label(body,title,true)
    local b=pooled(body,multi and "multi" or "edit",function()
        local e=CreateFrame("EditBox",nil,body,"InputBoxTemplate"); e:SetAutoFocus(false); e:SetFontObject("ChatFontNormal"); e:SetMaxLetters(multi and 500 or 200); e:SetMultiLine(multi and true or false); return e
    end)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",6,body.y); b:SetSize(body.width-24,multi and 54 or 28); b:SetText(tostring(obj[key] or ""))
    local function save(self) obj[key]=self:GetText(); changed() end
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
    local function update(delta) C.db[key]=math.max(min,math.min(max,C.db[key]+delta)); box.caption:SetText(title..": "..string.format(fmt or "%d",C.db[key])); changed() end
    box.minus:SetScript("OnClick",function() update(-amount) end); box.plus:SetScript("OnClick",function() update(amount) end); update(0); body.y=body.y-38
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
    label(body,"Make it feel like your UI")
    label(body,"Preview uses sample text. Drag the preview card; your live inbox stays untouched.",true)
    rowButton(body,"Show draggable sample card",C.Preview)
    check(body,"Lock card position","locked"); check(body,"Show original message on card","showOriginal"); check(body,"Pause card timer while hovered","pauseHover")
    step(body,"Scale","scale",0.65,1.6,0.05,"%.2f"); step(body,"Card width","width",300,520,20)
    step(body,"Message font size","fontSize",11,20,1); step(body,"Opacity","opacity",0.5,1,0.05,"%.2f")
    step(body,"Card duration (seconds)","duration",4,60,2); choice(body,"Conversation accent","accent",{"teal","blue","gold","purple"})
    rowButton(body,"Reset card position",C.ResetPosition)
end
local function services(body)
    label(body,"Services you offer")
    label(body,"Optional matching. Conversations work without this. Comma-separate aliases and request words; changes save when you leave a field.",true)
    check(body,"Match buyer requests","servicesEnabled")
    choice(body,"Availability","availability",{"available","on cooldown","off duty"})
    for index,s in ipairs(C.db.services) do
        label(body,s.name); check(body,"Offer this service","enabled",s)
        edit(body,"Service name",s,"name"); edit(body,"Aliases / item names (comma separated)",s,"aliases")
        edit(body,"Request words (e.g. transmute, xmute, alch)",s,"verbs")
        edit(body,"Editable whisper draft (never sent automatically)",s,"draft",true)
        if s.id~="arcanite" then rowButton(body,"Remove "..s.name,function() table.remove(C.db.services,index); C.RenderSettings("Services") end) end
    end
    rowButton(body,"+ Add another service",function()
        local id="custom"..tostring(time and time() or GetTime()).."_"..(#C.db.services+1)
        C.db.services[#C.db.services+1]={id=id,name="New service",enabled=true,aliases="",verbs="craft,make,need",draft="Hey! Saw your request. Still looking for help?"}; C.RenderSettings("Services")
    end)
end
local function tester(body)
    label(body,"Test a message")
    label(body,"Runs the exact live classification rules. No messages, live leads, sounds, or history are created. Service matching must be enabled to test service alerts.",true)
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
    rowButton(body,"Classify sample",function()
        local types={Channel={"CHAT_MSG_CHANNEL","channel"},Whisper={"CHAT_MSG_WHISPER","whisper"},["Raid warning"]={"CHAT_MSG_RAID_WARNING","raid"},Say={"CHAT_MSG_SAY","say"},Guild={"CHAT_MSG_GUILD","guild"}}
        local selected=types[C.testInput.kind] or types.Channel
        local e={event=selected[1],group=selected[2],text=C.testInput.text,sender=C.testInput.sender,channel=C.testInput.channel,combat=C.session.combat}
        local r=C.Classify(e,C.db,C.session.player)
        result:SetText((r.alert and "ALERT" or r.classification=="possible" and "POSSIBLE LEADS" or r.classification~="ignored" and "INBOX ONLY" or "IGNORED").."\n"..r.reason..(r.service and "\nService: "..r.service.name or ""))
    end)
    result=label(body,"Your result appears here.",true); body.y=body.y-40
    rowButton(body,"Preview a conversation card",C.Preview)
    rowButton(body,"Replay setup walkthrough",function() C.settings:Hide(); C.ShowSetup(1) end)
end
function C.RenderSettings(category)
    C.settingCategory=category or C.settingCategory or "Conversations"; local b=C.settings.body; clear(b)
    for cat,tab in pairs(C.settings.tabs) do if cat==C.settingCategory then tab:SetBackdropColor(0.08,0.24,0.24,1); tab:SetBackdropBorderColor(0.25,0.85,0.75,1) else tab:SetBackdropColor(0.045,0.06,0.08,1); tab:SetBackdropBorderColor(0.14,0.20,0.24,1) end end
    if C.settingCategory=="Conversations" then
        label(b,"A calmer place to talk")
        label(b,"Converse keeps session conversations separate from normal chat. Only preferences and services survive a reload.",true)
        check(b,"Enable Converse","enabled"); check(b,"Show minimap launcher","minimap")
        step(b,"People kept in inbox","inboxLimit",20,200,20); step(b,"Messages per conversation","messageLimit",10,100,10)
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
function C.RefreshInbox()
    if not C.inbox or not C.inbox:IsShown() then return end
    local b=C.inbox.people; clear(b)
    local list={}; for _,key in ipairs(C.session.order) do local t=C.session.threads[key]; if C.inboxFilter=="All" or t.status==C.inboxFilter then list[#list+1]=t end end
    table.sort(list,function(a,b) return a.updated>b.updated end)
    if #list==0 then label(b,"No conversations yet.",true); label(b,"Whispers and mentions appear here. Enable optional services in Settings to find buyer requests.",true) end
    for _,t in ipairs(list) do
        local key=t.key
        rowButton(b,t.sender..(t.unread>0 and "  ("..t.unread..")" or ""),function() C.selected=key; t.unread=0; C.RefreshInbox() end)
        label(b,t.status.."  |  "..math.max(0,math.floor(GetTime()-t.updated)).."s ago",true)
    end
    finishBody(b)
    local d=C.inbox.detail; clear(d); local t=C.session.threads[C.selected or ""]
    if t then
        label(d,t.sender); label(d,t.status.."  |  Session only",true)
        rowButton(d,"Whisper "..t.sender,function() C.OpenWhisper(t.sender,t.service and t.service.draft or "") end)
        rowButton(d,t.status=="Dismissed" and "Reopen conversation" or "Dismiss conversation",function()
            if t.status=="Dismissed" then t.status="New" else C.Dismiss(C.session,t.key) end; C.RefreshInbox(); C.RefreshFocus()
        end)
        local requests={}; for _,request in pairs(t.requests) do requests[#requests+1]=request end
        table.sort(requests,function(a,b) return a.time<b.time end)
        for _,request in ipairs(requests) do
            label(d,"Original request ("..request.count.." seen)")
            local tx=label(d,request.text,true); tx:SetTextColor(1,0.82,0.48)
            if request.latest~=request.text then label(d,"Latest repeat: "..request.latest,true) end
            label(d,request.reason,true)
        end
        for _,m in ipairs(t.messages) do
            label(d,(m.outgoing and "You" or t.sender).."  |  "..math.max(0,math.floor(GetTime()-m.time)).."s ago",true)
            local tx=label(d,m.text,true); local oldHeight=tx:GetStringHeight(); tx:SetFont(STANDARD_TEXT_FONT,C.db.fontSize,""); tx:SetTextColor(0.9,0.94,0.96); d.y=d.y-math.max(0,tx:GetStringHeight()-oldHeight)
        end
    else label(d,"Your conversations, in one place"); label(d,"Select a person to see their request and the messages you exchanged. Whisper opens the game's normal composer; only you send the message.",true) end
    finishBody(d)
end
function C.ToggleInbox(key)
    if not C.db.setupComplete then C.ShowSetup(C.db.setupStep); return end
    if C.inbox:IsShown() and not key then C.inbox:Hide(); return end
    if key then C.selected=key end
    showPanel(C.inbox)
    C.RefreshInbox()
end
function C.ShowSetup(page)
    C.db.setupStep=math.max(1,math.min(4,tonumber(page) or 1))
    if InCombatLockdown and InCombatLockdown() then C.pendingSetup=true; return end
    C.pendingSetup=nil
    C.setupPage=C.db.setupStep; showPanel(C.wizard); local b=C.wizard.body; clear(b)
    C.wizard.progress:SetText("SETUP  "..C.setupPage.." / 4  -  "..({"Welcome","Your space","Optional services","Try it"})[C.setupPage])
    if C.setupPage==1 then
        label(b,"Welcome to Converse")
        label(b,"Keep conversations close without reading all of chat. Your inbox groups messages by person; a single Focus card brings important messages into view.",true); b.y=b.y-16
        check(b,"Notify me about direct whispers","whispers"); check(b,"Notify me when my character is mentioned","mentions"); check(b,"Show raid warnings first","raid"); check(b,"Play alert sounds","sound")
        label(b,"Preferences save automatically. Conversation history lasts only for this login session. Your normal chat frames stay available.",true)
    elseif C.setupPage==2 then appearance(b)
    elseif C.setupPage==3 then
        label(b,"Offer a service? Entirely optional.")
        label(b,"Converse is useful for everyday chat first. Service matching can quietly spot buyers as well.",true)
        check(b,"Find buyer requests for my services","servicesEnabled"); check(b,"Offer Transmute: Arcanite","enabled",C.db.services[1] or {})
        choice(b,"My availability","availability",{"available","on cooldown","off duty"})
        label(b,"Available shows clear buyer requests as cards. On cooldown and Off duty keep matches in the inbox without interrupting. Add services and edit drafts later in Settings.",true)
    else tester(b) end
    finishBody(b); C.wizard.back:SetShown(C.setupPage>1); C.wizard.next.label:SetText(C.setupPage==4 and "Finish setup" or "Next")
end
function C.CreateUI()
    local f=frame("Frame",UIParent,380,212); C.focus=f; f:SetFrameStrata("HIGH"); movable(f,true)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetSize(24,24); f.icon:SetPoint("TOPLEFT",14,-14)
    f.sender=text(f,"",48,-15,260,13); f.age=text(f,"",15,-44,320,11)
    f.head=text(f,"",15,-66,350,14); f.head:SetHeight(36)
    f.original=text(f,"",15,-106,350,14); f.original:SetHeight(42)
    f.footer=text(f,"Full message and history in inbox",15,-150,270,10)
    f.whisper=button(f,"Whisper",14,-176,76,function() local item=C.preview or C.session.current; if item and not C.preview then C.OpenWhisper(item.sender,item.service and item.service.draft or "") end end)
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
        local bottom=C.db.showOriginal and -176 or -124; f.whisper:ClearAllPoints(); f.whisper:SetPoint("TOPLEFT",14,bottom); f.view:ClearAllPoints(); f.view:SetPoint("TOPLEFT",98,bottom); f.dismiss:ClearAllPoints(); f.dismiss:SetPoint("TOPRIGHT",-14,bottom)
    end); f:Hide()
    local inbox=frame("Frame",UIParent,820,560); C.inbox=inbox; inbox:SetPoint("CENTER"); inbox:SetFrameStrata("DIALOG"); movable(inbox)
    text(inbox,"Converse",22,-20,220,22); text(inbox,"Conversations stay here for this session.",22,-50,520,12)
    button(inbox,"Setup",490,-18,100,function() C.ShowSetup(1) end)
    button(inbox,"Settings",600,-18,100,function() C.OpenSettings() end); button(inbox,"Close",710,-18,90,function() inbox:Hide() end)
    C.inboxFilter="All"; local filter=button(inbox,"All",22,-79,210,function()
        local options={"All","New","Replied","Dismissed","Possible Leads"}; local idx=1; for i,v in ipairs(options) do if C.inboxFilter==v then idx=i%#options+1 end end; C.inboxFilter=options[idx]; C.inbox.filter.label:SetText(C.inboxFilter); C.RefreshInbox()
    end); inbox.filter=filter
    text(inbox,"Scroll either panel to read more.",260,-87,500,12)
    inbox.people=canvas(inbox,224,420,22,-120); inbox.detail=canvas(inbox,530,420,264,-120); inbox:Hide()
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
    -- Escape support requires stable global names even though every frame is owned here.
    _G.ConverseInbox=inbox; _G.ConverseSettings=settings; _G.ConverseSetup=wizard
    for _,name in ipairs({"ConverseInbox","ConverseSettings","ConverseSetup"}) do UISpecialFrames[#UISpecialFrames+1]=name end
end

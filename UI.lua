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
    b:SetHighlightTexture(white); C.StyleFrame(b,"flat"); b:SetScript("OnClick",fn); return b
end
local function primary(b)
    C.StyleFrame(b,"primary"); C.StyleText(b.label,"onAccent"); return b
end
local function age(stamp)
    local seconds=math.max(0,C.Now()-(tonumber(stamp) or C.Now()))
    if seconds<60 then return "now" elseif seconds<3600 then return math.floor(seconds/60).."m" elseif seconds<86400 then return math.floor(seconds/3600).."h" else return math.floor(seconds/86400).."d" end
end
local function initials(name)
    return (tostring(name or "?"):match("^[%z\1-\127\194-\244][\128-\191]*") or "?"):upper()
end
local function shadow(f)
    local s=CreateFrame("Frame",nil,f,"BackdropTemplate")
    s:SetPoint("TOPLEFT",-5,-8); s:SetPoint("BOTTOMRIGHT",5,-8)
    if f.GetFrameLevel then s:SetFrameLevel(math.max(0,f:GetFrameLevel()-1)) end
    C.StyleFrame(s,"shadow"); return s
end
local function movable(f,save)
    f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) if not C.db.locked or self~=C.focus then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing(); if save=="inbox" then C.SaveInboxPosition(self) elseif save then local x,y=self:GetCenter(); local px,py=UIParent:GetCenter(); C.db.x=x-px/C.db.scale; C.db.y=y-py/C.db.scale end end)
end
local function applyFocusPosition()
    if not C.focus then return end
    C.focus:SetScale(C.db.scale); C.focus:ClearAllPoints(); C.focus:SetPoint("CENTER",UIParent,"CENTER",C.db.x,C.db.y)
end
function C.ResetPosition() C.db.x=C.defaults.x; C.db.y=C.defaults.y; applyFocusPosition() end
function C.StartNotificationResize()
    local x,y=GetCursorPosition()
    C.notificationResize={x=x,y=y,scale=C.db.scale,left=C.db.x,top=C.db.y,w=C.focus:GetWidth(),h=C.focus:GetHeight()}
end
function C.UpdateNotificationResize()
    local start=C.notificationResize; if not start then return end
    local x,y=GetCursorPosition(); local parentScale=UIParent:GetEffectiveScale()
    local dx=(x-start.x)/(start.w*parentScale); local dy=(start.y-y)/(start.h*parentScale)
    local delta=math.abs(dx)>math.abs(dy) and dx or dy
    C.db.scale=math.max(.65,math.min(1.6,math.floor((start.scale+delta)*100+.5)/100))
    if not C.db.locked then
        C.db.x=(start.left-start.w/2)*start.scale/C.db.scale+start.w/2
        C.db.y=(start.top+start.h/2)*start.scale/C.db.scale-start.h/2
    end
    C.RefreshFocus(); if C.RefreshStylePreview then C.RefreshStylePreview() end
end
function C.StopNotificationResize() C.notificationResize=nil; C.focusElapsed=0 end
function C.DismissFocus()
    if C.preview then C.preview=nil else if C.session.current then C.Dismiss(C.session,C.session.current.key) end end
    C.focusItem=nil; C.RefreshFocus(); C.RefreshInbox()
end
function C.Preview(sample)
    if type(sample)~="table" or not sample.demo then sample=nil end
    C.preview={key="preview",sender=sample and sample.sender or "Example-Realm",kind=sample and sample.kind or "conversation",text=sample and sample.text or "Hey! Are you free for a quick chat?",reason="Sample only - nothing is sent or added to your inbox",time=C.Now()}; C.focusItem=nil; C.RefreshFocus()
end
local function headline(item)
    if item.key=="preview" then return "SAMPLE PREVIEW - drag to position" end
    if item.kind=="strong" then return "Buyer request: "..(item.service and item.service.name or "service") end
    if item.kind=="warning" then return "Raid warning" end
    if item.kind=="mention" then return "Someone mentioned you" end
    if item.kind=="summary" then return "Catch up after combat" end
    return "A conversation is waiting"
end
local function renderCard(f,item,preview,embedded)
    if not item then f:Hide(); if not embedded then C.focusItem=nil end; return end
    if not embedded and C.focusItem~=item then C.focusItem=item; C.focusElapsed=0 end
    f:SetWidth(C.db.width); f:SetHeight(C.db.showOriginal and 212 or 160); f:SetAlpha(C.db.notificationAlpha)
    if C.StyleFrame then C.StyleFrame(f,"card") else f:SetBackdropColor(0.045,0.06,0.08,C.db.opacity) end
    if not embedded then f:SetFrameStrata(preview and "TOOLTIP" or "HIGH"); applyFocusPosition() end
    local palette=C.Palette and C.Palette()
    local rgb=item.kind=="warning" and (palette and palette.warning or {1,0.35,0.30}) or item.kind=="strong" and (palette and palette.strong or colors.gold) or palette and palette.accent or colors[C.db.accent] or colors.teal
    f:SetBackdropBorderColor(rgb[1],rgb[2],rgb[3],1)
    f.icon:SetTexture(item.service and item.service.icon or "Interface\\Icons\\INV_Misc_Note_01")
    f.sender:SetText(item.sender); f.sender:SetWidth(C.db.width-100)
    local style=C.db.popupStyle or "Glass"
    local capsule=C.db.popupShape=="Capsule"; local inset=capsule and 32 or 18
    local category=preview and "STYLE PREVIEW" or item.kind=="strong" and "SERVICE REQUEST" or item.kind=="warning" and "RAID WARNING" or item.kind=="mention" and "MENTION" or item.kind=="summary" and "CATCH UP" or "NEW MESSAGE"
    local context=C.MessageContext and C.MessageContext(item) or "Whisper"
    f.category=category..(context~="Whisper" and " · "..context or "")
    f.age:SetText(f.category.."  ·  "..age(item.time))
    f.head:SetText(embedded and "Sample conversation" or headline(item)); f.head:SetWidth(C.db.width-30)
    f.footer:SetText(embedded and "Live sample · nothing is sent or saved" or C.MessageContext and C.MessageContext(item)~="Whisper" and (C.MessageContext(item).." · Reply privately") or "Full message and history in inbox")
    f.original:SetWidth(C.db.width-30); f.original:SetText(C.db.showOriginal and item.text or "")
    if C.StyleText then C.StyleText(f.head,"focus"); C.StyleText(f.original,"focus") end
    f.footer:SetShown(C.db.showOriginal and style~="Minimal")
    f.whisper:SetShown(item.kind~="summary" and not preview)
    f.view.label:SetText(preview and "Sample only" or "Open inbox")
    f.edge:SetVertexColor(rgb[1],rgb[2],rgb[3],1)
    f.edge:ClearAllPoints()
    if style=="Minimal" then f.edge:SetPoint("TOPLEFT",0,0); f.edge:SetSize(3,1000)
    else f.edge:SetPoint("TOPLEFT",0,0); f.edge:SetSize(C.db.width,2) end
    f.avatar:SetShown(style~="Minimal"); f.avatar.letter:SetText(initials(item.sender))
    f.avatar.letter:ClearAllPoints(); f.avatar.letter:SetPoint("CENTER",f.avatar,"CENTER",0,0); f.avatar.letter:SetWidth(style=="Spotlight" and 48 or 40)
    f.icon:SetShown(style~="Minimal" and item.service~=nil)
    f.avatar.letter:SetShown(item.service==nil)
    local y
    if style=="Spotlight" then
        f.age:ClearAllPoints(); f.age:SetPoint("TOPLEFT",inset,-inset); f.age:SetWidth(C.db.width-2*inset)
        local avatarTop=inset+math.max(30,f.age:GetStringHeight()+12)
        f.avatar:ClearAllPoints(); f.avatar:SetPoint("TOPLEFT",inset,-avatarTop); f.avatar:SetSize(48,48)
        f.sender:ClearAllPoints(); f.sender:SetPoint("TOPLEFT",inset+62,-avatarTop); f.sender:SetWidth(C.db.width-inset-80)
        local headlineY=avatarTop+math.max(22,f.sender:GetStringHeight())+8
        f.head:ClearAllPoints(); f.head:SetPoint("TOPLEFT",inset+62,-headlineY); f.head:SetWidth(C.db.width-inset-80); C.StyleText(f.head,"section"); f.head:Show()
        f.head:SetHeight(math.max(26,f.head:GetStringHeight())); y=math.max(108,headlineY+f.head:GetHeight()+12)
    else
        local x=style=="Minimal" and inset or inset+54
        f.avatar:ClearAllPoints(); f.avatar:SetPoint("TOPLEFT",inset,-inset); f.avatar:SetSize(40,40)
        f.sender:ClearAllPoints(); f.sender:SetPoint("TOPLEFT",x,-inset); f.sender:SetWidth(C.db.width-x-18)
        f.age:ClearAllPoints(); f.age:SetPoint("TOPLEFT",x,-inset-math.max(20,f.sender:GetStringHeight())-4); f.age:SetWidth(C.db.width-x-18)
        y=math.max(style=="Minimal" and 62 or 78,inset+f.sender:GetStringHeight()+f.age:GetStringHeight()+14)
        f.head:SetShown(item.kind=="strong" or item.kind=="warning" or not C.db.showOriginal)
        if f.head:IsShown() then f.head:ClearAllPoints(); f.head:SetPoint("TOPLEFT",inset,-y); f.head:SetWidth(C.db.width-2*inset); f.head:SetHeight(math.max(26,f.head:GetStringHeight())); y=y+f.head:GetHeight()+10 end
    end
    f.icon:ClearAllPoints(); f.icon:SetPoint("CENTER",f.avatar,"CENTER",0,0); f.icon:SetSize(style=="Spotlight" and 32 or 26,style=="Spotlight" and 32 or 26)
    if C.db.showOriginal then
        f.original:ClearAllPoints(); f.original:SetPoint("TOPLEFT",inset,-y); f.original:SetWidth(C.db.width-2*inset)
        local lines=style=="Minimal" and 2 or 3
        local bodyHeight=(C.db.focusFontSize or 14)*lines+(C.db.lineSpacing or 0)*(lines-1)
        f.original:SetHeight(bodyHeight); y=y+bodyHeight+8
        if style~="Minimal" then f.footer:ClearAllPoints(); f.footer:SetPoint("TOPLEFT",inset,-y); f.footer:SetWidth(C.db.width-2*inset); y=y+f.footer:GetStringHeight()+10 end
    end
    if capsule then
        local half=(C.db.width-72)/2
        f.whisper:SetWidth(half); f.whisper.label:SetWidth(half-16); f.view:SetWidth(half); f.view.label:SetWidth(half-16)
        f.dismiss:SetWidth(C.db.width-64); f.dismiss.label:SetWidth(C.db.width-80)
    else
        f.whisper:SetWidth(76); f.whisper.label:SetWidth(60); f.view:SetWidth(104); f.view.label:SetWidth(88); f.dismiss:SetWidth(76); f.dismiss.label:SetWidth(60)
    end
    local actionHeight=28
    for _,b in ipairs({f.whisper,f.view,f.dismiss}) do actionHeight=math.max(actionHeight,b.label:GetStringHeight()+14) end
    f.actionsY=-y
    for _,b in ipairs({f.whisper,f.view,f.dismiss}) do b:SetHeight(actionHeight) end
    f.whisper:ClearAllPoints(); f.whisper:SetPoint("TOPLEFT",14,f.actionsY)
    f.view:ClearAllPoints(); f.view:SetPoint("TOPLEFT",98,f.actionsY)
    f.dismiss:ClearAllPoints(); f.dismiss:SetPoint("TOPRIGHT",-14,f.actionsY)
    if capsule then
        f.whisper:ClearAllPoints(); f.whisper:SetPoint("TOPLEFT",32,-y)
        f.view:ClearAllPoints(); f.view:SetPoint("TOPRIGHT",-32,-y)
        f.dismiss:ClearAllPoints(); f.dismiss:SetPoint("TOPLEFT",32,-y-actionHeight-6)
        f:SetHeight(y+actionHeight*2+38)
    else
        f:SetHeight(y+actionHeight+24)
    end
    if f.resizeGrip then f.resizeGrip:ClearAllPoints(); f.resizeGrip:SetPoint("BOTTOMRIGHT",capsule and -32 or -2,capsule and 16 or 0) end
    if style=="Minimal" then f.edge:SetHeight(f:GetHeight()) end
    f.edge:SetShown(C.db.popupShape=="Square"); f.shapeAccent=rgb
    C.StyleFrame(f,"card"); C.StyleFrame(f.avatar,"avatar"); if f.shadow then C.StyleFrame(f.shadow,"shadow") end
    f:Show()
end
function C.RefreshFocus()
    if C.focus then renderCard(C.focus,C.preview or C.session.current,C.preview~=nil,false) end
end
-- Pooled settings widgets keep repeated category changes bounded.
local function canvas(parent,w,h,x,y)
    local sf=CreateFrame("ScrollFrame",nil,parent); sf:SetPoint("TOPLEFT",x,y); sf:SetSize(w,h)
    local body=CreateFrame("Frame",nil,sf); body:SetSize(w-20,h); sf:SetScrollChild(body)
    local bar=CreateFrame("Slider",nil,parent,"BackdropTemplate"); bar:SetPoint("TOPLEFT",x+w-12,y); bar:SetSize(8,h); bar:SetOrientation("VERTICAL"); bar:SetMinMaxValues(0,0); bar:SetValueStep(1)
    bar:SetBackdrop({bgFile=white}); bar:SetBackdropColor(0.10,0.15,0.18,1); bar:SetThumbTexture(white)
    local thumb=bar:GetThumbTexture(); if thumb then thumb:SetSize(8,32); thumb:SetVertexColor(0.25,0.65,0.61) end
    bar:SetScript("OnValueChanged",function(_,v)
        sf:SetVerticalScroll(v)
        if C.inbox and body==C.inbox.detail and not C.refreshingInbox and C.UpdateChatRead then C.UpdateChatRead() end
    end)
    sf:EnableMouseWheel(true); sf:SetScript("OnMouseWheel",function(self,d) bar:SetValue(math.max(0,math.min(math.max(0,body:GetHeight()-body.viewHeight),self:GetVerticalScroll()-d*38))) end)
    body.pools={}; body.used={}; body.y=-4; body.width=w-26; body.scroller=sf; body.scrollbar=bar; body.viewHeight=h; return body
end
local function resizeCanvas(body,w,h,x,y)
    body:SetWidth(w-20); body.width=w-26; body.viewHeight=h
    body.scroller:ClearAllPoints(); body.scroller:SetPoint("TOPLEFT",x,y); body.scroller:SetSize(w,h)
    body.scrollbar:ClearAllPoints(); body.scrollbar:SetPoint("TOPLEFT",x+w-12,y); body.scrollbar:SetHeight(h)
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
    if b.chevron then b.chevron:Hide() end
    local height=math.max(28,b.label:GetStringHeight()+14); b:SetHeight(height)
    b:SetScript("OnClick",fn); body.y=body.y-height-(C.LayoutGap and C.LayoutGap(4,8) or 8); return b
end
local function personRow(body,thread,selected,fn)
    local row=pooled(body,"person",function()
        local r=frame("Button",body,body.width-8,76)
        r.avatar=frame("Frame",r,32,32); r.avatar:SetPoint("TOPLEFT",10,-12); C.StyleFrame(r.avatar,"avatar")
        r.initial=text(r.avatar,"",0,-6,32,20); r.initial:SetJustifyH("CENTER")
        r.name=text(r,"",52,-10,body.width-68,14)
        r.snippet=text(r,"",52,-33,body.width-68,11)
        r.meta=text(r,"",52,-52,body.width-68,11)
        r.badge=text(r,"",0,-10,38,11); r.badge:ClearAllPoints(); r.badge:SetPoint("TOPRIGHT",-8,-10); r.badge:SetJustifyH("RIGHT")
        return r
    end)
    local compact=C.db.panelStyle=="Clean rows"
    local nameY=compact and 10 or 12
    local nameHeight=(C.db.baseFontSize or 13)+4
    local smallHeight=(C.db.smallFontSize or 11)+4
    local snippetY=nameY+nameHeight+(compact and 3 or 6)
    local metaY=snippetY+smallHeight+(compact and 3 or 5)
    local height=metaY+smallHeight+(compact and 8 or 10)
    row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,body.y); row:SetSize(body.width-8,height)
    C.StyleFrame(row,selected and "active" or "flat")
    row.initial:SetText(initials(thread.sender)); C.StyleText(row.name,"body"); C.StyleText(row.snippet,"small"); C.StyleText(row.meta,"meta"); C.StyleText(row.badge,"accent")
    row.name:ClearAllPoints(); row.name:SetPoint("TOPLEFT",52,-nameY)
    row.name:SetWidth(body.width-78-(thread.unread>0 and 36 or 0)); row.name:SetText(thread.sender); row.name:SetHeight(nameHeight)
    row.snippet:ClearAllPoints(); row.snippet:SetPoint("TOPLEFT",52,-snippetY)
    row.snippet:SetText((thread.last or ""):gsub("|H.-|h(.-)|h","%1"):gsub("[%c]"," ")); row.snippet:SetHeight((C.db.smallFontSize or 11)+4)
    row.meta:ClearAllPoints(); row.meta:SetPoint("TOPLEFT",52,-metaY); row.meta:SetHeight(smallHeight)
    row.meta:SetText((thread.draft and thread.draft~="" and "Draft · " or "")..age(thread.updated))
    row.badge:SetText(thread.unread>0 and (thread.unread>99 and "99+" or tostring(thread.unread)) or "")
    row.threadKey=thread.key; row:SetScript("OnClick",fn); body.y=body.y-height-4; return row
end
local function messageRow(body,message,sender)
    local bubble=pooled(body,"message",function()
        local r=frame("Frame",body,300,70)
        r.meta=text(r,"",12,-10,270,11); r.message=text(r,"",12,-30,270,14)
        r.rule=r:CreateTexture(nil,"BORDER"); r.rule:SetTexture(white); r.rule:SetPoint("BOTTOMLEFT",0,0)
        return r
    end)
    local clean=C.db.panelStyle=="Clean rows"
    local pad=not clean and C.db.chatShape=="Pill bubbles" and 32 or 12
    local maxWidth=clean and body.width-8 or math.floor((body.width-12)*0.84)
    C.StyleText(bubble.meta,"meta"); C.StyleText(bubble.message,"message")
    bubble.meta:SetText((message.outgoing and "You" or sender).."  ·  "..(C.MessageContext and C.MessageContext(message) or "Whisper").."  ·  "..age(message.time))
    bubble.message:SetWidth(maxWidth-2*pad); bubble.message:SetText(message.text)
    local measured=bubble.message.GetStringWidth and bubble.message:GetStringWidth() or maxWidth-24
    local width=clean and maxWidth or math.max(128,math.min(maxWidth,measured+2*pad+4))
    bubble.meta:ClearAllPoints(); bubble.meta:SetPoint("TOPLEFT",pad,-(pad==32 and 14 or 10))
    bubble.meta:SetWidth(width-2*pad); bubble.message:SetWidth(width-2*pad)
    local metaHeight=bubble.meta:GetStringHeight()
    bubble.message:ClearAllPoints(); bubble.message:SetPoint("TOPLEFT",pad,-(pad==32 and 22 or 18)-metaHeight)
    local height=(pad==32 and 40 or 28)+metaHeight+bubble.message:GetStringHeight()
    bubble:SetSize(width,height); bubble:ClearAllPoints()
    bubble:SetPoint("TOPLEFT",not clean and message.outgoing and body.width-width-8 or 0,body.y)
    C.StyleFrame(bubble,clean and "flat" or message.outgoing and "messageOut" or "messageIn")
    local p=C.Palette(); bubble.rule:SetVertexColor(p.hairline[1],p.hairline[2],p.hairline[3],1); bubble.rule:SetSize(width,1); bubble.rule:SetShown(clean)
    body.y=body.y-height-(clean and 4 or C.LayoutGap(6,10)); return bubble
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
        f.minus=button(f,"-",0,-28,30,function() end); f.plus=button(f,"+",body.width-42,-28,30,function() end)
        f.slider=CreateFrame("Slider",nil,f,"BackdropTemplate"); f.slider:SetPoint("TOPLEFT",40,-36); f.slider:SetSize(body.width-96,12)
        f.slider:SetOrientation("HORIZONTAL"); f.slider:SetThumbTexture(white); f.slider:SetBackdrop({bgFile=white}); C.StyleFrame(f.slider,"rail")
        local thumb=f.slider:GetThumbTexture(); if thumb then thumb:SetSize(12,20); thumb:SetVertexColor(0.65,0.72,0.74,1) end
        return f
    end)
    box:ClearAllPoints(); box:SetPoint("TOPLEFT",0,body.y)
    local function update(delta)
        C.db[key]=math.max(min,math.min(max,C.db[key]+delta)); box.caption:SetText(title..": "..string.format(fmt or "%d",C.db[key]))
        if delta~=0 then changed() end
    end
    box.caption:SetWidth(body.width-16)
    box.slider.binding=true; box.slider:SetMinMaxValues(min,max); box.slider:SetValueStep(amount); box.slider:SetValue(C.db[key]); box.slider.binding=nil
    box.slider:SetScript("OnValueChanged",function(self,value)
        if self.binding then return end
        local snapped=math.max(min,math.min(max,min+math.floor((value-min)/amount+0.5)*amount))
        if math.abs(C.db[key]-snapped)>0.00001 then C.db[key]=snapped; update(0); changed() end
    end)
    box.minus:SetScript("OnClick",function() update(-amount); box.slider.binding=true; box.slider:SetValue(C.db[key]); box.slider.binding=nil end)
    box.plus:SetScript("OnClick",function() update(amount); box.slider.binding=true; box.slider:SetValue(C.db[key]); box.slider.binding=nil end); update(0)
    local height=64; box:SetHeight(height)
    body.y=body.y-height-(C.LayoutGap and C.LayoutGap(4,6) or 6)
end
local function choice(body,title,key,options,obj)
    obj=obj or C.db; local b
    b=rowButton(body,title..": "..tostring(obj[key]),function()
        local menu=C.choiceMenu
        if not menu then
            menu=frame("Frame",C.settings,body.width-10,40); C.choiceMenu=menu; menu.items={}; menu:SetFrameStrata("TOOLTIP"); menu:SetClampedToScreen(true)
            menu.scroller=CreateFrame("ScrollFrame",nil,menu); menu.scroller:SetPoint("TOPLEFT",4,-4)
            menu.content=CreateFrame("Frame",nil,menu.scroller); menu.scroller:SetScrollChild(menu.content)
            menu.bar=CreateFrame("Slider",nil,menu,"BackdropTemplate"); menu.bar:SetPoint("TOPRIGHT",-5,-4); menu.bar:SetWidth(8); menu.bar:SetOrientation("VERTICAL"); menu.bar:SetThumbTexture(white); C.StyleFrame(menu.bar,"rail")
            menu.bar:SetScript("OnValueChanged",function(_,v) menu.scroller:SetVerticalScroll(v) end)
            menu.scroller:EnableMouseWheel(true); menu.scroller:SetScript("OnMouseWheel",function(_,delta)
                menu.bar:SetValue(math.max(0,math.min(menu.maxScroll,menu.scroller:GetVerticalScroll()-delta*menu.rowHeight)))
            end)
        end
        if menu:IsShown() and menu.owner==b then menu:Hide(); return end
        menu.owner=b; menu:ClearAllPoints(); menu:SetPoint("TOPLEFT",b,"BOTTOMLEFT",0,-2); menu:SetWidth(b:GetWidth())
        menu.rowHeight=math.max(34,C.db.baseFontSize+C.db.lineSpacing+14)
        local total=#options*menu.rowHeight; local viewport=math.min(total,306)
        menu:SetHeight(viewport+8); menu.scroller:SetSize(menu:GetWidth()-24,viewport); menu.content:SetSize(menu:GetWidth()-24,total)
        menu.bar:SetHeight(viewport); menu.maxScroll=math.max(0,total-viewport); menu.bar:SetMinMaxValues(0,menu.maxScroll); menu.bar:SetShown(menu.maxScroll>0)
        menu.selectedOffset=0
        for _,item in ipairs(menu.items) do item:Hide() end
        for i,value in ipairs(options) do
            local option=value
            local item=menu.items[i]
            if not item then item=button(menu.content,"",0,0,menu:GetWidth()-24,function() end); menu.items[i]=item end
            item:ClearAllPoints(); item:SetPoint("TOPLEFT",0,-(i-1)*menu.rowHeight); item:SetSize(menu:GetWidth()-24,menu.rowHeight-4)
            item.label:SetWidth(menu:GetWidth()-44); item.label:SetText((obj[key]==option and "• " or "")..option)
            C.StyleText(item.label,key=="fontFace" and "font:"..option or "button")
            C.StyleFrame(item,obj[key]==option and "active" or "button")
            item:SetScript("OnClick",function() obj[key]=option; b.label:SetText(title..": "..tostring(option)); C.StyleText(b.label,key=="fontFace" and "font:"..option or "button"); menu:Hide(); changed() end); item:Show()
            if obj[key]==option then menu.selectedOffset=(i-1)*menu.rowHeight end
        end
        menu.bar:SetValue(math.min(menu.maxScroll,menu.selectedOffset or 0))
        menu:Show()
    end)
    C.StyleFrame(b,"button")
    C.StyleText(b.label,key=="fontFace" and "font:"..tostring(obj[key]) or "button")
    if not b.chevron then b.chevron=text(b,"›",0,0,20,16); b.chevron:ClearAllPoints(); b.chevron:SetPoint("RIGHT",-8,0) end
    b.chevron:Show(); C.StyleText(b.chevron,"accent")
    local oldHeight=b:GetHeight(); b.label:SetWidth(body.width-52)
    local height=math.max(28,b.label:GetStringHeight()+14); b:SetHeight(height); body.y=body.y-(height-oldHeight)
end
local function finishBody(body)
    body:SetHeight(math.max(body.viewHeight,-body.y+20)); body.scrollbar:SetMinMaxValues(0,math.max(0,body:GetHeight()-body.viewHeight)); body.scrollbar:SetValue(0)
end
local function appearance(body)
    C.AppearanceSettings(body,{label=label,check=check,step=step,choice=choice,rowButton=rowButton,section=function(b,title)
        C.styleSections=C.styleSections or {}; local open=C.styleSections[title]~=false
        local header=rowButton(b,(open and "−  " or "+  ")..title,function()
            local scroll=b.scroller:GetVerticalScroll(); C.styleSections[title]=not open; C.RenderSettings("Appearance"); b.scrollbar:SetValue(scroll)
        end)
        C.StyleFrame(header,"button"); C.StyleText(header.label,"accent"); return open
    end})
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
    if C.choiceMenu then C.choiceMenu:Hide() end
    C.settingCategory=category or C.settingCategory or "Conversations"; local b=C.settings.body; clear(b)
    local palette=C.Palette()
    for cat,tab in pairs(C.settings.tabs) do
        C.StyleFrame(tab,cat==C.settingCategory and "active" or "flat")
        C.StyleText(tab.label,cat==C.settingCategory and "accent" or "button")
    end
    if C.settingCategory=="Conversations" then
        label(b,"A calmer place to talk")
        label(b,"Conversations and unsent drafts are saved locally for this character until you clear them. There is no automatic expiry.",true)
        if C.session.historyWarning then label(b,C.session.historyWarning,true) end
        check(b,"Enable Converse","enabled"); check(b,"Show minimap launcher","minimap")
        check(b,"Send replies with Enter (Shift+Enter for a new line)","enterToSend")
        step(b,"Conversations per page","inboxLimit",20,200,20); step(b,"Messages per page","messageLimit",10,100,10)
        rowButton(b,"Reset chat window position and size",C.ResetInboxLayout)
        label(b,"Page sizes only change how much is drawn at once. Older conversations, messages, and drafts remain saved.",true)
        label(b,"Inbox keybinding",false); label(b,"Open Game Menu > Key Bindings > Converse to bind the inbox and dismiss actions. No key is assigned automatically.",true)
        rowButton(b,"Replay first-time setup",function() C.settings:Hide(); C.ShowSetup(1) end)
        rowButton(b,"Clear history",function() C.confirmClear=true; C.RenderSettings("Conversations") end)
        if C.confirmClear then
            label(b,"Delete all saved conversations and unsent drafts for this character? This cannot be undone. Your settings and offers are kept.",true)
            rowButton(b,"Delete conversations and drafts",function()
                C.ClearHistory(C.session); C.selected=nil; C.inboxPage=1; C.messagePages={}; C.preview=nil; C.confirmClear=nil
                local reply=C.inbox.reply; reply.binding=true; reply.editor.boundKey=nil; reply.editor:SetText(""); reply.binding=nil; reply.editor:ClearFocus(); reply:Hide()
                C.RefreshFocus(); C.RefreshInbox(); C.RenderSettings("Conversations")
            end)
            rowButton(b,"Cancel",function() C.confirmClear=nil; C.RenderSettings("Conversations") end)
        end
    elseif C.settingCategory=="Attention" then
        label(b,"What interrupts you")
        check(b,"Direct whispers","whispers"); check(b,"Character-name mentions","mentions"); check(b,"Raid warnings (highest priority)","raid")
        check(b,"Keep service leads quiet during combat","quietCombat"); check(b,"Play a sound for a new card","sound")
        step(b,"Repeat request quiet time (seconds)","repeatWindow",30,3600,30)
        label(b,"Repeat ads from the same person for the same offer stay quiet during this window. Later requests become New again; saved history is kept.",true)
        edit(b,"Additional names / nicknames to notice",C.db,"nameAliases")
        label(b,"Chat types checked for mentions and services")
        for _,key in ipairs({"say","yell","party","raid","guild","officer","instance","channel"}) do check(b,key:sub(1,1):upper()..key:sub(2),key,C.db.channels) end
        edit(b,"Service channel names (comma separated; blank = all)",C.db,"serviceChannels")
        label(b,"Whispers and raid warnings use their own switches. Other channel chat stays in the normal chat frames.",true)
    elseif C.settingCategory=="Services" then services(b)
    elseif C.settingCategory=="Appearance" then appearance(b)
    else tester(b) end
    finishBody(b)
    if C.RefreshStylePreview then C.RefreshStylePreview() end
    if C.settingCategory=="Conversations" and C.confirmClear then b.scrollbar:SetValue(math.max(0,b:GetHeight()-b.viewHeight)) end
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
local function fitComposer(ui,height)
    local desired=height or math.max(172,134+ui.status:GetStringHeight())
    if ui.desiredHeight~=desired then
        ui.desiredHeight=desired
        if not C.composerReflow then C.composerReflow=true; C.LayoutInbox(C.inbox:GetWidth(),C.inbox:GetHeight()); C.composerReflow=nil end
    end
end
function C.RefreshComposer()
    local ui=C.inbox and C.inbox.reply
    if not ui then return end
    if C.panelPreview then
        ui.editor:ClearFocus(); ui.editor.boundKey=nil; ui.binding=true; ui.editor:SetText("Your reply belongs right here."); ui.binding=nil
        ui.editor:EnableMouse(false); ui.recipient:SetText("STYLE PREVIEW  ·  sample conversation"); ui.status:SetText("Preview only. No messages are sent or saved."); ui.send:SetEnabled(false); fitComposer(ui); ui:Show(); return
    end
    ui.editor:EnableMouse(true)
    local thread=C.session.threads[C.selected or ""]
    if not thread then ui.editor:ClearFocus(); ui.editor.boundKey=nil; fitComposer(ui,172); ui:Hide(); return end
    if not C.CheckReplyTimeout(thread,GetTime()) then C.SaveHistoryThread(C.session,thread) end
    if ui.editor.boundKey~=thread.key then ui.editor:ClearFocus() end
    ui.editor.boundKey=thread.key
    local draft=thread.draft or ""
    if ui.editor:GetText()~=draft then
        ui.binding=true; ui.editor:SetText(draft); ui.binding=nil
    end
    ui.recipient:SetText("Reply privately to "..thread.sender..(thread.transport=="bnet" and "  (Battle.net)" or ""))
    local top=16+math.max(20,ui.recipient:GetStringHeight())
    ui.scroll:ClearAllPoints(); ui.scroll:SetPoint("TOPLEFT",12,-top); ui.scroll:SetHeight(math.max(44,106-top))
    ui.editor:SetHeight(math.max(70,ui.scroll:GetHeight()))
    ui.inputBackground:ClearAllPoints(); ui.inputBackground:SetPoint("TOPLEFT",10,-top+2); ui.inputBackground:SetHeight(ui.scroll:GetHeight()+4)
    C.StyleText(ui.editor,"message")
    local pending=thread.pendingReply~=nil
    ui.send.label:SetText(pending and "Sending..." or "Send")
    local length=#ui.editor:GetText()
    ui.send:SetEnabled(not pending and ui.editor:GetText():find("%S")~=nil and length<=255)
    ui.status:SetText(thread.replyError or (pending and "Waiting for the game's outgoing confirmation..." or length.." / 255  |  "..(C.db.enterToSend and "Enter sends; Shift+Enter adds a line" or "Click Send or press Ctrl+Enter")))
    local p=C.Palette(); local color=thread.replyError and p.warning or p.muted
    ui.status:SetTextColor(color[1],color[2],color[3])
    fitComposer(ui)
    ui:Show()
end
function C.SaveInboxPosition(panel)
    local x,y=panel:GetCenter(); local px,py=UIParent:GetCenter()
    local ratio=UIParent:GetEffectiveScale()/panel:GetEffectiveScale()
    C.db.inboxX=x-px*ratio; C.db.inboxY=y-py*ratio
end
function C.LayoutInbox(w,h)
    local inbox=C.inbox; if not inbox or not inbox.reply then return end
    local detail=inbox.detail
    local key=C.panelPreview and C.previewSelection or C.selected
    local latest=not C.messagePages or not C.messagePages[key or ""] or C.messagePages[key]>=(detail.pageCount or 1)
    if latest and detail.scroller:GetVerticalScroll()>=math.max(0,detail:GetHeight()-detail.viewHeight)-24 then C.followReply=true end
    local rw=w-326; local composerHeight=inbox.reply.desiredHeight or 172; local replyY=h-composerHeight-34
    resizeCanvas(inbox.people,252,h-176,22,-156)
    resizeCanvas(inbox.detail,rw,replyY-172,300,-156)
    inbox.rail:SetHeight(h-120)
    inbox.peerName:SetWidth(math.max(100,w-630))
    for i,b in ipairs({inbox.setupButton,inbox.settingsButton,inbox.closeButton}) do
        b:ClearAllPoints(); b:SetPoint("TOPRIGHT",inbox,"TOPRIGHT",-230+(i-1)*110,-18)
    end
    inbox.dismissPeer:ClearAllPoints(); inbox.dismissPeer:SetPoint("TOPLEFT",300,-114)
    local reply=inbox.reply; reply:ClearAllPoints(); reply:SetPoint("TOPLEFT",300,-replyY); reply:SetSize(rw,composerHeight)
    C.StyleFrame(inbox,"panel"); C.StyleFrame(reply,"composer"); if inbox.shadow then C.StyleFrame(inbox.shadow,"shadow") end
    reply.recipient:SetWidth(rw-24); reply.scroll:SetWidth(rw-28); reply.editor:SetWidth(rw-40); reply.inputBackground:SetWidth(rw-20)
    reply.send:ClearAllPoints(); reply.send:SetPoint("TOPLEFT",rw-116,-120); reply.status:SetWidth(rw-140)
    if inbox.dragHeader then inbox.dragHeader:SetWidth(w-350) end
    if inbox.moveHint then inbox.moveHint:SetWidth(w-370) end
    C.RefreshInbox()
end
function C.ResetInboxLayout()
    C.db.inboxWidth=C.defaults.inboxWidth; C.db.inboxHeight=C.defaults.inboxHeight; C.db.inboxX=0; C.db.inboxY=0
    C.inbox:ClearAllPoints(); C.inbox:SetPoint("CENTER",UIParent,"CENTER",0,0); C.inbox:SetSize(C.db.inboxWidth,C.db.inboxHeight); C.ApplyAppearance()
end
function C.SendCurrentReply()
    if C.panelPreview then return false end
    local ui=C.inbox.reply; local thread=C.session.threads[ui.editor.boundKey or ""]
    if not thread or thread.key~=C.selected then return false end
    local text=ui.editor:GetText(); thread.draft=text
    local sent,reason=C.SendReply(thread,text)
    if sent then C.followReply=true end
    if not sent then thread.replyError=reason end
    C.SaveHistoryThread(C.session,thread)
    C.RefreshComposer()
    return sent
end
function C.InboxVisible()
    if not C.inbox then return false end
    if C.inbox.IsVisible then return C.inbox:IsVisible() end
    return C.inbox:IsShown()
end
function C.UpdateChatRead()
    if not C.InboxVisible() or C.panelPreview or C.inbox.newChat and C.inbox.newChat:IsShown() then return end
    local t=C.session.threads[C.selected or ""]; local d=C.inbox.detail
    if not t or d.threadKey~=t.key or d.messageCount~=#t.messages then return end
    local page=C.messagePages and C.messagePages[t.key] or 1
    local last=math.max(1,math.ceil(#t.messages/C.db.messageLimit))
    local bottom=page==last and d.scroller:GetVerticalScroll()>=math.max(0,d:GetHeight()-d.viewHeight)-24
    t.viewStart=(page-1)*C.db.messageLimit+1; t.viewScroll=d.scroller:GetVerticalScroll(); t.viewFollowing=bottom; t.viewCount=#t.messages
    local changed=false
    if bottom and ((t.unread or 0)>0 or C.session.current and C.session.current.key==t.key) then changed=C.MarkChatRead(C.session,t.key); C.RefreshFocus() end
    C.SaveHistoryView(C.session,t)
    for _,row in ipairs(C.inbox.people.pools.person or {}) do
        if row.threadKey==t.key then row.badge:SetText(t.unread>0 and tostring(t.unread) or "") end
    end
    local jump=C.inbox.jumpLatest
    if jump then jump.label:SetText((t.unread>0 and tostring(t.unread).." unread · " or "").."Jump to latest"); jump:SetHeight(math.max(30,jump.label:GetStringHeight()+14)); jump:SetShown(not bottom) end
    if changed and C.inboxFilter=="Unread" and not C.refreshingInbox then C.RefreshInbox() end
end
function C.JumpToLatest()
    C.followReply=true; C.pendingMessageJump=nil; C.RefreshInbox()
end
function C.SelectChat(key,focus,matchIndex,requestID)
    C.UpdateChatRead()
    C.selected=key; C.deleteChatKey=nil
    local t=C.session.threads[key]
    if not t then return false end
    if matchIndex then
        C.messagePages=C.messagePages or {}; C.messagePages[key]=math.max(1,math.floor((matchIndex-1)/C.db.messageLimit)+1)
        C.pendingMessageJump={key=key,index=matchIndex,requestID=requestID}
    end
    C.RefreshInbox()
    if focus then C.inbox.search:ClearFocus(); C.inbox.reply.editor:SetFocus() end
    return true
end
function C.RefreshInbox()
    if not C.InboxVisible() then return end
    C.uiDirty=nil
    C.refreshingInbox=(C.refreshingInbox or 0)+1
    local detail=C.inbox.detail
    local oldScroll=detail.scroller:GetVerticalScroll()
    local selectedKey=C.panelPreview and (C.previewSelection or "sample:avery") or C.selected
    local previousKey=detail.threadKey
    local manual=C.manualMessagePage; C.manualMessagePage=nil
    local readingLatest=not C.messagePages or not C.messagePages[selectedKey or ""] or C.messagePages[selectedKey]>= (detail.pageCount or 1)
    local switched=previousKey~=selectedKey
    local threads=C.panelPreview and C.previewThreads or C.session.threads
    local selected=threads[selectedKey or ""]
    local restore=not C.panelPreview and switched and selected and selected.viewStart
    if restore and not C.followReply then
        C.messagePages=C.messagePages or {}; C.messagePages[selectedKey]=math.floor((math.max(1,selected.viewStart)-1)/C.db.messageLimit)+1
        oldScroll=selected.viewScroll or 0; readingLatest=selected.viewFollowing==true
    end
    local following=not manual and (C.followReply or switched and (not restore or selected.viewFollowing==true) or not switched and readingLatest and oldScroll>=math.max(0,detail:GetHeight()-detail.viewHeight)-24)
    local messageJump=C.pendingMessageJump
    if messageJump and messageJump.key==selectedKey then
        C.messagePages=C.messagePages or {}; C.messagePages[selectedKey]=math.max(1,math.floor((messageJump.index-1)/C.db.messageLimit)+1)
        following=false; manual=true; oldScroll=0; C.pendingMessageJump=nil
    end
    local b=C.inbox.people; local peopleScroll=b.scroller:GetVerticalScroll(); clear(b)
    local query=tostring(C.inboxSearch or ""):lower():gsub("^%s+",""):gsub("%s+$","")
    local order=C.panelPreview and {"sample:avery","sample:mara","sample:finn"} or C.session.order
    local list={}; for _,key in ipairs(order) do local t=threads[key]
        if C.panelPreview or C.ChatMatches(t,query,C.searchScope or "All text",C.includeArchived,C.inboxFilter) then list[#list+1]=t end
    end
    table.sort(list,function(a,b) return a.updated>b.updated or a.updated==b.updated and a.key<b.key end)
    if C.session.historyWarning then label(b,C.session.historyWarning,true) end
    local pages=math.max(1,math.ceil(#list/C.db.inboxLimit))
    C.inboxPage=math.max(1,math.min(pages,C.inboxPage or 1))
    if pages>1 then
        label(b,"Page "..C.inboxPage.." of "..pages,true)
        if C.inboxPage>1 then rowButton(b,"Previous conversations",function() C.inboxPage=C.inboxPage-1; C.RefreshInbox() end) end
        if C.inboxPage<pages then rowButton(b,"More conversations",function() C.inboxPage=C.inboxPage+1; C.RefreshInbox() end) end
    end
    if #list==0 then label(b,query~="" and "No matching people." or C.inboxFilter=="Archived" and "No archived chats." or "Your conversations live here.",true); label(b,C.inboxFilter=="Archived" and "Archived chats stay saved here. Restore them any time; a new message brings them back automatically." or "New whispers and mentions are saved here, including character and Battle.net chat. Older normal-chat scrollback is not imported.",true) end
    for index=(C.inboxPage-1)*C.db.inboxLimit+1,math.min(#list,C.inboxPage*C.db.inboxLimit) do
        local t=list[index]
        local key=t.key
        local hits=not C.panelPreview and C.searchScope~="People" and C.FindMessages(t,query) or {}
        local requestHit=not C.panelPreview and C.searchScope~="People" and C.FindRequest(t,query) or nil
        local row=personRow(b,t,key==selectedKey,function()
            if C.panelPreview then C.previewSelection=key; C.RefreshInbox()
            else C.SelectChat(key,true,hits[1] or requestHit and 0,requestHit) end
        end)
        if hits[1] then row.snippet:SetText("Match: "..t.messages[hits[1]].text) end
        if not hits[1] and requestHit then row.snippet:SetText("Request: "..t.requests[requestHit].text) end
    end
    finishBody(b)
    local peopleContext=(C.panelPreview and "preview" or "live")..":"..C.inboxFilter..":"..query..":"..C.inboxPage
    if b.viewContext==peopleContext then b.scrollbar:SetValue(math.min(peopleScroll,math.max(0,b:GetHeight()-b.viewHeight))) end
    b.viewContext=peopleContext
    local d=C.inbox.detail; clear(d); local t=threads[selectedKey or ""]
    C.inbox.peerName:SetText(t and t.sender or "Your messages")
    C.inbox.setupButton.label:SetText(C.panelPreview and "My chats" or "Setup")
    C.inbox.peerMeta:SetText(C.panelPreview and "STYLE PREVIEW  ·  sample data" or t and ((t.transport=="bnet" and "Battle.net" or "Character").."  ·  "..(t.archived and "Archived" or t.status=="New" and "Needs reply" or t.status)) or "A quieter place to keep in touch")
    C.inbox.dismissPeer:SetShown(t~=nil and not C.panelPreview)
    C.inbox.dismissPeer.label:SetText("Hide alert")
    C.inbox.archivePeer:SetShown(t~=nil and not C.panelPreview); C.inbox.deletePeer:SetShown(t~=nil and not C.panelPreview)
    C.inbox.archivePeer:SetEnabled(not C.session.historyReadOnly); C.inbox.deletePeer:SetEnabled(not C.session.historyReadOnly)
    C.inbox.archivePeer.label:SetText(t and t.archived and "Restore" or "Archive")
    if C.deleteChatKey~=selectedKey or C.panelPreview then C.deleteChatKey=nil end
    if t and C.deleteChatKey==selectedKey then
        local target=t
        label(d,"Delete chat with "..t.sender.."?")
        label(d,"This permanently deletes this chat's messages, original requests, and unsent draft. Your other chats and settings are kept.",true)
        if t.pendingReply then label(d,"A reply was already sent and is awaiting confirmation. Deleting history cannot recall it.",true) end
        rowButton(d,"Delete chat and draft",function()
            if not C.panelPreview and C.session.threads[target.key]==target and C.DeleteChat(C.session,target.key) then
                C.selected=nil; C.messagePages[target.key]=nil; C.inbox.reply.editor:ClearFocus(); C.inbox.reply.binding=true; C.inbox.reply.editor.boundKey=nil; C.inbox.reply.editor:SetText(""); C.inbox.reply.binding=nil
            end
            C.deleteChatKey=nil; C.RefreshFocus(); C.RefreshInbox()
        end)
        rowButton(d,"Cancel delete",function() C.deleteChatKey=nil; C.RefreshInbox() end)
    end
    local matchScroll
    if t then
        local hits=not C.panelPreview and C.searchScope~="People" and C.FindMessages(t,query) or {}
        if #hits>0 then
            label(d,tostring(#hits).." matching messages",true)
            rowButton(d,"Next matching message",function()
                local current=messageJump and messageJump.index or (C.messagePages[t.key]-1)*C.db.messageLimit
                local nextHit=hits[1]; for _,index in ipairs(hits) do if index>current then nextHit=index; break end end
                C.SelectChat(t.key,false,nextHit)
            end)
        end
        local requests={}; for _,request in pairs(t.requests) do requests[#requests+1]=request end
        table.sort(requests,function(a,b) return a.time<b.time end)
        for _,request in ipairs(requests) do
            if messageJump and messageJump.requestID and request==t.requests[messageJump.requestID] then matchScroll=-d.y end
            label(d,"Original request · "..C.MessageContext({kind="mention",sourceGroup=request.sourceGroup,sourceChannel=request.sourceChannel}).." ("..request.count.." seen)")
            local tx=label(d,request.text,true); local p=C.Palette(); tx:SetTextColor(p.strong[1],p.strong[2],p.strong[3])
            if request.latest~=request.text then label(d,"Latest repeat: "..request.latest,true) end
            label(d,request.reason,true)
        end
        C.messagePages=C.messagePages or {}
        local messagePages=math.max(1,math.ceil(#t.messages/C.db.messageLimit))
        d.pageCount=messagePages
        local page=following and messagePages or math.max(1,math.min(messagePages,C.messagePages[t.key] or messagePages))
        C.messagePages[t.key]=page
        if messagePages>1 then
            label(d,"Messages · page "..page.." of "..messagePages,true)
            if page>1 then rowButton(d,"Older messages",function() C.messagePages[t.key]=page-1; C.manualMessagePage=true; C.RefreshInbox() end) end
            if page<messagePages then rowButton(d,"Newer messages",function() C.messagePages[t.key]=page+1; C.manualMessagePage=true; C.RefreshInbox() end) end
        end
        for index=(page-1)*C.db.messageLimit+1,math.min(#t.messages,page*C.db.messageLimit) do
            local m=t.messages[index]
            local y=-d.y; local bubble=messageRow(d,m,t.sender)
            if messageJump and index==messageJump.index then matchScroll=y; C.StyleFrame(bubble,"active") end
        end
    else label(d,"Your conversations, in one place"); label(d,"Select a person to read the conversation and reply below. Your reply stays in Converse until you press Send or Enter.",true) end
    finishBody(d)
    d.threadKey=selectedKey; d.messageCount=t and #t.messages or 0; C.followReply=nil
    d.scrollbar:SetValue(matchScroll and math.min(matchScroll,math.max(0,d:GetHeight()-d.viewHeight)) or manual and 0 or following and math.max(0,d:GetHeight()-d.viewHeight) or math.min(oldScroll,math.max(0,d:GetHeight()-d.viewHeight)))
    C.inbox.jumpLatest:SetShown(t~=nil and not C.panelPreview and not following)
    C.RefreshComposer()
    C.refreshingInbox=C.refreshingInbox-1; if C.refreshingInbox==0 then C.refreshingInbox=nil; C.UpdateChatRead() end
end
function C.OpenWhisper(sender,draft,target)
    C.panelPreview=nil
    local key=target and target.key or target and target.transport=="bnet" and target.bnetAccountID and "bn:"..target.bnetAccountID or C.Identity(sender)
    local thread=C.session.threads[key]
    if not thread then return false end
    if not thread.draft or thread.draft=="" then thread.draft=draft or "" end
    C.SaveHistoryThread(C.session,thread)
    C.UpdateChatRead(); C.selected=key
    if C.inboxFilter~="All" and C.inboxFilter~=thread.status then C.inboxFilter="All"; C.inbox.filter.label:SetText("All") end
    showPanel(C.inbox); C.RefreshInbox()
    C.inbox.reply.editor:SetFocus()
    if C.inbox.reply.editor.SetCursorPosition then C.inbox.reply.editor:SetCursorPosition(#C.inbox.reply.editor:GetText()) end
    return true
end
function C.ToggleInbox(key)
    local wasPreview=C.panelPreview; C.panelPreview=nil
    if not C.db.setupComplete then C.ShowSetup(C.db.setupStep); return end
    if C.inbox:IsShown() and not key and not wasPreview then C.inbox:Hide(); return end
    if key then C.UpdateChatRead(); C.selected=key; C.inboxPage=1 end
    showPanel(C.inbox)
    C.RefreshInbox()
    if C.selected and C.session.threads[C.selected] then C.inbox.reply.editor:SetFocus() end
end
function C.PreviewChatPanel(keepSettings)
    local now=C.Now()
    C.previewThreads={
        ["sample:avery"]={key="sample:avery",sender="Avery",transport="character",status="New",unread=2,updated=now,last="See you by the fountain.",requests={},messages={
            {text="Hey! Are you free to meet up?",time=now-90},
            {text="Absolutely. Give me a minute to finish here.",outgoing=true,time=now-60},
            {text="Perfect. See you by the fountain.",time=now-20}}},
        ["sample:mara"]={key="sample:mara",sender="Mara",status="Replied",unread=0,updated=now-160,last="Thanks for the enchant!",requests={},messages={{text="Thanks for the enchant!",time=now-160}}},
        ["sample:finn"]={key="sample:finn",sender="Finn",status="New",unread=1,updated=now-320,last="Ready when you are.",requests={},messages={{text="Ready when you are.",time=now-320}}}
    }
    C.panelPreview=true; C.previewSelection="sample:avery"
    if keepSettings then C.inbox:Show() else showPanel(C.inbox) end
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
    C.panelPreview=nil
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
        label(b,"Your conversations and drafts stay saved locally until you clear them in Settings. Your normal chat frames stay available.",true)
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
local function cardWidgets(f,interactive)
    f.shadow=shadow(f)
    f.edge=f:CreateTexture(nil,"BORDER"); f.edge:SetTexture(white)
    f.avatar=frame("Frame",f,40,40); C.StyleFrame(f.avatar,"avatar")
    f.avatar.letter=text(f.avatar,"",0,-9,40,20); f.avatar.letter:SetJustifyH("CENTER")
    f.icon=f.avatar:CreateTexture(nil,"ARTWORK"); f.icon:SetSize(24,24); f.icon:SetPoint("CENTER")
    f.sender=text(f,"",48,-15,260,13); f.age=text(f,"",15,-44,320,11)
    f.head=text(f,"",15,-66,350,14); f.head:SetHeight(36)
    f.original=text(f,"",15,-106,350,14); f.original:SetHeight(42)
    f.footer=text(f,"Full message and history in inbox",15,-150,270,10)
    f.whisper=primary(button(f,"Reply",14,-176,76,function() if interactive then local item=C.preview or C.session.current; if item and not C.preview then C.OpenWhisper(item.sender,item.service and item.service.draft or "",item) end end end))
    f.view=button(f,"Open inbox",98,-176,104,function() if interactive and not C.preview and C.session.current then C.ToggleInbox(C.session.current.key) end end)
    f.dismiss=button(f,"Dismiss",210,-176,76,function() if interactive then C.DismissFocus() end end)
end
-- Isolated, persistent samples. These widgets never borrow the live inbox,
-- notification queue, selected conversation, draft editor, or send handlers.
function C.RefreshStylePreview()
    local studio=C.settings and C.settings.studio
    if not studio then return end
    local visible=C.settingCategory=="Appearance"
    studio:SetShown(visible); C.settings.guide:SetShown(not visible)
    if not visible then return end
    local now=studio.sampleTime
    renderCard(studio.card,{key="preview",sender="Avery",kind="conversation",text="Hey! Are you free to meet up?",time=now},true,true)
    studio.card:ClearAllPoints(); studio.card:SetPoint("TOPLEFT",studio.cardHost,"TOPLEFT",12,-12)
    studio.cardInfo:SetText(C.db.popupStyle.."  ·  "..C.db.width.." px  ·  "..string.format("%.0f%%",C.db.scale*100).." game scale")
    local hostY=math.max(132,102+studio.cardInfo:GetStringHeight())
    studio.cardHost:ClearAllPoints(); studio.cardHost:SetPoint("TOPLEFT",12,-hostY); studio.cardHost:SetHeight(370-hostY)
    studio.card:SetScale(math.min(1,(studio.cardHost:GetWidth()-24)/C.db.width,(studio.cardHost:GetHeight()-24)/studio.card:GetHeight()))
    local b=studio.messages; clear(b)
    for _,message in ipairs(studio.sampleMessages) do messageRow(b,message,"Avery") end
    finishBody(b)
    studio.chatInfo:SetText(C.db.panelStyle.."  ·  "..C.db.fontFace.."  ·  "..C.db.fontSize.." px")
    studio.chatRoot:SetAlpha(C.db.chatAlpha)
    C.StyleText(studio.replyText,"message")
    studio.revision=(studio.revision or 0)+1
end
local function createStylePreview(settings)
    local studio=frame("Frame",settings,350,596); settings.studio=studio; studio:SetPoint("TOPLEFT",850,-104); C.StyleFrame(studio,"rail")
    studio.sampleTime=C.Now(); studio.sampleMessages={
        {text="Want to meet by the fountain?",time=studio.sampleTime},
        {text="Absolutely. On my way!",time=studio.sampleTime,outgoing=true}}
    text(studio,"LIVE PREVIEW",16,-14,318,14)
    text(studio,"Changes appear instantly",16,-40,318,11)
    text(studio,"Notification",16,-72,318,15)
    studio.cardInfo=text(studio,"",16,-98,318,11)
    studio.cardHost=frame("Frame",studio,326,244); studio.cardHost:SetPoint("TOPLEFT",12,-122); C.StyleFrame(studio.cardHost,"flat")
    studio.card=frame("Frame",studio.cardHost,380,212); cardWidgets(studio.card,false)
    studio.card.whisper:SetEnabled(false); studio.card.view:SetEnabled(false); studio.card.dismiss:SetEnabled(false)
    text(studio,"Chat window",16,-380,318,15)
    studio.chatInfo=text(studio,"",16,-406,318,11)
    studio.chatRoot=frame("Frame",studio,326,136); studio.chatRoot:SetPoint("TOPLEFT",12,-454); C.StyleFrame(studio.chatRoot,"panel")
    studio.messages=canvas(studio.chatRoot,326,92,0,0)
    studio.reply=frame("Frame",studio.chatRoot,318,32); studio.reply:SetPoint("TOPLEFT",4,-100); C.StyleFrame(studio.reply,"composer")
    studio.replyText=text(studio.reply,"Write a reply…",10,-7,298,13)
    local guide=frame("Frame",settings,350,596); settings.guide=guide; guide:SetPoint("TOPLEFT",850,-104); C.StyleFrame(guide,"rail")
    text(guide,"Make it yours",20,-20,310,20)
    text(guide,"Conversations\nKeep your history and drafts together.\n\nAttention\nChoose what deserves a notification.\n\nServices\nCreate offers for any profession or recipe.\n\nAppearance\nTune your look with live notification and chat samples beside the controls.\n\nChanges save automatically.",20,-66,310,14)
end
function C.RenderNewContacts()
    local dialog=C.inbox.newChat; local b=dialog.contacts; clear(b)
    local query=dialog.recipient:GetText():lower(); local shown=0
    for _,contact in ipairs(C.BattleNetContacts()) do
        if contact.sender:lower():find(query,1,true) or contact.battleTag:lower():find(query,1,true) then
            shown=shown+1
            if shown<=30 then local recipient=contact; rowButton(b,contact.sender.." ("..contact.battleTag..")",function() C.StartNewChat(recipient) end) end
        end
    end
    if shown==0 then label(b,"No verified Battle.net friends match. You can still start a character whisper above.",true)
    elseif shown>30 then label(b,"Showing the first 30. Type a name to narrow the list.",true) end
    finishBody(b)
end
function C.StartNewChat(recipient)
    local dialog=C.inbox.newChat
    local t,reason=C.CreateChat(C.session,recipient or dialog.recipient:GetText())
    if not t then dialog.error:SetText(reason or "This chat could not be created."); return false end
    C.inboxFilter="All"; C.inbox.filter.label:SetText("All"); C.inbox.search:SetText("")
    C.SelectChat(t.key,true); dialog.recipient:ClearFocus(); dialog:Hide(); C.inbox.reply.editor:SetFocus(); C.UpdateChatRead(); return true
end
function C.OpenNewChat()
    C.UpdateChatRead(); C.panelPreview=nil; showPanel(C.inbox)
    C.inbox.filterMenu:Hide(); C.inbox.scopeMenu:Hide()
    local dialog=C.inbox.newChat; C.inbox.reply.editor:ClearFocus(); dialog.error:SetText(""); dialog.recipient:SetText(""); dialog:Show(); C.RefreshInbox(); C.RenderNewContacts(); dialog.recipient:SetFocus()
end
local function createNewChat(inbox)
    local scrim=frame("Button",inbox,inbox:GetWidth(),inbox:GetHeight()); scrim:SetPoint("TOPLEFT",0,0); scrim:SetPoint("BOTTOMRIGHT",0,0); scrim:SetFrameStrata("FULLSCREEN_DIALOG"); C.StyleFrame(scrim,"shadow"); scrim:Hide()
    local dialog=frame("Frame",inbox,530,480); inbox.newChat=dialog; dialog:SetPoint("CENTER"); dialog:SetFrameStrata("FULLSCREEN_DIALOG")
    if scrim.GetFrameLevel then dialog:SetFrameLevel(scrim:GetFrameLevel()+1) end
    scrim:SetScript("OnClick",function() dialog.recipient:ClearFocus(); dialog:Hide(); C.UpdateChatRead() end)
    dialog.scrim=scrim; dialog:SetScript("OnShow",function() scrim:Show() end)
    text(dialog,"New chat",20,-18,480,22)
    text(dialog,"Exact character name or name-realm",20,-60,480,13)
    dialog.input=frame("Frame",dialog,340,32); dialog.input:SetPoint("TOPLEFT",20,-86); C.StyleFrame(dialog.input,"composer")
    dialog.recipient=CreateFrame("EditBox",nil,dialog.input); dialog.recipient:SetPoint("TOPLEFT",8,0); dialog.recipient:SetSize(324,32); dialog.recipient:SetAutoFocus(false); dialog.recipient:SetMaxLetters(100); C.StyleText(dialog.recipient,"body")
    dialog.recipient:SetScript("OnTextChanged",function() dialog.error:SetText(""); C.RenderNewContacts() end)
    dialog.recipient:SetScript("OnEnterPressed",function() C.StartNewChat() end)
    dialog.recipient:SetScript("OnEscapePressed",function(self) self:ClearFocus(); dialog:Hide(); C.UpdateChatRead() end)
    primary(button(dialog,"Start chat",374,-86,136,function() C.StartNewChat() end))
    text(dialog,"Or choose a verified Battle.net friend",20,-136,480,13)
    dialog.contacts=canvas(dialog,490,218,20,-164)
    dialog.error=text(dialog,"",20,-390,490,12); C.StyleText(dialog.error,"small")
    button(dialog,"Refresh friends",20,-438,200,C.RenderNewContacts)
    button(dialog,"Cancel",390,-438,120,function() dialog.recipient:ClearFocus(); dialog:Hide(); C.UpdateChatRead() end)
    dialog:SetScript("OnHide",function() dialog.recipient:ClearFocus(); scrim:Hide() end)
    dialog:Hide()
end
function C.CreateUI()
    local f=frame("Frame",UIParent,380,212); C.focus=f; f:SetFrameStrata("HIGH"); movable(f,true)
    cardWidgets(f,true)
    local function hover(value) C.focusHovered=value end
    f:SetScript("OnEnter",function() hover(true) end); f:SetScript("OnLeave",function() hover(false) end)
    for _,b in ipairs({f.whisper,f.view,f.dismiss}) do b:SetScript("OnEnter",function() hover(true) end); b:SetScript("OnLeave",function() hover(false) end) end
    f:SetScript("OnUpdate",function(_,elapsed)
        if C.notificationResize then
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then C.StopNotificationResize() else C.UpdateNotificationResize(); return end
        end
        local hovered=C.preview and C.settings and C.settings:IsShown() and C.settingCategory=="Appearance" or C.db.pauseHover and (C.focusHovered or f:IsMouseOver())
        if not hovered then C.focusElapsed=(C.focusElapsed or 0)+elapsed end
        f:SetAlpha(C.db.notificationAlpha*(hovered and 1 or math.max(0,math.min(1,C.db.duration-(C.focusElapsed or 0)))))
        if (C.focusElapsed or 0)>=C.db.duration then if C.preview then C.preview=nil else C.Advance(C.session) end; C.focusItem=nil; C.RefreshFocus() end
        local item=C.preview or C.session.current; if item then f.age:SetText((f.category or "NEW MESSAGE").."  ·  "..age(item.time)) end
    end)
    f.resizeGrip=button(f,"//",0,0,26,function() end); f.resizeGrip:ClearAllPoints(); f.resizeGrip:SetPoint("BOTTOMRIGHT",-2,0); f.resizeGrip:SetHeight(20)
    f.resizeGrip.label:ClearAllPoints(); f.resizeGrip.label:SetPoint("TOPLEFT",2,-1); f.resizeGrip.label:SetWidth(22); C.StyleText(f.resizeGrip.label,"small")
    f.resizeGrip:SetScript("OnMouseDown",function(_,key) if key=="LeftButton" then C.StartNotificationResize() end end)
    f.resizeGrip:SetScript("OnMouseUp",C.StopNotificationResize)
    f.resizeGrip:SetScript("OnEnter",function() hover(true) end); f.resizeGrip:SetScript("OnLeave",function() hover(false) end)
    f:SetScript("OnHide",C.StopNotificationResize); f:Hide()
    local inbox=frame("Frame",UIParent,C.db.inboxWidth,C.db.inboxHeight); C.inbox=inbox; inbox:SetPoint("CENTER",UIParent,"CENTER",C.db.inboxX,C.db.inboxY); inbox:SetFrameStrata("DIALOG"); movable(inbox,"inbox"); inbox.shadow=shadow(inbox)
    text(inbox,"Converse",22,-20,220,22); text(inbox,"PRIVATE  ·  SAVED LOCALLY",22,-51,252,11)
    inbox.peerName=text(inbox,"Your messages",300,-22,246,20); inbox.peerName:SetHeight(28)
    inbox.peerMeta=text(inbox,"A quieter place to keep in touch",300,-52,260,11)
    inbox.rail=frame("Frame",inbox,268,540); inbox.rail:SetPoint("TOPLEFT",12,-112); C.StyleFrame(inbox.rail,"rail")
    inbox.setupButton=button(inbox,"Setup",570,-18,100,function() if C.panelPreview then C.ToggleInbox() else C.ShowSetup(1) end end)
    inbox.settingsButton=button(inbox,"Settings",680,-18,100,function() C.OpenSettings() end); inbox.closeButton=button(inbox,"Close",790,-18,90,function() inbox:Hide(); C.panelPreview=nil end)
    C.inboxFilter="All"; local filter=button(inbox,"All",22,-118,126,function()
        inbox.scopeMenu:Hide()
        inbox.filterMenu:SetShown(not inbox.filterMenu:IsShown())
    end); inbox.filter=filter
    inbox.filterMenu=frame("Frame",inbox,252,288); inbox.filterMenu:SetPoint("TOPLEFT",22,-150); inbox.filterMenu:SetFrameStrata("TOOLTIP")
    for i,value in ipairs({"All","Unread","New","Draft","Replied","Possible Leads","Archived"}) do
        local option=value; local title=option=="New" and "Needs reply" or option; local item=button(inbox.filterMenu,title,4,-4-(i-1)*40,244,function()
            C.inboxFilter=option; C.inboxPage=1; C.deleteChatKey=nil; filter.label:SetText(title); inbox.filterMenu:Hide(); C.RefreshInbox()
        end); item:SetHeight(36)
    end
    inbox.filterMenu:Hide()
    inbox.newChatButton=button(inbox,"New chat",156,-118,118,C.OpenNewChat)
    inbox.searchSurface=frame("Frame",inbox,252,28); inbox.searchSurface:SetPoint("TOPLEFT",22,-79); C.StyleFrame(inbox.searchSurface,"composer")
    inbox.search=CreateFrame("EditBox",nil,inbox.searchSurface); inbox.search:SetPoint("TOPLEFT",10,0); inbox.search:SetSize(232,28); inbox.search:SetAutoFocus(false); C.StyleText(inbox.search,"body")
    inbox.searchHint=text(inbox.searchSurface,"Search people or messages",10,-7,232,12)
    inbox.search:SetScript("OnTextChanged",function(self) C.inboxSearch=self:GetText(); C.inboxPage=1; inbox.searchHint:SetShown(C.inboxSearch==""); C.RefreshInbox() end)
    inbox.search:SetScript("OnEscapePressed",function(self) self:SetText(""); self:ClearFocus() end)
    inbox.search:SetScript("OnEnterPressed",function()
        local first=inbox.people.pools.person and inbox.people.pools.person[1]
        if first and first:IsShown() and (inbox.people.used.person or 0)>0 then first:GetScript("OnClick")(first) end
    end)
    inbox.scope=button(inbox,"All text",300,-79,170,function()
        inbox.filterMenu:Hide()
        inbox.scopeMenu:SetShown(not inbox.scopeMenu:IsShown())
    end)
    inbox.scopeMenu=frame("Frame",inbox,170,128); inbox.scopeMenu:SetPoint("TOPLEFT",300,-109); inbox.scopeMenu:SetFrameStrata("TOOLTIP")
    for i,mode in ipairs({"All text","People","Messages"}) do
        local selected=mode; local item=button(inbox.scopeMenu,mode,4,-4-(i-1)*40,162,function()
            C.searchScope=selected; inbox.scope.label:SetText(selected); inbox.scopeMenu:Hide(); C.RefreshInbox()
        end); item:SetHeight(36)
    end
    inbox.scopeMenu:Hide()
    inbox.searchArchived=button(inbox,"Archived: off",478,-79,170,function()
        C.includeArchived=not C.includeArchived; inbox.searchArchived.label:SetText(C.includeArchived and "Archived: on" or "Archived: off"); C.RefreshInbox()
    end)
    inbox.dismissPeer=button(inbox,"Dismiss",300,-114,116,function()
        local thread=C.session.threads[C.selected or ""]; if not thread or C.panelPreview then return end
        C.Dismiss(C.session,thread.key)
        C.SaveHistoryThread(C.session,thread); C.RefreshInbox(); C.RefreshFocus()
    end); inbox.dismissPeer:Hide()
    inbox.archivePeer=button(inbox,"Archive",424,-114,116,function()
        if C.panelPreview then return end
        local thread=C.session.threads[C.selected or ""]; if not thread then return end
        local archived=not thread.archived
        if C.ArchiveChat(C.session,thread.key,archived) then
            C.deleteChatKey=nil
            if archived then C.selected=nil else C.inboxFilter="All"; filter.label:SetText("All") end
            C.RefreshFocus(); C.RefreshInbox()
        end
    end); inbox.archivePeer:Hide()
    inbox.deletePeer=button(inbox,"Delete",548,-114,116,function()
        if not C.panelPreview and C.session.threads[C.selected or ""] and not C.session.historyReadOnly then C.deleteChatKey=C.selected; C.RefreshInbox(); inbox.detail.scrollbar:SetValue(0) end
    end); inbox.deletePeer:Hide()
    inbox.people=canvas(inbox,252,520,22,-120); inbox.detail=canvas(inbox,574,330,300,-120)
    inbox.jumpLatest=primary(button(inbox,"Jump to latest",0,0,280,C.JumpToLatest)); inbox.jumpLatest:ClearAllPoints(); inbox.jumpLatest:SetPoint("BOTTOMRIGHT",inbox.detail.scroller,"BOTTOMRIGHT",-20,8); inbox.jumpLatest:Hide()
    local reply=frame("Frame",inbox,574,172); inbox.reply=reply; reply:SetPoint("TOPLEFT",300,-470); C.StyleFrame(reply,"composer")
    reply.recipient=text(reply,"",12,-10,548,13)
    reply.inputBackground=frame("Frame",reply,550,74); C.StyleFrame(reply.inputBackground,"rail"); reply.inputBackground:SetPoint("TOPLEFT",10,-34)
    reply.scroll=CreateFrame("ScrollFrame",nil,reply); reply.scroll:SetPoint("TOPLEFT",12,-36); reply.scroll:SetSize(546,70)
    reply.editor=CreateFrame("EditBox",nil,reply.scroll); reply.editor:SetSize(534,70); reply.editor:SetMultiLine(true); reply.editor:SetAutoFocus(false); reply.editor:SetMaxLetters(1024)
    C.StyleText(reply.editor,"message"); reply.scroll:SetScrollChild(reply.editor)
    reply.editor:SetScript("OnTextChanged",function(self)
        if reply.binding then return end
        local thread=C.session.threads[self.boundKey or ""]
        if thread then thread.draft=self:GetText(); thread.replyError=nil; C.SaveHistoryDraft(C.session,thread); C.uiDirty=true end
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
    local function focusReply(_,mouseButton)
        if mouseButton=="LeftButton" and not C.panelPreview and C.session.threads[reply.editor.boundKey or ""] then reply.editor:SetFocus() end
    end
    reply.inputBackground:EnableMouse(true); reply.inputBackground:SetScript("OnMouseDown",focusReply)
    reply.scroll:EnableMouse(true); reply.scroll:SetScript("OnMouseDown",focusReply)
    reply.send=primary(button(reply,"Send",458,-120,100,C.SendCurrentReply))
    reply.status=text(reply,"",12,-120,434,11); reply:Hide()
    inbox:SetScript("OnHide",function() reply.editor:ClearFocus() end)
    inbox:SetScript("OnUpdate",function(_,elapsed)
        if not C.InboxVisible() then return end
        C.replyTick=(C.replyTick or 0)+elapsed
        if C.replyTick<0.5 then return end; C.replyTick=0
        for _,thread in pairs(C.session.threads) do if not C.CheckReplyTimeout(thread,GetTime()) then C.SaveHistoryThread(C.session,thread) end end
        if C.uiDirty then C.RefreshInbox() else C.UpdateChatRead() end
        C.RefreshComposer()
    end)
    createNewChat(inbox)
    inbox.dragHeader=CreateFrame("Frame",nil,inbox); inbox.dragHeader:SetPoint("TOPLEFT",12,-8); inbox.dragHeader:SetSize(inbox:GetWidth()-350,64)
    inbox.dragHeader:EnableMouse(true); inbox.dragHeader:RegisterForDrag("LeftButton")
    inbox.dragHeader:SetScript("OnDragStart",function() inbox:StartMoving() end)
    inbox.dragHeader:SetScript("OnDragStop",function() inbox:StopMovingOrSizing(); C.SaveInboxPosition(inbox) end)
    inbox:SetResizable(true)
    if inbox.SetResizeBounds then inbox:SetResizeBounds(760,560,1400,1000)
    else if inbox.SetMinResize then inbox:SetMinResize(760,560) end; if inbox.SetMaxResize then inbox:SetMaxResize(1400,1000) end end
    inbox.resizeGrip=button(inbox,"//",0,0,28,function() end); inbox.resizeGrip:ClearAllPoints(); inbox.resizeGrip:SetPoint("BOTTOMRIGHT",-4,4); inbox.resizeGrip:SetHeight(24)
    inbox.moveHint=text(inbox,"Drag header to move · // to resize",0,0,inbox:GetWidth()-370,11); inbox.moveHint:ClearAllPoints(); inbox.moveHint:SetPoint("BOTTOMLEFT",300,10)
    inbox.resizeGrip:SetScript("OnMouseDown",function(_,mouseButton) if mouseButton=="LeftButton" then inbox.resizing=true; inbox:StartSizing("BOTTOMRIGHT") end end)
    local function finishResize()
        if not inbox.resizing then return end
        inbox.resizing=nil; inbox:StopMovingOrSizing()
        C.db.inboxWidth=math.floor(math.max(760,math.min(1400,inbox:GetWidth()))); C.db.inboxHeight=math.floor(math.max(560,math.min(1000,inbox:GetHeight())))
        inbox:SetSize(C.db.inboxWidth,C.db.inboxHeight); C.SaveInboxPosition(inbox); C.ApplyAppearance()
    end
    inbox.resizeGrip:SetScript("OnMouseUp",finishResize)
    inbox:SetScript("OnHide",function() finishResize(); reply.editor:ClearFocus(); inbox.filterMenu:Hide(); inbox.scopeMenu:Hide(); inbox.newChat.recipient:ClearFocus(); inbox.newChat:Hide(); C.deleteChatKey=nil end)
    inbox:SetScript("OnSizeChanged",function(_,w,h) C.LayoutInbox(w,h) end)
    C.LayoutInbox(inbox:GetWidth(),inbox:GetHeight()); inbox:Hide()
    local settings=frame("Frame",UIParent,1220,720); C.settings=settings; settings:SetPoint("CENTER"); settings:SetFrameStrata("DIALOG"); movable(settings); settings.shadow=shadow(settings)
    text(settings,"Converse",24,-22,300,22); text(settings,"SETTINGS  /  YOUR SPACE, YOUR STYLE",24,-58,700,11)
    button(settings,"Setup",890,-22,90,function() C.ShowSetup(1) end)
    button(settings,"Inbox",992,-22,90,function() C.ToggleInbox() end)
    button(settings,"Close",1094,-22,100,function() settings:Hide() end)
    settings.nav=frame("Frame",settings,174,596); settings.nav:SetPoint("TOPLEFT",16,-104); C.StyleFrame(settings.nav,"rail")
    settings.tabs={}; for i,cat in ipairs({"Conversations","Attention","Services","Appearance","Test & Help"}) do settings.tabs[cat]=button(settings.nav,cat,6,-12-(i-1)*44,162,function() C.RenderSettings(cat) end) end
    settings.content=frame("Frame",settings,628,596); settings.content:SetPoint("TOPLEFT",206,-104); C.StyleFrame(settings.content,"rail")
    settings.body=canvas(settings,604,568,220,-118)
    createStylePreview(settings)
    settings:SetScript("OnHide",function() flushEdits(settings.body); if C.choiceMenu then C.choiceMenu:Hide() end end); settings:Hide()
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
    _G.ConverseInbox=inbox; _G.ConverseSettings=settings; _G.ConverseSetup=wizard; _G.ConverseNewChat=inbox.newChat
    for _,name in ipairs({"ConverseInbox","ConverseSettings","ConverseSetup","ConverseNewChat"}) do UISpecialFrames[#UISpecialFrames+1]=name end
end

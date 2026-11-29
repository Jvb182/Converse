local _, C = ...
C.ThemeNames={"Charcoal","Midnight","Light","Parchment","High contrast"}
C.FontNames={"Friz Quadrata","Arial Narrow","Morpheus","Skurri"}
C.PopupStyles={"Glass","Minimal","Spotlight"}
C.PanelStyles={"Messenger","Clean rows"}
-- Game-provided assets; no font downloads, libraries, or external dependencies.
C.Fonts={
    ["Friz Quadrata"]="Fonts\\FRIZQT__.TTF", ["Arial Narrow"]="Fonts\\ARIALN.TTF",
    ["Morpheus"]="Fonts\\MORPHEUS.TTF", ["Skurri"]="Fonts\\skurri.ttf"
}
C.Themes={
    Charcoal={panel={0.035,0.047,0.066},button={0.075,0.10,0.135},border={0.15,0.205,0.26},text={0.91,0.95,0.97},muted={0.60,0.70,0.77},title={0.96,0.99,1},strong={1,0.77,0.35},warning={1,0.35,0.30}},
    Midnight={panel={0.025,0.045,0.12},button={0.07,0.10,0.23},border={0.23,0.32,0.52},text={0.86,0.92,1},muted={0.60,0.72,0.9},title={0.95,0.97,1},strong={1,0.78,0.40},warning={1,0.40,0.43}},
    Light={light=true,panel={0.95,0.97,0.98},button={0.84,0.89,0.91},border={0.44,0.53,0.58},text={0.08,0.13,0.17},muted={0.26,0.34,0.40},title={0.025,0.09,0.13},strong={0.50,0.28,0.02},warning={0.72,0.08,0.06}},
    Parchment={light=true,panel={0.94,0.88,0.74},button={0.84,0.75,0.57},border={0.48,0.38,0.23},text={0.19,0.13,0.07},muted={0.36,0.27,0.17},title={0.13,0.08,0.03},strong={0.50,0.24,0.015},warning={0.68,0.08,0.04}},
    ["High contrast"]={panel={0,0,0},button={0.08,0.08,0.08},border={0.82,0.87,0.9},text={1,1,1},muted={0.86,0.90,0.93},title={1,1,1},strong={1,0.88,0.2},warning={1,0.42,0.4}}
}
-- Additional palettes retain the shared surface and contrast rules. Each has
-- its own background hue, controls, and border; accents remain independent.
local extraThemes={
    {"Obsidian",0.018,0.020,0.025}, {"Slate",0.075,0.095,0.12},
    {"Graphite",0.085,0.085,0.09}, {"Espresso",0.10,0.065,0.045},
    {"Bronze",0.12,0.085,0.04}, {"Ember",0.13,0.055,0.025},
    {"Crimson",0.12,0.025,0.045}, {"Rosewood",0.12,0.055,0.075},
    {"Plum",0.095,0.04,0.10}, {"Amethyst",0.07,0.045,0.14},
    {"Deep sea",0.025,0.065,0.095}, {"Ocean",0.025,0.095,0.12},
    {"Pine",0.025,0.075,0.055}, {"Emerald",0.025,0.11,0.075},
    {"Ivory",0.97,0.95,0.89,true}, {"Linen",0.92,0.90,0.85,true},
    {"Sandstone",0.91,0.85,0.76,true}, {"Rose quartz",0.97,0.88,0.90,true},
    {"Lavender",0.91,0.88,0.97,true}, {"Ice",0.86,0.95,0.98,true}
}
for _,entry in ipairs(extraThemes) do
    local name=entry[1]; local light=entry[5]
    local palette=C.Copy(light and C.Themes.Light or C.Themes.Charcoal)
    palette.panel={entry[2],entry[3],entry[4]}; palette.button={}; palette.border={}
    for i=1,3 do
        palette.button[i]=light and palette.panel[i]*0.89 or palette.panel[i]*0.9+0.065
        palette.border[i]=light and palette.panel[i]*0.52 or palette.panel[i]*0.8+0.19
    end
    C.Themes[name]=palette; C.ThemeNames[#C.ThemeNames+1]=name
end
local accents={teal={0.25,0.85,0.75},blue={0.35,0.65,1},gold={1,0.76,0.34},purple={0.75,0.55,1}}
local lightAccents={teal={0.015,0.36,0.31},blue={0.025,0.28,0.60},gold={0.47,0.28,0.015},purple={0.37,0.13,0.57}}
local function mix(a,b,amount)
    return {a[1]*(1-amount)+b[1]*amount,a[2]*(1-amount)+b[2]*amount,a[3]*(1-amount)+b[3]*amount}
end
local function surfaces(p)
    local accent=p.accent or (p.light and lightAccents.teal or accents.teal)
    p.card=mix(p.panel,p.text,p.light and 0.018 or 0.035)
    p.hover=mix(p.button,p.text,p.light and 0.06 or 0.08)
    p.incomingBubble=mix(p.panel,p.text,p.light and 0.045 or 0.075)
    p.outgoingBubble=mix(p.panel,accent,p.light and 0.14 or 0.22)
    p.panelRail=mix(p.panel,{0,0,0},p.light and 0.035 or 0.24)
    p.composer=mix(p.panel,p.text,p.light and 0.02 or 0.045)
    p.shadow={0,0,0,p.light and 0.20 or 0.42}
    p.hairline=mix(p.border,p.panel,0.45)
    p.incomingEdge=mix(p.border,p.incomingBubble,0.50)
    p.outgoingEdge=mix(p.outgoingBubble,accent,p.light and 0.32 or 0.38)
    p.active=mix(p.panel,accent,p.light and 0.18 or 0.23)
    p.primary=C.Copy(accent)
    local function channel(v) return v<=0.04045 and v/12.92 or ((v+0.055)/1.055)^2.4 end
    local luminance=0.2126*channel(accent[1])+0.7152*channel(accent[2])+0.0722*channel(accent[3])
    p.onAccent=luminance>0.179 and {0,0,0} or {1,1,1}
    p.incomingText=C.Copy(p.text); p.outgoingText=C.Copy(p.text)
    return p
end
for _,palette in pairs(C.Themes) do surfaces(palette) end
function C.GetPalette(theme,accent)
    local palette=C.Copy(C.Themes[theme] or C.Themes.Charcoal)
    palette.accent=C.Copy((palette.light and lightAccents or accents)[accent] or accents.teal)
    return surfaces(palette)
end
function C.Palette()
    local db=C.db or C.defaults; local p=C.GetPalette(db.theme,db.accent)
    if db.useCustomColors then
        p.panel=C.Copy(db.customBackground); p.text=C.Copy(db.customText); p.title=C.Copy(db.customText)
        p.border=C.Copy(db.customBorder); p.accent=C.Copy(db.customAccent)
        -- Derive readable secondary surfaces from the same chosen palette.
        p.muted={}; p.button={}
        for i=1,3 do p.muted[i]=p.text[i]*0.78+p.panel[i]*0.22; p.button[i]=p.panel[i]*0.86+p.text[i]*0.14 end
    end
    return surfaces(p)
end
function C.SurfaceColor(role)
    local p=C.Palette()
    local tokens={messageIn="incomingBubble",messageOut="outgoingBubble",rail="panelRail",avatar="outgoingBubble",flat="panel"}
    return p[tokens[role] or role] or p.panel
end
function C.LayoutGap(compact,comfortable)
    return (C.db or C.defaults).density=="Compact" and compact or comfortable
end
function C.FontSpec(role)
    local db=C.db or C.defaults
    local sizes={body=db.baseFontSize,button=db.baseFontSize,small=db.smallFontSize,meta=db.smallFontSize,accent=db.baseFontSize,onAccent=db.baseFontSize,title=db.titleFontSize,section=db.baseFontSize+2,message=db.fontSize,focus=db.focusFontSize}
    local outlines={None="",Outline="OUTLINE",["Thick outline"]="THICKOUTLINE"}
    local sample=type(role)=="string" and role:match("^font:(.+)$")
    return C.Fonts[sample or db.fontFace] or C.Fonts["Friz Quadrata"],sizes[role] or db.baseFontSize,outlines[db.fontOutline] or ""
end
local frames=setmetatable({},{__mode="k"})
local texts=setmetatable({},{__mode="k"})
local function paintFrame(f,role)
    local db=C.db or C.defaults; local p=C.Palette()
    local tokens={button="button",card="card",messageIn="incomingBubble",messageOut="outgoingBubble",rail="panelRail",composer="composer",shadow="shadow",primary="primary",active="active",avatar="outgoingBubble",flat="panel"}
    local color=p[tokens[role] or "panel"]
    if role=="card" then color=db.popupStyle=="Minimal" and p.panel or db.popupStyle=="Spotlight" and p.outgoingBubble or p.card end
    if (role=="messageIn" or role=="messageOut") and db.panelStyle=="Clean rows" then color=p.panel end
    if f.SetBackdrop then
        local border=(role=="shadow" or role=="flat" or role=="primary" or role=="active") and 0 or db.borderWidth or 1
        f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile=border>0 and "Interface\\Buttons\\WHITE8X8" or nil,edgeSize=math.max(1,border)})
    end
    local alpha=role=="flat" and 0 or role=="shadow" and p.shadow[4] or role=="card" and db.opacity or role=="composer" and db.composerOpacity or (role=="messageIn" or role=="messageOut") and db.messageOpacity or (role=="button" or role=="primary" or role=="active" or role=="avatar") and 1 or db.panelOpacity
    if role=="shadow" then
        local parent=f.GetParent and f:GetParent()
        local notification=parent and (parent==C.focus or C.settings and C.settings.studio and parent==C.settings.studio.card)
        alpha=alpha*(notification and db.opacity or db.panelOpacity)
    end
    if f.SetBackdropColor then f:SetBackdropColor(color[1],color[2],color[3],alpha) end
    local edge=role=="card" and f.shapeAccent or role=="messageIn" and p.incomingEdge or (role=="messageOut" or role=="avatar") and p.outgoingEdge or role=="card" and db.popupStyle=="Spotlight" and p.accent or p.hairline
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(edge[1],edge[2],edge[3],1) end
    if C.PaintShape then C.PaintShape(f,role,color,edge,alpha,(role=="shadow" or role=="flat" or role=="primary" or role=="active") and 0 or db.borderWidth) end
    if (role=="button" or role=="flat" or role=="primary" or role=="active") and f.SetHighlightTexture and f.GetHighlightTexture then
        f:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
        local highlight=f:GetHighlightTexture()
        if highlight and highlight.SetVertexColor then highlight:SetVertexColor(p.hover[1],p.hover[2],p.hover[3],p.light and 0.16 or 0.28) end
    end
end
local function paintText(f,role)
    local db=C.db or C.defaults; local p=C.Palette(); local path,size,flags=C.FontSpec(role)
    if f.SetFont then
        local ok,result=pcall(f.SetFont,f,path,size,flags)
        if not ok or result==false then f:SetFont(STANDARD_TEXT_FONT or C.Fonts["Friz Quadrata"],size,flags) end
    end
    local color=((role=="small" or role=="meta") and p.muted or role=="accent" and p.accent or role=="onAccent" and p.onAccent or (role=="title" or role=="section") and p.title or p.text)
    if f.SetTextColor then f:SetTextColor(color[1],color[2],color[3],1) end
    if f.SetSpacing then f:SetSpacing(db.lineSpacing) end
    local shadow=db.fontShadow and role~="onAccent"
    if f.SetShadowOffset then f:SetShadowOffset(shadow and 1 or 0,shadow and -1 or 0) end
    if f.SetShadowColor then f:SetShadowColor(0,0,0,shadow and (p.light and 0.18 or 0.85) or 0) end
end
function C.StyleFrame(f,role)
    frames[f]=role or "panel"; paintFrame(f,frames[f]); return f
end
function C.StyleText(f,role)
    texts[f]=role or "body"; paintText(f,texts[f]); return f
end
function C.ApplyAppearance()
    for f,role in pairs(frames) do paintFrame(f,role) end
    for f,role in pairs(texts) do paintText(f,role) end
    local db=C.db or C.defaults
    local function fitPanel(panel,wanted)
        if not panel or not panel.SetScale then return end
        local scale=wanted
        if UIParent and UIParent.GetWidth and UIParent.GetHeight then
            local w,h=UIParent:GetWidth(),UIParent:GetHeight()
            if w>100 and h>100 and panel:GetWidth()>0 and panel:GetHeight()>0 then scale=math.min(scale,(w-32)/panel:GetWidth(),(h-32)/panel:GetHeight()) end
        end
        panel:SetScale(math.max(0.1,scale))
    end
    if C.focus and C.focus.SetScale then C.focus:SetScale(db.scale); if C.focus.SetAlpha then C.focus:SetAlpha(db.notificationAlpha) end end
    if C.inbox and C.inbox.SetAlpha then C.inbox:SetAlpha(db.chatAlpha) end
    fitPanel(C.inbox,db.inboxScale); fitPanel(C.settings,db.settingsScale); fitPanel(C.wizard,db.settingsScale)
    if C.RefreshStylePreview then C.RefreshStylePreview() end
    if C.panelPreview and C.RefreshInbox then C.RefreshInbox() end
end
-- Native color picker: modern Forever first; older API retained for compatibility.
function C.OpenAppearanceColor(key)
    local db=C.db; if not db or type(db[key])~="table" or not ColorPickerFrame then return false end
    local colorKeys={"customBackground","customText","customBorder","customAccent"}
    local allowed=false; for _,name in ipairs(colorKeys) do if name==key then allowed=true end end
    if not allowed then return false end
    local previous={useCustomColors=db.useCustomColors}
    for _,name in ipairs(colorKeys) do previous[name]=C.Copy(db[name]) end
    if not db.useCustomColors then
        local palette=C.Palette()
        db.customBackground=C.Copy(palette.panel); db.customText=C.Copy(palette.text)
        db.customBorder=C.Copy(palette.border); db.customAccent=C.Copy(palette.accent)
    end
    db.useCustomColors=true
    local old=C.Copy(db[key]); local picker=ColorPickerFrame
    C.ApplyAppearance(); C.layoutDirty=true
    local function update()
        local r,g,b=picker:GetColorRGB(); db[key]={r,g,b}; C.ApplyAppearance()
        if C.RefreshFocus then C.RefreshFocus() end
    end
    local function cancel()
        db.useCustomColors=previous.useCustomColors
        for _,name in ipairs(colorKeys) do db[name]=C.Copy(previous[name]) end
        C.ApplyAppearance(); C.layoutDirty=true; if C.RefreshFocus then C.RefreshFocus() end
    end
    if picker.SetupColorPickerAndShow then
        picker:SetupColorPickerAndShow({r=old[1],g=old[2],b=old[3],hasOpacity=false,swatchFunc=update,cancelFunc=cancel})
    else
        picker.hasOpacity=false; picker.func=update; picker.cancelFunc=cancel
        picker:Hide(); picker:SetColorRGB(old[1],old[2],old[3]); picker:Show()
    end
    return true
end

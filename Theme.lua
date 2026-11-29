local _, C = ...
C.ThemeNames={"Charcoal","Midnight","Light","Parchment","High contrast"}
C.FontNames={"Friz Quadrata","Arial Narrow","Morpheus","Skurri"}
-- Game-provided assets; no font downloads, libraries, or external dependencies.
C.Fonts={
    ["Friz Quadrata"]="Fonts\\FRIZQT__.TTF", ["Arial Narrow"]="Fonts\\ARIALN.TTF",
    ["Morpheus"]="Fonts\\MORPHEUS.TTF", ["Skurri"]="Fonts\\skurri.ttf"
}
C.Themes={
    Charcoal={panel={0.045,0.06,0.08},button={0.08,0.11,0.14},border={0.20,0.28,0.32},text={0.91,0.95,0.97},muted={0.65,0.75,0.79},title={0.96,0.99,1},strong={1,0.77,0.35},warning={1,0.35,0.30}},
    Midnight={panel={0.025,0.045,0.12},button={0.07,0.10,0.23},border={0.23,0.32,0.52},text={0.86,0.92,1},muted={0.60,0.72,0.9},title={0.95,0.97,1},strong={1,0.78,0.40},warning={1,0.40,0.43}},
    Light={light=true,panel={0.95,0.97,0.98},button={0.84,0.89,0.91},border={0.44,0.53,0.58},text={0.08,0.13,0.17},muted={0.26,0.34,0.40},title={0.025,0.09,0.13},strong={0.50,0.28,0.02},warning={0.72,0.08,0.06}},
    Parchment={light=true,panel={0.94,0.88,0.74},button={0.84,0.75,0.57},border={0.48,0.38,0.23},text={0.19,0.13,0.07},muted={0.36,0.27,0.17},title={0.13,0.08,0.03},strong={0.50,0.24,0.015},warning={0.68,0.08,0.04}},
    ["High contrast"]={panel={0,0,0},button={0.08,0.08,0.08},border={0.82,0.87,0.9},text={1,1,1},muted={0.86,0.90,0.93},title={1,1,1},strong={1,0.88,0.2},warning={1,0.42,0.4}}
}
local accents={teal={0.25,0.85,0.75},blue={0.35,0.65,1},gold={1,0.76,0.34},purple={0.75,0.55,1}}
local lightAccents={teal={0.015,0.36,0.31},blue={0.025,0.28,0.60},gold={0.47,0.28,0.015},purple={0.37,0.13,0.57}}
function C.GetPalette(theme,accent)
    local palette=C.Copy(C.Themes[theme] or C.Themes.Charcoal)
    palette.accent=C.Copy((palette.light and lightAccents or accents)[accent] or accents.teal)
    return palette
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
    return p
end
function C.LayoutGap(compact,comfortable)
    return (C.db or C.defaults).density=="Compact" and compact or comfortable
end
function C.FontSpec(role)
    local db=C.db or C.defaults
    local sizes={body=db.baseFontSize,button=db.baseFontSize,small=db.smallFontSize,title=db.titleFontSize,section=db.baseFontSize+2,message=db.fontSize,focus=db.focusFontSize}
    local outlines={None="",Outline="OUTLINE",["Thick outline"]="THICKOUTLINE"}
    return C.Fonts[db.fontFace] or C.Fonts["Friz Quadrata"],sizes[role] or db.baseFontSize,outlines[db.fontOutline] or ""
end
local frames=setmetatable({},{__mode="k"})
local texts=setmetatable({},{__mode="k"})
local function paintFrame(f,role)
    local db=C.db or C.defaults; local p=C.Palette(); local color=role=="button" and p.button or p.panel
    if f.SetBackdrop then
        local border=db.borderWidth or 1
        f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile=border>0 and "Interface\\Buttons\\WHITE8X8" or nil,edgeSize=math.max(1,border)})
    end
    if f.SetBackdropColor then f:SetBackdropColor(color[1],color[2],color[3],role=="card" and db.opacity or role=="button" and 1 or db.panelOpacity) end
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(p.border[1],p.border[2],p.border[3],1) end
end
local function paintText(f,role)
    local db=C.db or C.defaults; local p=C.Palette(); local path,size,flags=C.FontSpec(role)
    if f.SetFont then
        local ok,result=pcall(f.SetFont,f,path,size,flags)
        if not ok or result==false then f:SetFont(STANDARD_TEXT_FONT or C.Fonts["Friz Quadrata"],size,flags) end
    end
    local color=(role=="small" and p.muted or (role=="title" or role=="section") and p.title or p.text)
    if f.SetTextColor then f:SetTextColor(color[1],color[2],color[3],1) end
    if f.SetSpacing then f:SetSpacing(db.lineSpacing) end
    if f.SetShadowOffset then f:SetShadowOffset(db.fontShadow and 1 or 0,db.fontShadow and -1 or 0) end
    if f.SetShadowColor then f:SetShadowColor(0,0,0,db.fontShadow and (p.light and 0.18 or 0.85) or 0) end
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
    if C.focus and C.focus.SetScale then C.focus:SetScale(db.scale) end
    if C.inbox and C.inbox.SetScale then C.inbox:SetScale(db.inboxScale) end
    if C.settings and C.settings.SetScale then C.settings:SetScale(db.settingsScale) end
    if C.wizard and C.wizard.SetScale then C.wizard:SetScale(db.settingsScale) end
end
-- Native color picker: modern Forever first; older API retained for compatibility.
function C.OpenAppearanceColor(key)
    local db=C.db; if not db or type(db[key])~="table" or not ColorPickerFrame then return false end
    local old=C.Copy(db[key]); local picker=ColorPickerFrame
    local function update()
        local r,g,b=picker:GetColorRGB(); db[key]={r,g,b}; C.ApplyAppearance()
        if C.RefreshFocus then C.RefreshFocus() end
    end
    local function cancel() db[key]=C.Copy(old); C.ApplyAppearance(); if C.RefreshFocus then C.RefreshFocus() end end
    if picker.SetupColorPickerAndShow then
        picker:SetupColorPickerAndShow({r=old[1],g=old[2],b=old[3],hasOpacity=false,swatchFunc=update,cancelFunc=cancel})
    else
        picker.hasOpacity=false; picker.func=update; picker.cancelFunc=cancel
        picker:Hide(); picker:SetColorRGB(old[1],old[2],old[3]); picker:Show()
    end
    return true
end

local _, C = ...
C.AppearanceKeys={"popupStyle","panelStyle","popupShape","chatShape","chatAlpha","notificationAlpha","messageOpacity","composerOpacity","theme","fontFace","fontOutline","fontShadow","baseFontSize","smallFontSize","titleFontSize","focusFontSize","fontSize","lineSpacing","panelOpacity","opacity","scale","inboxScale","settingsScale","density","borderWidth","useCustomColors","customBackground","customText","customBorder","customAccent","accent","width","duration","locked","showOriginal","pauseHover"}
local function refreshStyle()
    local body=C.settings and C.settings.body
    local scroll=body and body.scroller:GetVerticalScroll() or 0
    C.ApplyAppearance()
    if C.RefreshFocus then C.RefreshFocus() end
    if C.RenderSettings then C.RenderSettings("Appearance") end
    if body then body.scrollbar:SetValue(math.min(scroll,math.max(0,body:GetHeight()-body.viewHeight))) end
end
function C.CustomizeThemeColors()
    local palette=C.GetPalette(C.db.theme,C.db.accent)
    C.db.customBackground=C.Copy(palette.panel); C.db.customText=C.Copy(palette.text)
    C.db.customBorder=C.Copy(palette.border); C.db.customAccent=C.Copy(palette.accent)
    C.db.useCustomColors=true; refreshStyle()
end
function C.UseThemeColors()
    C.db.useCustomColors=false; refreshStyle()
end
function C.ResetAppearance()
    for _,key in ipairs(C.AppearanceKeys) do C.db[key]=C.Copy(C.defaults[key]) end
    C.ApplyAppearance()
    if C.RefreshFocus then C.RefreshFocus() end
    if C.RefreshInbox then C.RefreshInbox() end
    if C.RenderSettings then C.RenderSettings("Appearance") end
end
function C.AppearanceSettings(body,W)
    local section=function(title) if W.section then return W.section(body,title) end; W.label(body,title); return true end
    W.label(body,"Appearance studio")
    W.rowButton(body,"Apply modern default look",function()
        local look={theme="Charcoal",fontFace="Arial Narrow",fontOutline="None",popupStyle="Glass",panelStyle="Messenger",baseFontSize=13,smallFontSize=11,titleFontSize=22,focusFontSize=14,fontSize=14,density="Comfortable",useCustomColors=false,borderWidth=1,panelOpacity=0.98,opacity=0.96}
        look.popupShape="Rounded"; look.chatShape="Pill bubbles"; look.chatAlpha=1; look.notificationAlpha=1; look.messageOpacity=1; look.composerOpacity=1
        for key,value in pairs(look) do C.db[key]=value end
        C.ApplyAppearance(); if C.RefreshFocus then C.RefreshFocus() end
        if C.RenderSettings then C.RenderSettings("Appearance") end
        if C.RefreshStylePreview then C.RefreshStylePreview() end
    end)
    W.rowButton(body,"Apply warm gold look",function()
        local look={theme="Charcoal",accent="gold",fontFace="Friz Quadrata",fontOutline="None",popupStyle="Glass",panelStyle="Messenger",useCustomColors=true,borderWidth=1,
            customBackground={0.075,0.065,0.05},customBorder={0.42,0.32,0.17},customText={0.94,0.92,0.86},customAccent={1,0.76,0.34}}
        look.popupShape="Soft corners"; look.chatShape="Soft corners"; look.chatAlpha=1; look.notificationAlpha=1; look.messageOpacity=1; look.composerOpacity=1
        for key,value in pairs(look) do C.db[key]=C.Copy(value) end
        refreshStyle()
    end)
    W.label(body,"Choose the shape of your conversations, then their colors and typography. Your notification popup and full chat panel have separate layouts. Open a menu to pick a style. Drag sliders to tune it; both samples update immediately.",true)
    if section("Layouts") then
    W.choice(body,"Notification popup","popupStyle",C.PopupStyles)
    W.choice(body,"Notification shape","popupShape",{"Square","Soft corners","Rounded","Capsule"})
    W.label(body,"Glass: layered slate. Minimal: quieter, compact framing. Spotlight: a bolder accent for the conversation in focus.",true)
    W.rowButton(body,"Preview my notification popup",C.Preview)
    W.choice(body,"Full chat panel","panelStyle",C.PanelStyles)
    W.choice(body,"Chat window and bubble shape","chatShape",{"Square","Soft corners","Rounded","Pill bubbles"})
    W.label(body,"Messenger separates incoming and outgoing messages into bubbles. Clean rows gives you a simpler transcript.",true)
    W.rowButton(body,"Preview my chat panel",function()
        if C.PreviewChatPanel then C.PreviewChatPanel(true)
        elseif C.inbox then C.inbox:Show(); if C.RefreshInbox then C.RefreshInbox() end end
    end)
    W.label(body,"Both samples stay visible on the right while you edit. Preview my chat panel opens the full-size sample too; drag it alongside settings. Samples cannot send or change your conversations.",true)
    end
    if section("Colors and font") then
    W.choice(body,"Theme","theme",C.ThemeNames)
    W.choice(body,"Font family","fontFace",C.FontNames)
    W.choice(body,"Conversation accent","accent",{"teal","blue","gold","purple"})
    W.rowButton(body,"Preview a sample conversation card",C.Preview)
    end
    if section("Typography") then
    W.label(body,"Interface = controls and labels. Messages, headings, and metadata have their own sizes so you can balance readability and space.",true)
    W.step(body,"Interface text","baseFontSize",11,18,1)
    W.step(body,"Conversation messages","fontSize",11,22,1)
    W.step(body,"Card message and headline","focusFontSize",11,20,1)
    W.step(body,"Window titles","titleFontSize",16,26,1)
    W.step(body,"Times and secondary text","smallFontSize",10,16,1)
    W.choice(body,"Text outline","fontOutline",{"None","Outline","Thick outline"})
    W.check(body,"Soft text shadow","fontShadow")
    W.step(body,"Line spacing","lineSpacing",0,10,1)
    end
    if section("Windows and spacing") then
    W.choice(body,"Layout density","density",{"Comfortable","Compact"})
    W.step(body,"Inbox scale","inboxScale",0.7,1.5,0.05,"%.2f")
    W.step(body,"Settings and setup scale","settingsScale",0.7,1.5,0.05,"%.2f")
    W.step(body,"Border thickness","borderWidth",0,3,1)
    end
    if section("Transparency") then
    W.label(body,"Lower opacity is more transparent. Background controls keep text solid; whole-window controls fade everything, including text. Whole-window opacity stops at 20% so the window remains findable.",true)
    W.step(body,"Whole chat window opacity","chatAlpha",.2,1,.05,"%.2f")
    W.step(body,"Whole notification opacity","notificationAlpha",.2,1,.05,"%.2f")
    W.step(body,"Window background opacity","panelOpacity",0,1,.05,"%.2f")
    W.step(body,"Message bubble opacity","messageOpacity",0,1,.05,"%.2f")
    W.step(body,"Reply box opacity","composerOpacity",0,1,.05,"%.2f")
    W.step(body,"Notification background opacity","opacity",0,1,.05,"%.2f")
    end
    if section("Focus card") then
    W.label(body,"Drag the sample to position it. Your live conversations stay in the inbox while you preview.",true)
    W.label(body,"Drag the // corner on the floating notification to resize it. Its height follows the text. These size presets are starting points; sliders allow finer changes.",true)
    for _,entry in ipairs({{"Small notification",320,.8},{"Medium notification",380,1},{"Large notification",460,1.2}}) do
        local preset=entry; W.rowButton(body,preset[1],function() C.db.width=preset[2]; C.db.scale=preset[3]; refreshStyle() end)
    end
    W.step(body,"Card scale","scale",0.65,1.6,0.05,"%.2f")
    W.step(body,"Card width","width",300,520,20)
    W.step(body,"Card duration (seconds)","duration",4,60,2)
    W.check(body,"Lock card position","locked")
    W.check(body,"Show the original message on the card","showOriginal")
    W.check(body,"Pause the card timer while hovered","pauseHover")
    W.rowButton(body,"Reset card position",C.ResetPosition)
    end
    if section("Custom colors") then
    W.label(body,C.db.useCustomColors and "Custom colors are active over the theme. To see a different theme's colors, choose Use theme colors below." or "Theme colors are active. Customize starts from your selected theme, so enabling it keeps the same look.",true)
    W.rowButton(body,"Customize current theme colors",C.CustomizeThemeColors)
    W.rowButton(body,"Use theme colors (turn overrides off)",C.UseThemeColors)
    W.label(body,"Choose any color to customize your look. The picker activates custom colors and previews changes live; Cancel restores your previous look.",true)
    for _,entry in ipairs({{"Window background","customBackground"},{"Primary text","customText"},{"Borders","customBorder"},{"Conversation accent","customAccent"}}) do
        local title,key=entry[1],entry[2]
        W.rowButton(body,"Choose color: "..title,function() C.OpenAppearanceColor(key) end)
    end
    end
    if section("Reset this look") then
    W.label(body,"Restores all appearance defaults. Your services, attention rules, conversations, and card position are kept.",true)
    W.rowButton(body,"Reset appearance to defaults",C.ResetAppearance)
    end
end

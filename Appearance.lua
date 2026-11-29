local _, C = ...
C.AppearanceKeys={"popupStyle","panelStyle","theme","fontFace","fontOutline","fontShadow","baseFontSize","smallFontSize","titleFontSize","focusFontSize","fontSize","lineSpacing","panelOpacity","opacity","scale","inboxScale","settingsScale","density","borderWidth","useCustomColors","customBackground","customText","customBorder","customAccent","accent","width","duration","locked","showOriginal","pauseHover"}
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
    W.label(body,"Your style, everywhere")
    W.rowButton(body,"Apply modern default look",function()
        local look={theme="Charcoal",fontFace="Arial Narrow",fontOutline="None",popupStyle="Glass",panelStyle="Messenger",baseFontSize=13,smallFontSize=11,titleFontSize=22,focusFontSize=14,fontSize=14,density="Comfortable",useCustomColors=false,borderWidth=1,panelOpacity=0.98,opacity=0.96}
        for key,value in pairs(look) do C.db[key]=value end
        C.ApplyAppearance(); if C.RefreshFocus then C.RefreshFocus() end
        if C.RenderSettings then C.RenderSettings("Appearance") end
        if C.PreviewChatPanel then C.PreviewChatPanel() end
    end)
    W.label(body,"Choose the shape of your conversations, then their colors and typography. Your notification popup and full chat panel have separate layouts. Click a choice to try the next option.",true)
    W.label(body,"Layouts")
    W.choice(body,"Notification popup","popupStyle",C.PopupStyles)
    W.label(body,"Glass: layered slate. Minimal: quieter, compact framing. Spotlight: a bolder accent for the conversation in focus.",true)
    W.rowButton(body,"Preview my notification popup",C.Preview)
    W.choice(body,"Full chat panel","panelStyle",C.PanelStyles)
    W.label(body,"Messenger separates incoming and outgoing messages into bubbles. Clean rows gives you a simpler transcript.",true)
    W.rowButton(body,"Preview my chat panel",function()
        if C.PreviewChatPanel then C.PreviewChatPanel()
        elseif C.inbox then C.inbox:Show(); if C.RefreshInbox then C.RefreshInbox() end end
    end)
    W.label(body,"Colors and font")
    W.choice(body,"Theme","theme",C.ThemeNames)
    W.choice(body,"Font family","fontFace",C.FontNames)
    W.choice(body,"Conversation accent","accent",{"teal","blue","gold","purple"})
    W.rowButton(body,"Preview a sample conversation card",C.Preview)
    W.label(body,"Typography")
    W.label(body,"Interface = controls and labels. Messages, headings, and metadata have their own sizes so you can balance readability and space.",true)
    W.step(body,"Interface text","baseFontSize",11,18,1)
    W.step(body,"Conversation messages","fontSize",11,22,1)
    W.step(body,"Card message and headline","focusFontSize",11,20,1)
    W.step(body,"Window titles","titleFontSize",16,26,1)
    W.step(body,"Times and secondary text","smallFontSize",10,16,1)
    W.choice(body,"Text outline","fontOutline",{"None","Outline","Thick outline"})
    W.check(body,"Soft text shadow","fontShadow")
    W.step(body,"Line spacing","lineSpacing",0,10,1)
    W.label(body,"Windows and spacing")
    W.choice(body,"Layout density","density",{"Comfortable","Compact"})
    W.step(body,"Inbox scale","inboxScale",0.7,1.5,0.05,"%.2f")
    W.step(body,"Settings and setup scale","settingsScale",0.7,1.5,0.05,"%.2f")
    W.step(body,"Window background opacity","panelOpacity",0.55,1,0.05,"%.2f")
    W.step(body,"Border thickness","borderWidth",0,3,1)
    W.label(body,"Focus card")
    W.label(body,"Drag the sample to position it. Your live conversations stay in the inbox while you preview.",true)
    W.step(body,"Card scale","scale",0.65,1.6,0.05,"%.2f")
    W.step(body,"Card width","width",300,520,20)
    W.step(body,"Card background opacity","opacity",0.5,1,0.05,"%.2f")
    W.step(body,"Card duration (seconds)","duration",4,60,2)
    W.check(body,"Lock card position","locked")
    W.check(body,"Show the original message on the card","showOriginal")
    W.check(body,"Pause the card timer while hovered","pauseHover")
    W.rowButton(body,"Reset card position",C.ResetPosition)
    W.label(body,"Custom colors")
    W.label(body,C.db.useCustomColors and "Custom colors are active over the theme. To see a different theme's colors, choose Use theme colors below." or "Theme colors are active. Customize starts from your selected theme, so enabling it keeps the same look.",true)
    W.rowButton(body,"Customize current theme colors",C.CustomizeThemeColors)
    W.rowButton(body,"Use theme colors (turn overrides off)",C.UseThemeColors)
    W.label(body,"Choose a color after customizing. The picker previews changes live; Cancel restores the previous color.",true)
    for _,entry in ipairs({{"Window background","customBackground"},{"Primary text","customText"},{"Borders","customBorder"},{"Conversation accent","customAccent"}}) do
        local title,key=entry[1],entry[2]
        W.rowButton(body,"Choose color: "..title,function() C.OpenAppearanceColor(key) end)
    end
    W.label(body,"Reset this look")
    W.label(body,"Restores all appearance defaults. Your services, attention rules, conversations, and card position are kept.",true)
    W.rowButton(body,"Reset appearance to defaults",C.ResetAppearance)
end

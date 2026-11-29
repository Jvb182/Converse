local _, C = ...
C.AppearanceKeys={"theme","fontFace","fontOutline","fontShadow","baseFontSize","smallFontSize","titleFontSize","focusFontSize","fontSize","lineSpacing","panelOpacity","opacity","scale","inboxScale","settingsScale","density","borderWidth","useCustomColors","customBackground","customText","customBorder","customAccent","accent","width","duration","locked","showOriginal","pauseHover"}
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
    W.label(body,"Choose a theme and font, then tune the details below. Changes apply immediately to your card, inbox, and settings. Click a choice to try the next option.",true)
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

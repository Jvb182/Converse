-- Appearance uses the actual preference/palette/styling modules. No live font
-- rendering or native WoW color picker is claimed by these offline checks.
local C={}; assert(loadfile("Core.lua"))("Converse",C)
assert(loadfile("Theme.lua"))("Converse",C); assert(loadfile("Appearance.lua"))("Converse",C)
local count=0
local function check(value,message) assert(value,message); count=count+1 end
local function eq(a,b,message) check(a==b,message..": expected "..tostring(b)..", got "..tostring(a)) end
local db=C.Preferences({theme="invalid",fontFace="invalid",fontOutline="invalid",density="invalid",baseFontSize=999,smallFontSize=1,titleFontSize="bad",lineSpacing=-8,inboxScale=999,settingsScale=0.1,panelOpacity=0/0,customBackground={-2,2,"bad"},fontShadow="yes"})
eq(db.theme,"Charcoal","unknown theme safely defaults")
eq(db.fontFace,"Friz Quadrata","unknown font safely defaults")
eq(db.fontOutline,"None","unknown outline safely defaults")
eq(db.density,"Comfortable","unknown density safely defaults")
eq(db.baseFontSize,18,"interface size bounded")
eq(db.smallFontSize,10,"metadata size bounded")
eq(db.titleFontSize,20,"invalid title safely defaults")
eq(db.lineSpacing,0,"line spacing bounded")
eq(db.inboxScale,1.5,"inbox scale bounded")
eq(db.settingsScale,0.7,"settings scale bounded")
eq(db.panelOpacity,0.98,"NaN safely defaults")
eq(db.customBackground[1],0,"color minimum bounded"); eq(db.customBackground[2],1,"color maximum bounded")
eq(db.customBackground[3],C.defaults.customBackground[3],"invalid color safely defaults")
eq(db.fontShadow,true,"invalid shadow safely defaults")
C.db=C.Preferences({})
eq(#C.ThemeNames,5,"five themes provided"); eq(#C.FontNames,4,"four stock fonts provided")
local function luminance(color)
    local function channel(v) return v<=0.04045 and v/12.92 or ((v+0.055)/1.055)^2.4 end
    return 0.2126*channel(color[1])+0.7152*channel(color[2])+0.0722*channel(color[3])
end
for _,name in ipairs(C.ThemeNames) do
    local palette=C.GetPalette(name,"teal")
    local a,b=luminance(palette.panel),luminance(palette.text)
    local contrast=(math.max(a,b)+0.05)/(math.min(a,b)+0.05)
    check(contrast>=7,name.." primary text contrast exceeds7:1")
    for _,role in ipairs({"panel","button","border","text","muted","title","strong","warning","accent"}) do
        local color=palette[role]; check(color and #color==3,name.." palette provides "..role)
    end
end
local first=C.GetPalette("Charcoal","teal"); first.text[1]=0
check(C.GetPalette("Charcoal","teal").text[1]>0,"palette callers cannot mutate theme definitions")
C.db.theme="Light"; check(C.Palette().light,"light palette selected")
C.db.useCustomColors=true; C.db.customBackground={0.2,0.3,0.4}; C.db.customText={0.9,0.8,0.7}
eq(C.Palette().panel[1],0.2,"manual background overrides theme")
eq(C.Palette().text[3],0.7,"manual primary text overrides theme")
C.db.customBorder={0.12,0.23,0.34}; C.db.customAccent={0.67,0.78,0.89}
eq(C.Palette().border[2],0.23,"manual border overrides theme")
eq(C.Palette().accent[3],0.89,"manual accent overrides theme")
check(C.Palette().button[1]~=C.Palette().panel[1],"manual button surface derived separately")
C.db.density="Compact"; eq(C.LayoutGap(4,10),4,"compact density changes measured spacing")
C.db.density="Comfortable"; eq(C.LayoutGap(4,10),10,"comfortable density changes measured spacing")
local function widget()
    local f={fontCalls=0}
    function f:SetBackdrop(v) self.backdrop=v end
    function f:SetBackdropColor(...) self.background={...} end
    function f:SetBackdropBorderColor(...) self.border={...} end
    function f:SetFont(path,size,flags) self.fontCalls=self.fontCalls+1; self.font={path,size,flags}; return true end
    function f:SetTextColor(...) self.color={...} end
    function f:SetSpacing(v) self.spacing=v end
    function f:SetShadowOffset(...) self.shadow={...} end
    function f:SetShadowColor(...) self.shadowColor={...} end
    function f:SetScale(v) self.scale=v end
    return f
end
C.db=C.Preferences({fontFace="Arial Narrow",fontOutline="Outline",baseFontSize=16,fontSize=21,focusFontSize=19,titleFontSize=25,smallFontSize=12,lineSpacing=6,panelOpacity=0.8,opacity=0.65})
local title,body,message,cardText,metadata=widget(),widget(),widget(),widget(),widget()
C.StyleText(title,"title"); C.StyleText(body,"body"); C.StyleText(message,"message"); C.StyleText(cardText,"focus"); C.StyleText(metadata,"small")
eq(title.font[2],25,"title size independent"); eq(body.font[2],16,"interface size independent")
eq(message.font[2],21,"message size independent"); eq(cardText.font[2],19,"card size independent")
eq(metadata.font[2],12,"metadata size independent"); eq(body.font[1],"Fonts\\ARIALN.TTF","chosen stock font used")
eq(body.font[3],"OUTLINE","outline applied"); eq(body.spacing,6,"line spacing applied")
local panel,card,button=widget(),widget(),widget(); C.StyleFrame(panel,"panel"); C.StyleFrame(card,"card"); C.StyleFrame(button,"button")
eq(panel.background[4],0.8,"panel opacity independent"); eq(card.background[4],0.65,"card opacity independent")
eq(button.background[4],1,"button surface opaque for legibility")
C.focus=widget(); C.inbox=widget(); C.settings=widget(); C.wizard=widget()
C.db.inboxScale=1.2; C.db.settingsScale=0.9; C.db.scale=1.1; C.db.theme="Parchment"; C.db.fontShadow=false; C.db.borderWidth=0
local before=body.fontCalls; C.ApplyAppearance()
eq(body.fontCalls,before+1,"existing text restyled exactly once")
eq(body.color[1],C.Themes.Parchment.text[1],"existing text receives new theme")
eq(panel.background[1],C.Themes.Parchment.panel[1],"existing panel receives new theme")
eq(panel.backdrop.edgeFile,nil,"border can be removed")
eq(body.shadow[1],0,"shadow off applied")
eq(C.focus.scale,1.1,"card root scaled"); eq(C.inbox.scale,1.2,"inbox root scaled")
eq(C.settings.scale,0.9,"settings root scaled"); eq(C.wizard.scale,0.9,"setup follows settings scale")
-- Native picker state: Cancel restores, selecting commits, no chat APIs involved.
local config
ColorPickerFrame={SetupColorPickerAndShow=function(_,v) config=v end,GetColorRGB=function() return 0.1,0.2,0.3 end}
C.db.customAccent={0.4,0.5,0.6}; check(C.OpenAppearanceColor("customAccent"),"native picker can open")
config.swatchFunc(); eq(C.db.customAccent[1],0.1,"picker selection commits color")
config.cancelFunc(); eq(C.db.customAccent[1],0.4,"picker cancel restores previous color")
check(not C.OpenAppearanceColor("notAColor"),"invalid picker target rejected")
-- Every appearance control maps to a persisted default, and reset is scoped.
local controls,actions={},{}; local W={label=function() end}
for _,kind in ipairs({"check","step","choice"}) do W[kind]=function(_,_,key) check(C.defaults[key]~=nil,"control key persisted: "..key); controls[key]=true end end
W.rowButton=function(_,name,callback) actions[name]=callback end
C.AppearanceSettings({},W)
for _,key in ipairs({"theme","fontFace","baseFontSize","fontSize","focusFontSize","titleFontSize","smallFontSize","fontOutline","lineSpacing","inboxScale","settingsScale","panelOpacity","opacity","borderWidth","density"}) do check(controls[key],"appearance exposes "..key) end
check(actions["Customize current theme colors"],"custom color action exposed")
check(actions["Use theme colors (turn overrides off)"],"theme color action exposed")
C.db.theme="Light"; C.db.useCustomColors=false
local themePalette=C.Palette(); actions["Customize current theme colors"]()
check(C.db.useCustomColors,"customizing activates overrides")
eq(C.db.customBackground[1],themePalette.panel[1],"customizing starts at selected theme background")
eq(C.db.customText[1],themePalette.text[1],"customizing starts at selected theme text")
eq(C.db.customBorder[1],themePalette.border[1],"customizing starts at selected theme border")
eq(C.db.customAccent[1],themePalette.accent[1],"customizing starts at selected theme accent")
C.db.customBackground[1]=0.13; C.db.theme="Midnight"; actions["Use theme colors (turn overrides off)"]()
check(not C.db.useCustomColors,"theme action disables overrides")
eq(C.Palette().panel[1],C.Themes.Midnight.panel[1],"theme action makes selected theme visible")
C.db.x=123; C.db.y=456; C.db.servicesEnabled=true; local services=C.db.services
C.ResetAppearance(); eq(C.db.theme,"Charcoal","reset restores theme")
eq(C.db.fontFace,"Friz Quadrata","reset restores font")
eq(C.db.x,123,"reset keeps card horizontal position"); eq(C.db.y,456,"reset keeps card vertical position")
eq(C.db.services,services,"reset keeps service definitions"); eq(C.db.servicesEnabled,true,"reset keeps attention preferences")
print("PASS: "..count.." appearance checks (palette contrast, validation, persisted controls, styling, native-picker mock)")

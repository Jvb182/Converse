local addon, C = ...
BINDING_HEADER_CONVERSE="Converse"
BINDING_NAME_CONVERSE_INBOX="Open conversation inbox"
BINDING_NAME_CONVERSE_DISMISS="Dismiss current Focus card"
local groups={CHAT_MSG_SAY="say",CHAT_MSG_YELL="yell",CHAT_MSG_PARTY="party",CHAT_MSG_PARTY_LEADER="party",CHAT_MSG_RAID="raid",CHAT_MSG_RAID_LEADER="raid",CHAT_MSG_RAID_WARNING="raid",CHAT_MSG_GUILD="guild",CHAT_MSG_OFFICER="officer",CHAT_MSG_INSTANCE_CHAT="instance",CHAT_MSG_INSTANCE_CHAT_LEADER="instance",CHAT_MSG_CHANNEL="channel",CHAT_MSG_WHISPER="whisper",CHAT_MSG_WHISPER_INFORM="outgoing"}
groups.CHAT_MSG_BN_WHISPER="whisper"; groups.CHAT_MSG_BN_WHISPER_INFORM="outgoing"
local function log(s) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff40d9bfConverse:|r "..s) end end
local function canonical(sender)
    sender=tostring(sender or "")
    if sender~="" and not sender:find("-",1,true) then
        local realm=GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName and GetRealmName()
        if realm and realm~="" then return sender.."-"..realm:gsub("%s","") end
    end
    return sender
end
C.CanonicalSender=canonical
local function rotateBattleNetRoutes()
    for _,thread in pairs(C.session.threads) do if thread.transport=="bnet" then thread.routeNeedsConfirmation=true end end
    local token=tostring(C.Now()); local serial=1
    while true do
        local used=false; local prefix="bn:live:"..token.."_"..serial..":"
        for key in pairs(C.session.threads) do if key:find(prefix,1,true)==1 then used=true; break end end
        if not used then C.session.routeToken=token.."_"..serial; break end
        serial=serial+1
    end
end
function C.Diagnostics()
    local counts=C.receivedCounts or {}
    log("Version "..C.VERSION.." | capture "..(C.db.enabled and "on" or "paused").." | "..#C.session.order.." saved conversations")
    for _,event in ipairs({"CHAT_MSG_WHISPER","CHAT_MSG_BN_WHISPER","CHAT_MSG_WHISPER_INFORM","CHAT_MSG_BN_WHISPER_INFORM"}) do
        local supported=C.eventFrame.IsEventRegistered and C.eventFrame:IsEventRegistered(event)
        log(event..": "..(supported and "listening" or "not registered")..", received "..(counts[event] or 0))
    end
    local getTell=ChatFrameUtil and ChatFrameUtil.GetLastTellTarget
    if getTell then local ok,_,kind=pcall(getTell); if ok then log("Game's last received whisper type: "..tostring(kind or "none")) end end
    log("Event errors: "..(C.eventErrors or 0).." | last result: "..tostring(C.lastClassification or "no chat received"))
    if C.lastEventError then log("Last error location: "..(C.lastEventError:match("([%w_./\\-]+%.lua:%d+):") or "unknown")) end
    if C.session.historyWarning then log(C.session.historyWarning) end
    log("History and drafts stay local until cleared. Older normal-chat lines are not imported. Diagnostics contain no message text or sender names.")
end
local function placeMinimap()
    local b=C.minimap; if not b or not Minimap then return end
    -- Let minimap collectors own positioning after reparenting.
    if b:GetParent()~=Minimap then return end
    local a=math.rad(C.db.minimapAngle); local radius=Minimap:GetWidth()/2+8
    b:ClearAllPoints(); b:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*radius,math.sin(a)*radius)
end
function C.RefreshMinimap()
    if C.minimap then C.minimap:SetShown(C.db.minimap); placeMinimap() end
end
function C.CreateMinimap()
    if not Minimap then return end
    local b=CreateFrame("Button","ConverseMinimapButton",Minimap); C.minimap=b
    b:SetSize(30,30); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(20)
    if b.SetIgnoreParentAlpha then b:SetIgnoreParentAlpha(true) end
    b.dataObject={type="launcher",text="Converse",label="Converse",icon="Interface\\Icons\\INV_Misc_Note_01"}
    b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetTexture(b.dataObject.icon); b.icon:SetSize(24,24); b.icon:SetPoint("CENTER")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:RegisterForClicks("LeftButtonUp","RightButtonUp"); b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick",function(_,which) if b.dragged then b.dragged=nil; return end; if which=="RightButton" then C.OpenSettings() else C.ToggleInbox() end end)
    b:SetScript("OnDragStart",function(self)
        if self:GetParent()~=Minimap then return end
        self.dragged=true; self:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition(); local mx,my=Minimap:GetCenter(); local s=Minimap:GetEffectiveScale()
            C.db.minimapAngle=math.deg(math.atan2(y/s-my,x/s-mx)); placeMinimap()
        end)
    end)
    b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT"); GameTooltip:SetText("Converse",0.25,0.85,0.75)
        GameTooltip:AddLine("Clean conversations and focused alerts.",1,1,1)
        local unread=0; for _,t in pairs(C.session.threads) do unread=unread+t.unread end
        GameTooltip:AddLine(unread.." unread messages / requests",0.8,0.9,0.9)
        GameTooltip:AddLine("Left-click: inbox | Right-click: settings",1,1,1)
        GameTooltip:AddLine("Drag around minimap | /converse setup",0.65,0.73,0.78); GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end); C.RefreshMinimap()
end
function C.HandleEvent(event,...)
    if event=="ADDON_LOADED" then
        if ...~=addon or C.db then return end
        ConverseDB=C.Preferences(ConverseDB); C.db=ConverseDB
        C.session=C.NewSession(C.db,canonical(UnitName("player")))
        ConverseHistoryDB=C.RestoreHistory(C.session,ConverseHistoryDB)
        rotateBattleNetRoutes()
        C.receivedCounts={}
        C.CreateUI(); C.CreateMinimap()
        SlashCmdList.CONVERSE=function(command)
            command=(command or ""):lower():gsub("^%s+",""):gsub("%s+$","")
            if command=="settings" or command=="options" then C.OpenSettings()
            elseif command=="setup" then C.ShowSetup(1)
            elseif command=="test" then C.OpenSettings("Test & Help")
            elseif command=="preview" then C.Preview()
            elseif command=="diagnostics" or command=="status" then C.Diagnostics()
            else C.ToggleInbox() end
        end
        SLASH_CONVERSE1="/converse"
        -- ADDON_LOADED happens behind the loading screen. Start first-run
        -- guidance after entering the world, when the player can see it.
        C.pendingSetup=not C.db.setupComplete
        return
    end
    if not C.session then return end
    if event=="PLAYER_LOGOUT" then C.SaveHistory(C.session); return end
    if event=="BN_CONNECTED" or event=="BN_DISCONNECTED" then
        rotateBattleNetRoutes()
        if event=="BN_DISCONNECTED" then
            for _,thread in pairs(C.session.threads) do if thread.transport=="bnet" and thread.pendingReply then C.FailReply(thread,"Battle.net disconnected. Your draft is kept; check the conversation before retrying."); C.SaveHistoryThread(C.session,thread) end end
        end
        C.RefreshComposer(); return
    end
    if event=="CHAT_MSG_BN_WHISPER_PLAYER_OFFLINE" then
        local id=tonumber((select(13,...)))
        for _,thread in pairs(C.session.threads) do
            if id and thread.bnetAccountID==id and not thread.routeNeedsConfirmation and thread.pendingReply then C.FailReply(thread,"This Battle.net contact is offline. Your draft is kept."); C.SaveHistoryThread(C.session,thread) end
        end
        C.RefreshComposer()
        return
    end
    if event=="PLAYER_REGEN_DISABLED" then C.SetCombat(C.session,true,C.Now()); C.RefreshFocus(); return end
    if event=="PLAYER_REGEN_ENABLED" then C.SetCombat(C.session,false,C.Now()); C.RefreshFocus(); if C.pendingSetup then C.ShowSetup(C.db.setupStep) end; return end
    if event=="PLAYER_ENTERING_WORLD" then
        C.session.player=canonical(UnitName("player")); C.session.combat=InCombatLockdown and InCombatLockdown() or false
        if C.pendingSetup and not C.session.combat then C.ShowSetup(C.db.setupStep) end; return
    end
    if not groups[event] then return end
    C.receivedCounts[event]=(C.receivedCounts[event] or 0)+1
    local message,sender,_,channel,_,_,_,_,channelName,_,lineID=...
    local bnet=event=="CHAT_MSG_BN_WHISPER" or event=="CHAT_MSG_BN_WHISPER_INFORM"
    local accountID=bnet and tonumber((select(13,...))) or nil
    local display=bnet and tostring(sender or "") or canonical(sender)
    local battleTag
    if bnet and accountID and C_BattleNet and C_BattleNet.GetAccountInfoByID then
        local ok,info=pcall(C_BattleNet.GetAccountInfoByID,accountID)
        if ok and type(info)=="table" and type(info.battleTag)=="string" and info.battleTag~="" then battleTag=info.battleTag end
    end
    local key=bnet and (battleTag and "btag:"..battleTag:lower() or "bn:live:"..C.session.routeToken..":"..(accountID and tostring(accountID) or "name:"..C.Identity(display))) or nil
    local before=C.session.current
    local result=C.Process(C.session,{event=event,text=message,sender=display,senderKey=key,transport=bnet and "bnet" or "character",bnetAccountID=accountID,battleTag=battleTag,routeConfirmed=bnet and accountID and accountID>0 or nil,channel=channelName or channel or "",group=groups[event],lineID=lineID,time=C.Now(),combat=C.session.combat})
    C.lastClassification=result.classification
    if result.classification=="ignored" or result.classification=="duplicate" then return end
    C.uiDirty=true
    C.RefreshInbox(); C.RefreshFocus()
    if C.db.sound and C.session.current and C.session.current~=before and not C.preview and PlaySound then pcall(PlaySound,3081,"Master") end
end
local events=CreateFrame("Frame"); C.eventFrame=events
-- Exactly one subscriber; never install a filter on each Blizzard chat window.
events:RegisterEvent("ADDON_LOADED"); events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_LOGOUT")
events:RegisterEvent("PLAYER_REGEN_DISABLED"); events:RegisterEvent("PLAYER_REGEN_ENABLED")
pcall(events.RegisterEvent,events,"CHAT_MSG_BN_WHISPER_PLAYER_OFFLINE")
pcall(events.RegisterEvent,events,"BN_CONNECTED"); pcall(events.RegisterEvent,events,"BN_DISCONNECTED")
for event in pairs(groups) do
    local ok=pcall(events.RegisterEvent,events,event)
    if not ok then C.unsupportedEvents=C.unsupportedEvents or {}; C.unsupportedEvents[#C.unsupportedEvents+1]=event end
end
events:SetScript("OnEvent",function(_,event,...)
    local ok,err=pcall(C.HandleEvent,event,...)
    if not ok then
        C.eventErrors=(C.eventErrors or 0)+1; C.lastEventError=tostring(err)
        if C.eventErrors==1 then log("An event could not be processed. Use /converse diagnostics for its status.") end
    end
end)

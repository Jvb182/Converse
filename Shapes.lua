local _,C=...
-- Non-overlapping nine-slice fills preserve true background alpha. Border
-- arcs use a separate ring atlas, so a transparent fill has no opaque underlay.
local white="Interface\\Buttons\\WHITE8X8"
local circle="Interface\\AddOns\\Converse\\Media\\Circle.tga"
local rings="Interface\\AddOns\\Converse\\Media\\CornerEdges.tga"
local function part(f,list,i)
    if not list[i] then list[i]=f:CreateTexture(nil,"BACKGROUND",nil,1) end
    local t=list[i]; t:ClearAllPoints(); t:SetTexCoord(0,1,0,1); t:Show(); return t
end
local function rect(f,list,i,x,y,w,h,color,alpha)
    local t=part(f,list,i); t:SetTexture(white); t:SetPoint("TOPLEFT",x,-y)
    if w<=0 or h<=0 then t:Hide(); return t end
    t:SetSize(w,h); t:SetVertexColor(color[1],color[2],color[3],alpha)
    return t
end
function C.PaintShape(f,role,color,edge,alpha,border)
    if not f.CreateTexture or not f.GetWidth then return end
    local db=C.db or C.defaults
    local name=role=="card" and db.popupShape or db.chatShape
    if name=="Pill bubbles" then name=(role=="messageIn" or role=="messageOut") and "Capsule" or "Rounded" end
    if role=="avatar" then name="Capsule" end
    if role=="shadow" and f.GetParent and (f:GetParent()==C.focus or C.settings and C.settings.studio and f:GetParent()==C.settings.studio.card) then name=db.popupShape end
    if role=="flat" or role=="rail" or role=="button" then name="Square" end
    if (role=="messageIn" or role=="messageOut") and db.panelStyle=="Clean rows" then name="Square" end
    local data=f.shapeParts
    if name=="Square" then
        if data then for _,list in pairs(data) do for _,t in ipairs(list) do t:Hide() end end end
        f.shapeRadius=0; return
    end
    if not data then data={fill={},edge={}}; f.shapeParts=data end
    f:SetBackdrop({})
    local w,h=f:GetWidth(),f:GetHeight()
    local radius=math.min(name=="Soft corners" and 8 or name=="Rounded" and 18 or 64,w/2,h/2)
    f.shapeRadius=radius; f.shapeName=name
    local r=radius; local fill=data.fill
    local coords={{0,.5,0,.5},{.5,1,0,.5},{0,.5,.5,1},{.5,1,.5,1}}
    local corners={{0,0},{w-r,0},{0,h-r},{w-r,h-r}}
    for i,xy in ipairs(corners) do local t=rect(f,fill,i,xy[1],xy[2],r,r,color,alpha); t:SetTexture(circle); t:SetTexCoord(unpack(coords[i])) end
    rect(f,fill,5,r,0,w-2*r,r,color,alpha); rect(f,fill,6,r,h-r,w-2*r,r,color,alpha)
    rect(f,fill,7,0,r,r,h-2*r,color,alpha); rect(f,fill,8,w-r,r,r,h-2*r,color,alpha)
    rect(f,fill,9,r,r,w-2*r,h-2*r,color,alpha)
    for _,t in ipairs(data.edge) do t:Hide() end
    if border>0 and role~="shadow" then
        local b=math.min(3,border); local variant=name=="Soft corners" and 0 or name=="Rounded" and 1 or 2
        local u=(variant*3+b-1)*32/512; local v=u+32/512
        for i,xy in ipairs(corners) do
            local t=rect(f,data.edge,i,xy[1],xy[2],r,r,edge,1); t:SetTexture(rings)
            if i==1 then t:SetTexCoord(u,v,0,1) elseif i==2 then t:SetTexCoord(v,u,0,1) elseif i==3 then t:SetTexCoord(u,v,1,0) else t:SetTexCoord(v,u,1,0) end
        end
        rect(f,data.edge,5,r,0,w-2*r,b,edge,1); rect(f,data.edge,6,r,h-b,w-2*r,b,edge,1)
        rect(f,data.edge,7,0,r,b,h-2*r,edge,1); rect(f,data.edge,8,w-b,r,b,h-2*r,edge,1)
    end
end

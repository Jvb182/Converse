-- Opt-in, editable profession templates. No automatic discovery or cooldown claims.
local _, C = ...
local safeDraft="Hey! Saw your request. Still looking for help?"
local function template(id,name,profession,aliases,verbs,mode,wide,icon)
    return {id=id,name=name,profession=profession,enabled=true,aliases=aliases,verbs=verbs,
        matchMode=mode or "service",professionWide=wide~=false,draft=safeDraft,
        icon="Interface\\Icons\\"..(icon or "INV_Misc_Note_01")}
end
C.ServiceTemplates={
    template("alchemy","Alchemy","Alchemy","alchemy,alchemist,alch,transmute,xmute,transmutation,transumution","craft,make,brew,transmute,xmute,transmutation,transumution","service",true,"Trade_Alchemy"),
    template("blacksmithing","Blacksmithing","Blacksmithing","blacksmithing,blacksmith,smith","craft,make,forge","service",true,"Trade_BlackSmithing"),
    template("enchanting","Enchanting","Enchanting","enchanting,enchanter,enchant,ench,enchants","enchant,craft,make","service",true,"Trade_Engraving"),
    template("engineering","Engineering","Engineering","engineering,engineer,engi","craft,make,build","service",true,"Trade_Engineering"),
    template("herbalism","Herbalism / herbs","Herbalism","herbalism,herbalist,herbs,herb","gather,pick,supply","goods",true,"Trade_Herbalism"),
    template("inscription","Inscription","Inscription","inscription,scribe,inscriber","craft,make,inscribe","service",true,"INV_Inscription_Tradeskill01"),
    template("jewelcrafting","Jewelcrafting","Jewelcrafting","jewelcrafting,jewelcrafter,jc","craft,make,cut","service",true,"INV_Misc_Gem_01"),
    template("leatherworking","Leatherworking","Leatherworking","leatherworking,leatherworker,lw","craft,make","service",true,"Trade_LeatherWorking"),
    template("mining","Mining / ore","Mining","mining,miner,ore","mine,gather,smelt,supply","goods",true,"Trade_Mining"),
    template("skinning","Skinning / leather","Skinning","skinning,skinner,leather,hides","skin,gather,supply","goods",true,"INV_Misc_Pelt_Wolf_01"),
    template("tailoring","Tailoring","Tailoring","tailoring,tailor","craft,make,sew","service",true,"Trade_Tailoring"),
    template("cooking","Cooking","Cooking","cooking,cook,chef","cook,craft,make,prepare","service",true,"INV_Misc_Food_15"),
    template("fishing","Fishing / fish","Fishing","fishing,fisher,fisherman,fish","fish,catch,supply","goods",true,"Trade_Fishing"),
    template("firstaid","First Aid","First Aid","first aid,bandages,bandage","craft,make,bandage","both",true,"Spell_Holy_SealOfSacrifice"),
    template("custom","Custom service or item","Custom","","craft,make","service",false),
    template("arcanite","Transmute: Arcanite","Alchemy","arcanite","transmute,transmutation,transumution,xmute,alch,alchemist","service",false,"Spell_Nature_Acid_01")
}
for _,s in ipairs(C.ServiceTemplates) do if s.id=="arcanite" then s.draft="Hey! Saw your Arcanite request. Still need a transmute?" end end
local issued,serial={},0
function C.NewService(templateId,existing)
    local source
    for _,s in ipairs(C.ServiceTemplates) do if s.id==templateId then source=s; break end end
    if not source then return nil,"Unknown profession template" end
    local result=C.Copy(source)
    existing=existing or C.db and C.db.services or {}
    local used={}; for _,s in ipairs(existing) do used[s.id]=true end
    repeat serial=serial+1; result.id="custom_"..source.id.."_"..serial until not issued[result.id] and not used[result.id]
    issued[result.id]=true; result.templateId=source.id
    return result
end
local function has(s,p) return p~="" and (" "..s.." "):find(" "..p.." ",1,true)~=nil end
local function any(s,values) for _,p in ipairs(values) do if has(s,p) then return true end end return false end
local buyers={"wtb","lf","looking for","need","can anyone","can someone","anyone able","any alch"}
local sellers={"wts","selling","offering","my cd is up","my cooldown","cooldown available","services available"}
local prices={"price","price check","pc","how much","cost","going rate"}
local hire={"my mats","my materials","materials provided","mats provided","hire","hiring","commission","someone to craft","someone to make"}
local supplies={"bar","bars","ore","herbs","leather","cloth","recipe","recipes","pattern","patterns","plans","mats","materials","reagents","supplies"}
local function classify(n,s,availability)
    local r={classification="possible",service=s,reason="Mentioned without a clear buying or hiring request",alert=false}
    local buyer,seller=any(n,buyers),any(n,sellers)
    local action=any(n,C.Parts(s.verbs)) or any(n,hire)
    local mode=s.matchMode or "service"
    local arcanite=s.id=="arcanite" or s.templateId=="arcanite"
    if buyer and seller then r.reason="Both buyer and seller language; review the intent"
    elseif any(n,prices) then r.reason="Price question; review without an interruption"
    elseif seller then r.classification="ignored"; r.reason="Seller advertisement, not a buyer request"
    elseif buyer and mode=="service" and not action and any(n,supplies) then
        if arcanite and any(n,{"bar","bars"}) then r.classification="ignored"; r.reason="Buying finished bars is not hiring a transmute"
        else r.reason="Buying materials or recipes is not clearly hiring a crafter" end
    elseif buyer and (mode=="goods" or mode=="both" or s.professionWide or action) then
        r.classification="strong"; r.alert=availability=="available"
        r.reason=r.alert and ((mode=="goods" or mode=="both") and "Clear buyer request for your configured goods or services" or "Clear request for an offered crafting service") or "Buyer request saved quietly: you are "..tostring(availability)
    elseif buyer then r.reason="Item buyer found, but no clear request to hire a crafter"
    end
    return r
end
-- Shared pure matcher. Prefer an eligible specific service over a broad mention;
-- alias length breaks equal-confidence ties, so adding templates cannot hide a recipe.
function C.MatchProfession(event,services,availability)
    local n=C.Normalize(type(event)=="table" and event.text or event)
    local best,bestRank,bestSpecificity=nil,0,0
    local ranks={ignored=1,possible=2,strong=3}
    for _,s in ipairs(services or {}) do
        if s.enabled then
            local specificity=0
            for _,alias in ipairs(C.Parts(s.aliases)) do if has(n,alias) then specificity=math.max(specificity,#alias) end end
            if specificity>0 then
                if not s.professionWide then specificity=specificity+10000 end
                local r=classify(n,s,availability); local rank=ranks[r.classification]
                if rank>bestRank or rank==bestRank and specificity>bestSpecificity then best=r; bestRank=rank; bestSpecificity=specificity end
            end
        end
    end
    return best or {classification="ignored",reason="No enabled service or item alias matched",alert=false}
end

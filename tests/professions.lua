-- The catalog and matcher are actual runtime modules, without WoW frame mocks.
local C={}; assert(loadfile("Core.lua"))("Converse",C); assert(loadfile("Professions.lua"))("Converse",C)
local n=0
local function eq(a,b,label) assert(a==b,label..": expected "..tostring(b)..", got "..tostring(a)); n=n+1 end
local function match(text,services,availability) return C.MatchProfession({text=text},services,availability or "available") end
local expected={"alchemy","blacksmithing","enchanting","engineering","herbalism","inscription","jewelcrafting","leatherworking","mining","skinning","tailoring","cooking","fishing","firstaid"}
local catalog={}; for _,s in ipairs(C.ServiceTemplates) do catalog[s.id]=s end
for _,id in ipairs(expected) do
    eq(catalog[id]~=nil,true,"catalog includes "..id)
    local service=C.NewService(id)
    eq(service.professionWide,true,"profession-wide "..id)
    local alias=C.Parts(service.aliases)[1]
    eq(match("LF "..alias,{service}).classification,"strong","profession without repeated action "..id)
    eq(match("WTS "..alias,{service}).alert,false,"seller quiet "..id)
end
local a=C.NewService("arcanite")
eq(a.templateId,"arcanite","starter template identity")
eq(match("WTB Arcanite transumution, my mats + tip",{a}).classification,"strong","required typo")
eq(match("LF alch for arcanite xmute",{a}).classification,"strong","required shorthand")
eq(match("WTS Arcanite xmute, my CD is up",{a}).classification,"ignored","seller")
eq(match("WTB Arcanite Bars x10",{a}).classification,"ignored","finished bars distinct")
eq(match("How much is an Arcanite transmute?",{a}).classification,"possible","price question")
eq(match("WTB and WTS Arcanite xmute",{a}).classification,"possible","contradictory intent")
eq(match("Arcanite",{a}).classification,"possible","bare mention")
eq(match("WTB |cff0070dd|Hitem:123:0|h[Arcanite]|h|r transumution!",{a}).classification,"strong","link visible text punctuation")
eq(match("WTB Arcanite xmute",{a},"off duty").alert,false,"off duty")
eq(match("WTB Arcanite xmute",{a},"on cooldown").alert,false,"cooldown")
local smith=C.NewService("blacksmithing")
eq(match("Need a blacksmith",{smith}).classification,"strong","wide hire no redundant verb")
eq(match("WTB blacksmithing plans",{smith}).classification,"possible","profession recipes not hiring")
eq(match("WTB enchanting mats",{C.NewService("enchanting")}).classification,"possible","profession materials not hiring")
eq(match("LF blacksmith, my mats",{smith}).classification,"strong","hire with own materials")
smith.professionWide=false; smith.aliases="Lionheart Helm"; smith.name="Lionheart Helm"
eq(match("WTB Lionheart Helm",{smith}).classification,"possible","named item is not automatically hire")
eq(match("LF someone to craft Lionheart Helm",{smith}).classification,"strong","explicit craft")
eq(match("WTB Lionheart Helm, my mats",{smith}).classification,"strong","materials implies commission")
smith.matchMode="goods"
eq(match("WTB Lionheart Helm",{smith}).classification,"strong","goods buyer")
smith.matchMode="both"
eq(match("WTB Lionheart Helm",{smith}).classification,"strong","both buyer")
eq(match("How much does Lionheart Helm cost?",{smith}).classification,"possible","goods price remains quiet")
smith.enabled=false
eq(match("WTB Lionheart Helm",{smith}).classification,"ignored","disabled entry")
local ore=C.NewService("mining")
eq(match("WTB ore x200",{ore}).classification,"strong","gathering goods")
ore.aliases="thorium ore"
eq(match("WTB copper ore",{ore}).classification,"ignored","editable aliases narrow goods")
eq(match("WTB Thorium Ore",{ore}).classification,"strong","configured specific resource")
local custom=C.NewService("custom")
eq(match("WTB anything",{custom}).classification,"ignored","empty custom alias safely quiet")
custom.aliases="portal,port"; custom.verbs="mage,portal,port"
eq(match("LF mage portal",{custom}).classification,"strong","custom non-profession service")
local copy=C.NewService("blacksmithing")
copy.aliases="changed"; eq(catalog.blacksmithing.aliases:find("blacksmith",1,true)~=nil,true,"clone cannot mutate template")
local other=C.NewService("blacksmithing")
eq(copy.id~=other.id,true,"unique ids")
local restarted={}; assert(loadfile("Core.lua"))("Converse",restarted); assert(loadfile("Professions.lua"))("Converse",restarted)
local nextService=restarted.NewService("blacksmithing",{{id="custom_blacksmithing_1"}})
eq(nextService.id~="custom_blacksmithing_1",true,"saved id collision avoided")
eq(C.NewService("not-a-template"),nil,"unknown template safely rejected")
local broad=C.NewService("alchemy")
eq(match("WTB Arcanite transumution",{broad}).classification,"strong","broad alchemy recognizes transmute vocabulary")
eq(match("LF weapon enchant",{C.NewService("enchanting")}).classification,"strong","broad enchanting recognizes enchant request")
eq(match("LF alch for arcanite xmute",{broad,a}).service.id,a.id,"specific recipe wins equal confidence")
eq(match("WTB Arcanite transumution",{broad,a}).service.id,a.id,"recipe wins even when profession alias is longer")
local ambiguous=C.NewService("custom"); ambiguous.aliases="arcanite"; ambiguous.verbs="irrelevant"
eq(match("WTB arcanite xmute",{ambiguous,a}).service.id,a.id,"possible early alias cannot hide strong service")
eq(a.aliases,"arcanite","pure matcher leaves service unchanged")
eq(#C.ServiceTemplates,16,"catalog remains unchanged by new services and matching")
print("PASS: "..n.." profession catalog and matching checks (".._VERSION..")")

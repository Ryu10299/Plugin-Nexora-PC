-- Nexora V4.0.1 | ModuleScript PlacesRegras em ServerScriptService
-- Catalogo do Universe atual, exclusivamente por API nativa; nenhuma lista manual.
local Asset=game:GetService("AssetService")
local R={};local cached=nil;local expires=0;local reading=false
function R.list(force)
 if cached and not force and os.clock()<expires then return cached end
 if reading then error("Lista de places carregando. Tente novamente em instantes.") end
 reading=true
 local ok,value=pcall(function()
  if game.GameId==0 then error("Publique esta place dentro de uma experiencia antes de listar destinos.") end
  local pages=Asset:GetGamePlacesAsync();local result={};local seen={}
  while true do
   for _,p in ipairs(pages:GetCurrentPage()) do
    local id=tonumber(p.PlaceId)
    if id and id>0 and id%1==0 and not seen[id] then
     seen[id]=true;result[#result+1]={id=id,nome=tostring(p.Name or ("Place "..id)),atual=id==game.PlaceId}
    end
   end
   if pages.IsFinished then break end
   pages:AdvanceToNextPageAsync()
  end
  table.sort(result,function(a,b) if a.atual~=b.atual then return a.atual end return a.nome:lower()<b.nome:lower() end)
  return result
 end)
 reading=false
 if not ok then error("Nao foi possivel listar as places deste Universe: "..tostring(value)) end
 cached=value;expires=os.clock()+60;return cached
end
function R.find(id)
 for _,p in ipairs(R.list(true)) do if p.id==id then return p end end
 return nil
end
return R

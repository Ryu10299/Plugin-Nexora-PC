-- Nexora V4.3.0 | Plugin PC V1.8 | TELEPORTE_CONTEXTO
-- O primeiro jogador somente fornece o ticket de chegada; nunca define o save.
local Http=game:GetService("HttpService")
local Memory=game:GetService("MemoryStoreService")
local Players=game:GetService("Players")
local SS=game:GetService("ServerStorage")
local C={}
local map=Memory:GetHashMap("Nexora_MapTransfers_v401")
local routes=Memory:GetHashMap("Nexora_Routes_v403")
local session=nil
local initializing=false
local currentCode=nil
local transfer=false
local permanent=false
local identityKind=nil
local cache={}
local durableRoutes=nil
pcall(function() durableRoutes=game:GetService("DataStoreService"):GetDataStore("Nexora_PermanentRoutes_v160") end)
local campaignBindings=nil
pcall(function() campaignBindings=game:GetService("DataStoreService"):GetDataStore("Nexora_ReservedCampaignBindings_v170") end)
local function shortKey(value)
 local a,b=2166136261,5381
 for i=1,#value do local n=value:byte(i);a=(a*65599+n)%4294967296;b=(b*33+n)%4294967296 end
 return string.format("%08x%08x",a,b)
end
local function retry(call)
 local ok,value
 for attempt=1,3 do ok,value=pcall(call);if ok then return true,value end;task.wait(attempt) end
 return false,value
end
local function validId(value)
 return type(value)=="string" and #value>0 and #value<=48 and value:match("^[%w_%-]+$")~=nil
end
local function configured(name)
 local value=SS:GetAttribute(name)
 if value==nil or value=="" then return nil end
 if not validId(value) or #value>36 then error(name.." deve ter 1 a 36 letras, numeros, _ ou -.") end
 return value
end
local function recordFor(player)
 local ok,join=pcall(function() return player:GetJoinData() end)
 if not ok or type(join)~="table" then return nil end
 local data=join.TeleportData
 if type(data)~="table" or (data.nexoraMap~=401 and data.nexoraMap~=403) then return nil end
 if type(data.ticket)~="string" or #data.ticket==0 or #data.ticket>80 then error("Ticket de viagem invalido; nao sera criado outro save.") end
 local read,record=retry(function() return map:GetAsync(data.ticket) end)
 if not read then error("Ticket indisponivel; nao sera criado outro save: "..tostring(record)) end
 if type(record)~="table" or record.universe~=game.GameId or record.destination~=game.PlaceId then error("Ticket de viagem ausente/invalido.") end
 if join.SourceGameId~=game.GameId or join.SourcePlaceId~=record.source then error("Origem do ticket invalida.") end
 if type(record.created)~="number" or os.time()-record.created>600 or record.created>os.time()+30 or type(record.roles)~="table" then error("Ticket expirado/invalido.") end
 local role=record.roles[tostring(player.UserId)]
 if role~="Mestre" and role~="Player" then error("Jogador nao pertence ao ticket.") end
 if not validId(record.session) then error("Ticket antigo sem identidade de campanha. Atualize todas as places.") end
 return record,role
end
function C.init()
 if session then return session end
 if initializing then repeat task.wait(.05) until not initializing; if not session then error("Identidade indisponivel.") end;return session end
 initializing=true
 local ok,err=pcall(function()
  local first=Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
  local valid,record,role=pcall(recordFor,first)
  if not valid then
   local private=game.PrivateServerId or ""
   if private=="" or (game.PrivateServerOwnerId or 0)>0 or not campaignBindings then error(record) end
   local read,binding=retry(function() return campaignBindings:GetAsync("b_"..shortKey(private)) end)
   if not read or type(binding)~="table" or binding.private~=private or not validId(binding.session) then error(record) end
   -- Expired transfer can use server-side campaign binding, never client-supplied roles.
   record=nil;role=nil
  end
  local private=game.PrivateServerId or ""
  local owner=game.PrivateServerOwnerId or 0
  if record then
   if private~="" and owner>0 and record.session~="vip_"..private then error("Ticket pertence a outro servidor privado.") end
   transfer=true;session=record.session;permanent=record.permanent~=false
   identityKind=record.kind or "ticket";currentCode=record.code
   cache[first]={record=record,role=role}
  elseif private~="" and owner>0 then
   session="vip_"..private;permanent=true;identityKind="VIP"
  elseif private~="" then
   if not campaignBindings then error("Identidade reservada indisponivel; nao criar save vazio.") end
   local read,binding=retry(function() return campaignBindings:GetAsync("b_"..shortKey(private)) end)
   if not read then error("Falha ao recuperar campanha reservada; nao criar outro save: "..tostring(binding)) end
   if binding and (binding.private~=private or not validId(binding.session)) then error("Vinculo de campanha invalido") end
   session=binding and binding.session or ("reserved_"..private);permanent=true;identityKind=binding and binding.kind or "Reservado";currentCode=binding and binding.code
  else
   local id=configured("NexoraCampaignId")
   if id then session="campaign_"..id;permanent=true;identityKind="Campanha"
   else
    local job=game.JobId
    if type(job)~="string" or job=="" then job=Http:GenerateGUID(false) end
    session="temp_"..job;permanent=false;identityKind="Temporaria"
    warn("[Nexora] Servidor publico sem NexoraCampaignId: sessao temporaria. Servidores privados usam ID permanente automaticamente.")
   end
  end
  if record and private~="" and owner==0 then
   if not campaignBindings then error("Vinculo permanente da campanha indisponivel.") end
   local saved,why=retry(function() return campaignBindings:UpdateAsync("b_"..shortKey(private),function(old)
    if old and (old.private~=private or old.session~=session) then error("Servidor reservado vinculado a outra campanha") end
    return {private=private,session=session,kind=identityKind,code=currentCode,updated=os.time()}
   end) end)
   if not saved then error("Campanha nao vinculada; nao prosseguir com identidade temporaria: "..tostring(why)) end
  end
  if not validId(session) or #("s_"..session)>50 then error("Identidade de save invalida.") end
 end)
 initializing=false
 if not ok then session=nil;transfer=false;permanent=false;identityKind=nil;currentCode=nil;error(err) end
 return session
end
function C.isTransfer() C.init();return transfer end
function C.isPermanent() C.init();return permanent end
function C.kind() C.init();return identityKind end
function C.storageKey() return "s_"..C.init() end
-- PrivateServer GUID + place used to exceed Roblox's 50-character key limit.
-- Keep the original campaign key; shorten ONLY auxiliary keys (no scene reset).
function C.key() return "c_"..shortKey(C.init()).."_p_"..tostring(game.PlaceId) end
function C.oldKey() return "s_"..C.init().."_p_"..tostring(game.PlaceId) end
function C.legacyKey()
 C.init()
 local explicit=configured("NexoraLegacySessionId")
 if explicit then return "s_"..explicit end
 -- Importacao exige escolher explicitamente a sessao antiga, evitando misturar VIPs.
 return nil
end
function C.allowGlobalLegacy() return SS:GetAttribute("NexoraImportLegacy")==true end
function C.route(id)
 local memoryKey=C.init().."_"..tostring(id)
 local ok,r=pcall(function() return routes:GetAsync(memoryKey) end)
 if ok and type(r)=="table" and r.place==id then return r end
 if durableRoutes then
  local read,saved=pcall(function() return durableRoutes:GetAsync("r_"..shortKey(memoryKey)) end)
  if read and type(saved)=="table" and saved.session==C.init() and saved.place==id and type(saved.code)=="string" then return saved end
 end
 -- A missing route is NOT a missing scene. Reserve a destination with the same ticket.
 if not ok then warn("[Nexora] Cache de rotas indisponivel; usando reserva segura da mesma campanha.") end
 return nil
end
function C.remember(id,r)
 local memoryKey=C.init().."_"..tostring(id)
 local ok,why=pcall(function() routes:SetAsync(memoryKey,r,86400) end)
 if not ok then warn("[Nexora] Rota temporaria nao registrada: "..tostring(why)) end
 if durableRoutes and type(r.code)=="string" and r.code~="" then
  pcall(function() durableRoutes:UpdateAsync("r_"..shortKey(memoryKey),function()
   return {session=C.init(),place=id,code=r.code,kind=r.kind,updated=os.time()}
  end) end)
 end
 return ok
end
function C.register()
 if game.JobId=="" then return true end
 return C.remember(game.PlaceId,{job=game.JobId,code=currentCode,place=game.PlaceId,updated=os.time(),kind=C.kind()})
end
function C.bindReserved(privateId,code)
 C.init()
 if type(privateId)~="string" or #privateId==0 then error("Reserva sem identificador privado permanente") end
 if not campaignBindings then error("Vinculo permanente indisponivel; nao enviar grupo") end
 local ok,why=retry(function() return campaignBindings:UpdateAsync("b_"..shortKey(privateId),function(old)
  if old and (old.private~=privateId or old.session~=session) then error("Reserva pertence a outra campanha") end
  return {private=privateId,session=session,kind=identityKind,code=code,updated=os.time()}
 end) end)
 if not ok then error("Reserva nao vinculada a campanha: "..tostring(why)) end
 return true
end
function C.create(destination,players,code)
 local roles={};local master=false
 for _,p in ipairs(players) do
  local role=p:GetAttribute("NexoraPapel")
  roles[tostring(p.UserId)]=role=="Mestre" and "Mestre" or "Player"
  if role=="Mestre" then master=true end
 end
 if not master then error("O grupo precisa de um Mestre.") end
 local ticket=Http:GenerateGUID(false)
 local record={universe=game.GameId,source=game.PlaceId,destination=destination,roles=roles,session=C.init(),permanent=permanent,kind=identityKind,code=code,created=os.time()}
 local written,why=retry(function() map:SetAsync(ticket,record,600) end)
 if not written then error("Nao foi possivel confirmar o ticket; grupo permanece na origem: "..tostring(why)) end
 return ticket
end
function C.remove(ticket) pcall(function() map:RemoveAsync(ticket) end) end
function C.arrive(player)
 C.init()
 local c=cache[player]
 local record,role
 if c then record,role=c.record,c.role else
  local ok,r,v=pcall(recordFor,player)
  if ok then record,role=r,v else warn("[Nexora] Sem papel de ticket; usar apenas papel salvo da campanha.") end
 end
 if not record then return nil end
 if record.session~=session then warn("[Nexora] Grupo de outra campanha recusado.");return nil end
 player:SetAttribute("NexoraPapel",role)
 player:SetAttribute("NexoraMapChegada",true)
 cache[player]=nil
 return role
end
Players.PlayerRemoving:Connect(function(p) cache[p]=nil end)
return C

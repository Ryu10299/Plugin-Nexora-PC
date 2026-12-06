-- Nexora V4.0.1 | ModuleScript TeleporteContexto em ServerScriptService
-- Papel recebido validado por ticket server-side. TeleportData nao concede privilegio.
local Http=game:GetService("HttpService")
local Memory=game:GetService("MemoryStoreService")
local C={};local map=Memory:GetHashMap("Nexora_MapTransfers_v401")
function C.create(destination,players)
 local roles={};local master=false
 for _,p in ipairs(players) do
  local role=p:GetAttribute("NexoraPapel")
  roles[tostring(p.UserId)]=role=="Mestre" and "Mestre" or "Player"
  if role=="Mestre" then master=true end
 end
 if not master then error("O grupo precisa de um Mestre.") end
 local ticket=Http:GenerateGUID(false)
 map:SetAsync(ticket,{universe=game.GameId,source=game.PlaceId,destination=destination,roles=roles,created=os.time()},600)
 return ticket
end
function C.remove(ticket) pcall(function() map:RemoveAsync(ticket) end) end
function C.arrive(player)
 local ok,join=pcall(function() return player:GetJoinData() end)
 if not ok or type(join)~="table" then return nil end
 local data=join.TeleportData
 if type(data)~="table" or data.nexoraMap~=401 or type(data.ticket)~="string" or #data.ticket>80 then return nil end
 local read,record=pcall(function() return map:GetAsync(data.ticket) end)
 if not read then warn("[Nexora Map] Ticket de chegada indisponivel: "..tostring(record));return nil end
 if type(record)~="table" or record.universe~=game.GameId or record.destination~=game.PlaceId then return nil end
 if join.SourceGameId~=game.GameId or join.SourcePlaceId~=record.source then return nil end
 if type(record.created)~="number" or os.time()-record.created>600 or type(record.roles)~="table" then return nil end
 local role=record.roles[tostring(player.UserId)]
 if role~="Mestre" and role~="Player" then return nil end
 player:SetAttribute("NexoraPapel",role)
 player:SetAttribute("NexoraMapChegada",true)
 return role
end
return C

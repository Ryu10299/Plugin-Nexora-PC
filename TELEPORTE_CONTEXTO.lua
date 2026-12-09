-- Nexora V4.0.3 | Contexto server-side de sessao e rotas entre places.
local Http=game:GetService("HttpService")
local Memory=game:GetService("MemoryStoreService")
local Players=game:GetService("Players")
local C={}
local map=Memory:GetHashMap("Nexora_MapTransfers_v401")
local routes=Memory:GetHashMap("Nexora_Routes_v403")
local session=nil
local initializing=false
local currentCode=nil
local transfer=false
local cache={}
local function recordFor(player)
 local ok,join=pcall(function() return player:GetJoinData() end)
 if not ok or type(join)~="table" then return nil end
 local data=join.TeleportData
 if type(data)~="table" or (data.nexoraMap~=401 and data.nexoraMap~=403) or type(data.ticket)~="string" or #data.ticket>80 then return nil end
 local read,record=pcall(function() return map:GetAsync(data.ticket) end)
 if not read then error("Ticket de chegada indisponivel: "..tostring(record)) end
 if type(record)~="table" or record.universe~=game.GameId or record.destination~=game.PlaceId then return nil end
 if join.SourceGameId~=game.GameId or join.SourcePlaceId~=record.source then return nil end
 if type(record.created)~="number" or os.time()-record.created>600 or type(record.roles)~="table" then return nil end
 local role=record.roles[tostring(player.UserId)]
 if role~="Mestre" and role~="Player" then return nil end
 return record,role
end
function C.init()
 if session then return session end
 if initializing then repeat task.wait(.05) until not initializing; if not session then error("Sessao indisponivel") end;return session end
 initializing=true
 local ok,err=pcall(function()
  local first=Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
  local record,role=recordFor(first)
  if record then
   transfer=true
   session=record.session or ("host_"..first.UserId)
   currentCode=record.code
   cache[first]={record=record,role=role}
  else session="host_"..tostring(first.UserId) end
 end)
 initializing=false
 if not ok then error(err) end
 return session
end
function C.isTransfer() C.init();return transfer end
function C.storageKey() return "s_"..C.init() end
function C.key() return "s_"..C.init().."_p_"..tostring(game.PlaceId) end
function C.route(id)
 local ok,r=pcall(function() return routes:GetAsync(C.init().."_"..tostring(id)) end)
 if not ok then error("Rotas indisponiveis: "..tostring(r)) end
 return type(r)=="table" and r or nil
end
function C.remember(id,r)
 routes:SetAsync(C.init().."_"..tostring(id),r,86400)
end
function C.register()
 if game.JobId=="" then return end
 C.remember(game.PlaceId,{job=game.JobId,code=currentCode,place=game.PlaceId,updated=os.time()})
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
 map:SetAsync(ticket,{universe=game.GameId,source=game.PlaceId,destination=destination,roles=roles,session=C.init(),code=code,created=os.time()},600)
 return ticket
end
function C.remove(ticket) pcall(function() map:RemoveAsync(ticket) end) end
function C.arrive(player)
 C.init()
 local c=cache[player]
 local record,role
 if c then record,role=c.record,c.role else record,role=recordFor(player) end
 if not record then return nil end
 if record.session and record.session~=session then warn("[Nexora] Grupo de outra sessao recusado.");return nil end
 player:SetAttribute("NexoraPapel",role)
 player:SetAttribute("NexoraMapChegada",true)
 cache[player]=nil
 return role
end
Players.PlayerRemoving:Connect(function(p) cache[p]=nil end)
return C

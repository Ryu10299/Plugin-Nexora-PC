-- TIPO: Script | ONDE: ServerScriptService | NOME: TeleportServer
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TS=game:GetService("TeleportService")
local RunService=game:GetService("RunService")
local SSS=game:GetService("ServerScriptService")
local config=require(RS:WaitForChild("TeleportConfig"))
local pasta=RS:WaitForChild("OrdemRemotes")
local preparar=SSS:WaitForChild("NexoraPrepararTeleport",30)
if not preparar or not preparar:IsA("BindableFunction") then
 warn("[Nexora] FichaServer indisponivel: os pedidos mostrarao um aviso ate corrigir a instalacao.")
end
local function remote(nome)
 local r=pasta:FindFirstChild(nome)
 if r and not r:IsA("RemoteEvent") then error("Remote de classe incorreta: "..nome) end
 if not r then r=Instance.new("RemoteEvent");r.Name=nome;r.Parent=pasta end
 return r
end
local pedido=remote("TeleportarGrupo")
local aviso=remote("TeleportAviso")
local ocupado=false
local ultima={}
local viagem=nil
local function permitido(p)
 if config.MestresAutorizados[p.UserId]==true then return true end
 return config.SomenteLista~=true and p:GetAttribute("NexoraPapel")=="Mestre"
end
local function liberar(v)
 if viagem~=v then return end
 for _,p in ipairs(v.grupo) do
  if p.Parent==Players then p:SetAttribute("NexoraFichaSalvaTeleport",nil) end
 end
 viagem=nil;ocupado=false;pasta:SetAttribute("NexoraTeleportando",false)
end
TS.TeleportInitFailed:Connect(function(p,result,msg,placeId,options)
 local v=viagem
 if not v or placeId~=v.destino or not v.membros[p] then return end
 -- Mantem o grupo restante bloqueado ate o fim da tentativa.
 v.falhas[p]=true
 aviso:FireClient(p,"Falha no teleporte: "..tostring(result)..". Sua ficha foi salva. Aguarde a liberacao.")
 warn("[Nexora] TeleportInitFailed: "..tostring(msg))
end)
Players.PlayerRemoving:Connect(function(p) ultima[p]=nil end)
pedido.OnServerEvent:Connect(function(p,indice)
 if not preparar or not preparar.Parent then preparar=SSS:FindFirstChild("NexoraPrepararTeleport") end
 if not preparar or not preparar:IsA("BindableFunction") then
  aviso:FireClient(p,"FichaServer nao iniciou. Confira FichaRegras e os erros no Output.");return
 end
 if not permitido(p) then aviso:FireClient(p,"Apenas o Mestre autorizado pode teleportar o grupo.");return end
 local agora=os.clock()
 if ultima[p] and agora-ultima[p]<(config.Intervalo or 8) then return end
 ultima[p]=agora
 if ocupado then aviso:FireClient(p,"Ja existe um teleporte em andamento.");return end
 if type(indice)~="number" or indice~=math.floor(indice) or indice<1 or indice>7 then return end
 local destino=config.Places[indice]
 if type(destino)~="number" or destino<=0 or destino~=math.floor(destino) then
  aviso:FireClient(p,"Preencha o PlaceId da place "..indice.." em TeleportConfig.");return
 end
 if destino==game.PlaceId then aviso:FireClient(p,"O grupo ja esta nessa place.");return end
 if RunService:IsStudio() then
  aviso:FireClient(p,"Teleporte exige a experiencia publicada no aplicativo Roblox.");return
 end
 local grupo=Players:GetPlayers()
 if #grupo==0 or #grupo>50 then aviso:FireClient(p,"Este teleporte atende ate 50 jogadores por servidor.");return end
 ocupado=true;pasta:SetAttribute("NexoraTeleportando",true)
 local v={grupo=grupo,destino=destino,membros={},falhas={}}
 for _,pl in ipairs(grupo) do v.membros[pl]=true end
 viagem=v
 aviso:FireAllClients("Salvando fichas antes de ir para a place "..indice.."...")
 task.spawn(function()
  local ok,salvo,motivo=pcall(function() return preparar:Invoke(grupo) end)
  if not ok or not salvo then
   liberar(v);aviso:FireAllClients("Teleporte cancelado: "..tostring(ok and motivo or salvo));return
  end
  -- Ninguem sai antes de todas as fichas terem sido confirmadas no DataStore.
  for _,pl in ipairs(grupo) do
   if pl.Parent~=Players then liberar(v);aviso:FireAllClients("Um jogador saiu. Tente novamente.");return end
  end
  local options=Instance.new("TeleportOptions")
  options.ShouldReserveServer=config.ServidorReservado~=false
  -- Nenhum dado privado nem papel de permissao e transportado pelo cliente.
  options:SetTeleportData({nexora=true,origem=game.PlaceId,destino=indice})
  aviso:FireAllClients("Fichas salvas. Teleportando o grupo para a place "..indice.."...")
  local sucesso,err=pcall(function() TS:TeleportAsync(destino,grupo,options) end)
  if not sucesso then
   liberar(v);aviso:FireAllClients("Falha ao iniciar teleporte. Fichas salvas; tente novamente.")
   warn("[Nexora] TeleportAsync: "..tostring(err));return
  end
  local limite=os.clock()+60
  repeat
   local restantes=0
   for _,pl in ipairs(grupo) do if pl.Parent==Players then restantes=restantes+1 end end
   if restantes==0 then liberar(v);return end
   task.wait(.5)
  until os.clock()>=limite
  liberar(v)
  for _,pl in ipairs(grupo) do
   if pl.Parent==Players then aviso:FireClient(pl,"Voce permaneceu na origem. Sua ficha esta salva; o Mestre pode tentar novamente.") end
  end
 end)
end)

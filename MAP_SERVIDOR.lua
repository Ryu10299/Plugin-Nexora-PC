-- Nexora V4.0.2 | Script MapServer em ServerScriptService
-- Map agora lista places e teleporta o grupo; nao administra snapshots de cena.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TS=game:GetService("TeleportService")
local Places=require(script.Parent:WaitForChild("PlacesRegras"))
local Context=require(script.Parent:WaitForChild("TeleporteContexto"))
local function ensure(parent,name,class)
 local o=parent:FindFirstChild(name)
 if o and not o:IsA(class) then error("Objeto incompativel: "..name) end
 if not o then o=Instance.new(class);o.Name=name;o.Parent=parent end
 return o
end
local rem=ensure(RS,"OrdemRemotes","Folder")
local get=ensure(rem,"MapPlacesDados","RemoteFunction")
local ctl=ensure(rem,"MapPlacesControl","RemoteFunction")
local notice=ensure(rem,"MapPlacesAviso","RemoteEvent")
local active=nil;local listing={};local last={}
local function master(p) return p.Parent==Players and p:GetAttribute("NexoraPapel")=="Mestre" end
local function alive(p) return p.Parent==Players end
local function left(op)
 local out={};for p in pairs(op.members) do if alive(p) then out[#out+1]=p end end;return out
end
local function info(op,text,kind)
 notice:FireAllClients({tipo=kind or "status",texto=text,destino=op and op.destination and op.destination.id or nil})
end
local function finish(op,text)
 if active~=op then return end
 active=nil;rem:SetAttribute("MapTeleportando",false)
 info(op,text or "Transferencia encerrada.","fim")
 -- Ticket permanece por TTL para usuarios ja a caminho; remover aqui quebraria chegadas.
end
local function retry(op,p)
 if active~=op or not op.members[p] or op.retrying[p] or not alive(p) then return end
 if (op.attempts[p] or 1)>=3 then
  op.failed[p]=true;info(op,"Nao foi possivel teleportar "..p.Name.." apos 3 tentativas. Ele permaneceu nesta place.","erro")
  return
 end
 op.retrying[p]=true
 task.delay(3,function()
  op.retrying[p]=nil
  if active~=op or not alive(p) or not op.members[p] then return end
  op.attempts[p]=(op.attempts[p] or 1)+1
  op.failed[p]=nil
  local ok,err=pcall(function() TS:TeleportAsync(op.destination.id,{p},op.options) end)
  if not ok then info(op,"Nova tentativa falhou: "..tostring(err),"erro");retry(op,p) end
 end)
end
get.OnServerInvoke=function(p,refresh)
 if not master(p) then return {erro="Apenas o Mestre pode acessar Map."} end
 if listing[p] or (last[p] and os.clock()-last[p]<2) then return {erro="Aguarde um instante antes de atualizar."} end
 last[p]=os.clock();listing[p]=true
 local ok,result=pcall(function() return {places=Places.list(refresh==true),atual=game.PlaceId,teleportando=active~=nil} end)
 listing[p]=nil
 return ok and result or {erro=tostring(result)}
end
ctl.OnServerInvoke=function(p,action,id)
 if not master(p) then return {erro="Apenas o Mestre pode teleportar o grupo."} end
 if action~="teleportar" or type(id)~="number" or id~=id or id%1~=0 or id<=0 then return {erro="Destino invalido."} end
 if active then return {erro="Um teleporte de grupo ja esta em andamento."} end
 if id==game.PlaceId then return {erro="Esta e a place atual. Escolha outra."} end
 local confirmedGroup=Players:GetPlayers()
 local op={members={},attempts={},retrying={},failed={}}
 active=op;rem:SetAttribute("MapTeleportando",true)
 local ok,result=pcall(function()
  local destination=Places.find(id)
  if not destination then error("Esta place nao pertence ao Universe atual ou foi removida.") end
  if not master(p) then error("Permissao do Mestre alterada durante a consulta.") end
  local group={}
  for _,member in ipairs(confirmedGroup) do if alive(member) then group[#group+1]=member end end
  if #group==0 then error("Nao ha jogadores para teleportar.") end
  op.destination=destination
  local flush=game:GetService("ServerStorage"):FindFirstChild("NexoraFichasFlush")
  if not flush or not flush:IsA("BindableFunction") then error("Atualize FichaServer V4.0.2 antes de teleportar.") end
  local saved=flush:Invoke(group)
  if type(saved)~="table" or not saved.ok then error(type(saved)=="table" and saved.erro or "Nao foi possivel confirmar as fichas.") end
  if not master(p) then error("Permissao do Mestre alterada durante o salvamento.") end
  local present={}
  for _,member in ipairs(group) do if alive(member) then present[#present+1]=member;op.members[member]=true;op.attempts[member]=1 end end
  group=present
  if #group==0 then error("Todos os jogadores sairam antes do envio.") end
  local options=Instance.new("TeleportOptions")
  -- Um unico servidor reservado para o grupo, inclusive em retries.
  local code=TS:ReserveServerAsync(id)
  options.ReservedServerAccessCode=code
  op.options=options;op.ticket=Context.create(id,group)
  options:SetTeleportData({nexoraMap=401,ticket=op.ticket})
  info(op,"O Mestre escolheu "..destination.nome..". Teleportando todos os jogadores...","inicio")
  local sent,why=pcall(function() TS:TeleportAsync(id,group,options) end)
  if not sent then
   info(op,"Falha inicial: "..tostring(why)..". Tentando novamente para o mesmo destino.","erro")
   for _,member in ipairs(group) do retry(op,member) end
  end
  task.delay(60,function()
   if active~=op then return end
   local remaining=left(op)
   if #remaining>0 then
    finish(op,"Transferencia encerrada: "..#remaining.." jogador(es) ainda nesta place. Confira lotacao/permissoes e tente novamente.")
   else finish(op,"Grupo enviado ao destino.") end
  end)
  return {ok=true,nome=destination.nome,total=#group}
 end)
 if not ok then
  if op.ticket then Context.remove(op.ticket) end
  finish(op,"Teleporte cancelado: "..tostring(result))
  return {erro=tostring(result)}
 end
 return result
end
TS.TeleportInitFailed:Connect(function(p,result,message,id,options)
 local op=active
 if not op or not op.destination or op.destination.id~=id or not op.members[p] then return end
 -- Nao tratar falhas de outro teleporte externo como falhas desta operacao.
 if options then
  local ok,data=pcall(function() return options:GetTeleportData() end)
  if not ok or type(data)~="table" or data.ticket~=op.ticket then return end
 end
 info(op,"Falha ao teleportar "..p.Name..": "..tostring(message)..". Tentando novamente.","erro")
 retry(op,p)
end)
Players.PlayerRemoving:Connect(function(p)
 listing[p]=nil;last[p]=nil
 local op=active
 if op then op.members[p]=nil;task.delay(.5,function() if active==op and #left(op)==0 then finish(op,"Grupo saiu desta place.") end end) end
end)
script.Destroying:Connect(function() if active then finish(active,"Map encerrado.") end end)
print("[Nexora] Map V4.0.2: places do Universe e teleporte coletivo pelo Mestre.")

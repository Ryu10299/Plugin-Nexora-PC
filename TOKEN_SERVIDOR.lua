-- Nexora V4.4.0 | Plugin PC V1.9 | TOKEN_SERVIDOR
--[[
TIPO: Script
ONDE: ServerScriptService
NOME: TokenServer
Tokens, grade por andar, selecao exclusiva e persistencia. Grade interna: nao depende do UI_Kit.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

--==============================================================
-- CONFIGURACAO
--==============================================================
local LIMITES={token=500,modelo=350,pista=400}
local LIMITE_TOTAL = 1250 -- 500 tokens + 350 modelos + 400 pistas por place
-- Sem limite de 80 pecas por jogador; permanece a protecao total do mapa.
local PECA_W = 2.6            -- largura inicial da imagem (studs)
local PECA_H = 3.8            -- altura inicial da imagem (studs)
local COLIDE = true           -- pe do token com colisor (false = so visual)
local BASE_TAM = 0.6          -- diametro fixo do disco circular do pe
local BASE_ALT = 0.12          -- altura do pe (so o suficiente pra ficar de pe)
local PE = 0.06
local TAM_MIN = 0.05          -- praticamente sem limite pra baixo
local TAM_MAX = 50000         -- praticamente sem limite pra cima

--==============================================================
-- PASTAS / REMOTES
--==============================================================
local function pastaEm(pai, nome)
	local f = pai:FindFirstChild(nome)
	if not f then
		f = Instance.new("Folder")
		f.Name = nome
		f.Parent = pai
	end
	return f
end

local pecasFolder = pastaEm(workspace, "OrdemPecas")
local remotes = pastaEm(ReplicatedStorage, "OrdemRemotes")

local function remote(nome, classe)
	local r = remotes:FindFirstChild(nome)
	if r and r.ClassName ~= classe then
		r:Destroy()
		r = nil
	end
	if not r then
		r = Instance.new(classe)
		r.Name = nome
		r.Parent = remotes
	end
	return r
end

local pecaControl = remote("PecaControl", "RemoteEvent")
local getDados = remote("GetPecaDados", "RemoteFunction")
local pecaAviso = remote("PecaAviso", "RemoteEvent")

--==============================================================
-- ESTADO
--==============================================================
local selecionar = remote("SelecionarToken", "RemoteFunction")
local pedidosEvento=remote("PedidosColocacao","RemoteEvent")
local pedidosDados=remote("PedidosColocacaoDados","RemoteFunction")
local papeis = {}    -- [userId] = "Mestre" / "Player"
local boards = {}    -- ["userId"] = { extras = {}, pastas = {}, mapa = {} }
local Context=require(script.Parent:WaitForChild("TeleporteContexto"))
local sessionKey=Context.storageKey()
local migrationSnapshot=nil
local sceneRevision=0
local libraryStore=nil
local libraryLoaded={};local libraryBusy={};local libraryOwners={};local librarySignatures={};local libraryRetryAt={}
local ensureMasterLibrary,saveMasterLibraries
local function mergeList(old,new,key,deleted)
 local out,seen={},{}
 for _,item in ipairs(type(new)=="table" and new or {}) do
  local id=item[key];if id~=nil and not (deleted and deleted[tostring(id)]) then out[#out+1]=item;seen[tostring(id)]=true end
 end
 for _,item in ipairs(type(old)=="table" and old or {}) do
  local id=item[key];if id~=nil and not seen[tostring(id)] and not (deleted and deleted[tostring(id)]) then out[#out+1]=item;seen[tostring(id)]=true end
 end
 return out
end
local function mergeSources(old,new)
 local list=mergeList(old,new,"nome")
 local newer={}
 for _,v in ipairs(type(old)=="table" and old or {}) do newer[v.nome]=v end
 for i,v in ipairs(list) do
  local previous=newer[v.nome]
  if previous and (tonumber(previous.stamp) or 0)>(tonumber(v.stamp) or 0) then list[i]=previous end
 end
 local archived={}
 for _,v in ipairs(list) do if v.original and v.oculto then archived[v.original]=math.max(archived[v.original] or 0,tonumber(v.stamp) or 0) end end
 for _,v in ipairs(list) do if archived[v.nome] and (tonumber(v.stamp) or 0)<=archived[v.nome] then v.oculto=true end end
 return list
end
local function mergeBoard(old,new)
 old=type(old)=="table" and old or {};new=type(new)=="table" and new or {}
 local out={};for k,v in pairs(new) do out[k]=v end
 out.deletedTokens={};out.deletedPistas={}
 for _,field in ipairs({"deletedTokens","deletedPistas"}) do
  for k,v in pairs(old[field] or {}) do out[field][k]=v end
  for k,v in pairs(new[field] or {}) do out[field][k]=v end
 end
 out.tokens=mergeList(old.tokens,new.tokens,"id",out.deletedTokens)
 out.pistas=mergeList(old.pistas,new.pistas,"id",out.deletedPistas)
 return out
end
local lastPositions={}
local refreshPending=false
local refreshReturn=function() end
local unresolvedPieces={}
local retainedSources={}
local restorationWarnings={}
local transferCommitted=false
local seq = 0
local mudou = false

local function chave(p)
	return tostring(p.UserId)
end

local function boardDe(p)
	local k = chave(p)
	local b = boards[k]
	if type(b) ~= "table" then
		b = { extras = {}, pastas = {}, mapa = {}, pistas = {}, cores = {} }
		boards[k] = b
	end
	if type(b.extras) ~= "table" then b.extras = {} end
 if type(b.tokens) ~= "table" then b.tokens = {} end
	if type(b.pastas) ~= "table" then b.pastas = {} end
	if type(b.mapa) ~= "table" then b.mapa = {} end
 if type(b.pistas) ~= "table" then b.pistas = {} end
 if type(b.cores) ~= "table" then b.cores = {} end
	return b
end

local function ehMestre(p)
	return p:GetAttribute("NexoraPapel") == "Mestre"
end

local RESERVADAS={Tokens=true,TODAS=true,Todos=true,["3DModelos"]=true,Modelos=true,Pistas=true}
local CORES_PASTA={Vermelho=true,Roxo=true,["Amarelo Dourado"]=true,Cinza=true,Branca=true,Laranja=true,Verde=true,Azul=true,Rosa=true,Marrom=true,Turquesa=true,Preta=true}
local movimentacoes={}
local selecionados = {}
local function liberar(p)
 local m = selecionados[p]
 if m and m.Parent and m:GetAttribute("SelecionadorId") == p.UserId then
  m:SetAttribute("SelecionadorId", nil); m:SetAttribute("SelecionadorNome", nil)
 end
 selecionados[p] = nil
 movimentacoes[p]=nil
end
local function podeMexer(p, m, movimento)
 if not p:GetAttribute("NexoraPapel") then return false end
 local ocupante = m:GetAttribute("SelecionadorId")
 if ocupante and ocupante ~= p.UserId then return false end
	if m:GetAttribute("Pista") == true then return ehMestre(p) end
	if ehMestre(p) then return true end
 if movimento and m:GetAttribute("MovimentoLivre")==true then return true end
	local d = tonumber(m:GetAttribute("Dono"))
	if d == nil or d == 0 then return true end   -- token antigo, sem dono
	return d == p.UserId
end

local selectedGroups={}
local function clearGroup(p)
 for _,m in ipairs(selectedGroups[p] or {}) do
  if m.Parent and m:GetAttribute("SelecionadorId")==p.UserId then m:SetAttribute("SelecionadorId",nil);m:SetAttribute("SelecionadorNome",nil) end
 end
 selectedGroups[p]=nil;liberar(p)
end
selecionar.OnServerInvoke=function(p,m)
 if remotes:GetAttribute("CenaCarregando")==true or remotes:GetAttribute("MapTeleportando")==true then return false end
 if m==nil then clearGroup(p);return true end
 local group=type(m)=="table" and m or {m}
 if #group==0 or #group>LIMITE_TOTAL or not p:GetAttribute("NexoraPapel") then return false end
 local accepted,seen={},{}
 for _,item in ipairs(group) do
  if typeof(item)~="Instance" or not item:IsA("Model") or item.Parent~=pecasFolder or seen[item] or not podeMexer(p,item,true) then return false end
  if not ehMestre(p) and not item:GetAttribute("Revelado") and item:GetAttribute("Dono")~=p.UserId then return false end
  seen[item]=true;accepted[#accepted+1]=item
 end
 clearGroup(p);selectedGroups[p]=accepted
 if #accepted==1 then selecionados[p]=accepted[1] end
 for _,item in ipairs(accepted) do item:SetAttribute("SelecionadorId",p.UserId);item:SetAttribute("SelecionadorNome",p.Name) end
 return true
end
Players.PlayerRemoving:Connect(clearGroup)
--==============================================================
-- CATALOGO DE IMAGENS
--==============================================================
local function assetDigits(id)
 if type(id)~="string" and type(id)~="number" then return nil end
 local text=tostring(id):match("^%s*(.-)%s*$")
 local num=text:match("^rbxassetid://(%d+)") or text:match("[?&]id=(%d+)")
  or text:match("/store/asset/(%d+)") or text:match("/library/(%d+)")
  or text:match("/catalog/(%d+)") or text:match("^%d+$")
 if not num then for block in text:gmatch("%d+") do if not num or #block>#num then num=block end end end
 if not num or #num>20 or not num:match("[1-9]") then return nil end
 return num
end
local function normalizar(id)
 local num=assetDigits(id);return num and "rbxassetid://"..num or nil
end

-- Catalogo V4.4.0: definicoes independentes das pecas colocadas no mapa.
local function encontrarToken(p, id)
 if type(id)~="string" then return nil end
 for _,t in ipairs(boardDe(p).tokens) do if t.id==id then return t end end
end
local function validarToken(t)
 if type(t)~="table" then return nil,"Dados invalidos." end
 local nome=type(t.nome)=="string" and t.nome:match("^%s*(.-)%s*$") or ""
 if nome=="" or #nome>80 then return nil,"Informe um nome de ate 80 bytes." end
 local f1,c1=normalizar(t.frente1),normalizar(t.costas1)
 if f1 and (t.costas1==nil or t.costas1=="") then c1=f1 end
 if not f1 or not c1 then return nil,"Preencha Frente 1 e Costas 1 com IDs validos." end
 local f2,c2=normalizar(t.frente2),normalizar(t.costas2)
 local tem2=(t.frente2~=nil and t.frente2~="") or (t.costas2~=nil and t.costas2~="")
 if tem2 and not (f2 and c2) then return nil,"Preencha Frente 2 e Costas 2 juntas, ou deixe ambas vazias." end
 return {nome=nome,frente1=f1,costas1=c1,frente2=f2,costas2=c2}
end
local function atributosToken(m,t)
 m:SetAttribute("NomeToken",t.nome)
 for _,k in ipairs({"frente1","costas1","frente2","costas2"}) do m:SetAttribute(k,t[k]) end
 m:SetAttribute("TokenDefId",t.id)
 m:SetAttribute("Aparencia",1)
 m:SetAttribute("ImageId",t.frente1)
end

--==============================================================
-- PASTA DE MODELOS 3D DO MAPA (Tokens / Token)
--==============================================================
local function pastaObjetos()
 local f = workspace:FindFirstChild("3DModelos")
 if not f then
  f = workspace:FindFirstChild("Tokens") or workspace:FindFirstChild("Token")
  if f then f.Name = "3DModelos" else f = pastaEm(workspace, "3DModelos") end
 end
 return f
end
local function pastaPistas() return pastaEm(workspace,"Pistas") end
local function limparModelo(m)
 m.Archivable=true
 for _, v in ipairs(m:GetDescendants()) do
  v.Archivable=true
  if v:IsA("LuaSourceContainer") or v:IsA("Light") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false end
 end
end
local function limparPista(m)
 limparModelo(m)
 for _,o in ipairs(m:GetDescendants()) do
  if o:IsA("BasePart") then o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
  elseif o:IsA("Sound") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") then o:Destroy() end
 end
end
local function criarPistaImagem(nome,frente,tras)
 local mod=script.Parent:FindFirstChild("PistaImagem")
 if not mod then warn("[Nexora] Instale o ModuleScript PistaImagem em ServerScriptService.");return nil end
 local ok,m=pcall(function() return require(mod).criar(nome,frente,tras) end)
 if not ok then warn("[Nexora] PistaImagem: "..tostring(m));return nil end
 return m
end
local function carregarAsset(id)
 local ok,m=pcall(function() return game:GetService("AssetService"):LoadAssetAsync(id) end)
 if ok and m then return true,m end
 return pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
end
local imagemCache={}
local imagemRetryAt={}
local function resolverImagem(id)
 local clean=normalizar(id);if not clean then return id end
 if imagemCache[clean] then return imagemCache[clean] end
 if imagemRetryAt[clean] and os.clock()<imagemRetryAt[clean] then return clean end
 local num=tonumber(clean:match("(%d+)"))
 local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfoAsync(num) end)
 if not ok then ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end) end
 if ok and info and info.AssetTypeId==Enum.AssetType.Image.Value then imagemCache[clean]=clean;return clean end
 local loaded,pack=carregarAsset(num)
 if loaded and pack then
  local objects={pack};for _,v in ipairs(pack:GetDescendants()) do table.insert(objects,v) end
  local texture
  for _,v in ipairs(objects) do
   if v:IsA("Decal") or v:IsA("Texture") then
    local readable,tex=pcall(function() return v.Texture end)
    if not readable then tex=nil end
    if not tex or tex=="" then
     local got,value=pcall(function() return v.TextureContent.Uri end)
     if got then tex=value end
    end
    if not tex or tex=="" then
     local got,value=pcall(function() return v.ColorMapContent.Uri end)
     if got then tex=value end
    end
    if type(tex)=="string" and tex~="" then texture=tex;break end
   end
  end
  pack:Destroy()
  if texture then imagemCache[clean]=texture;return texture end
 end
 if ok and info and info.AssetTypeId==Enum.AssetType.Decal.Value then
  warn("[Nexora] Adesivo nao convertido: "..clean..". Confira Allow Loading Third Party Assets e permissoes, ou cole o ID de Texture da propriedade do adesivo.")
 end
 -- Cadastro preserva o ID mesmo se a conversao de adesivo nao estiver autorizada.
 imagemRetryAt[clean]=os.clock()+60
 return clean
end
local function importar(p, id)
 local num = tonumber(assetDigits(id))
 if not num then return false end
 local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
 if not ok then pecaAviso:FireClient(p, {erro="Nao foi possivel consultar o ID."}); return false end
 if info.AssetTypeId ~= Enum.AssetType.Model.Value then
  pecaAviso:FireClient(p,{erro="Para imagens, use Adicionar e cadastre as faces do token."});return false
 end
 local pasta = pastaObjetos()
 local nome = "ID_" .. tostring(num)
 if pasta:FindFirstChild(nome) then return true end
 local certo, pacote = carregarAsset(num)
 if not certo or not pacote then pecaAviso:FireClient(p, {erro="Model nao autorizado para importacao nesta experiencia."}); return false end
 if not p.Parent or remotes:GetAttribute("MapTeleportando")==true then pacote:Destroy();return false end
 if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();pecaAviso:FireClient(p,{erro="Modelo sem partes 3D."});return false end
 pacote.Name = nome
 limparModelo(pacote)
 pacote:SetAttribute("AssetId", num);pacote:SetAttribute("CatalogoStamp",DateTime.now().UnixTimestampMillis);pacote:SetAttribute("CatalogoDono",p.UserId)
 pacote.Parent = pasta;mudou=true
 print("[OrdemP] Model importado: " .. nome)
 return true
end
local function arquivarFonte(fonte,pista)
 local nome=fonte.Name
 local novo="__NX_"..HttpService:GenerateGUID(false)
 fonte:SetAttribute("CatalogoStamp",DateTime.now().UnixTimestampMillis)
 fonte:SetAttribute("CatalogoOculto",true)
 fonte:SetAttribute("NomeCatalogoOriginal",nome)
 fonte.Name=novo
 -- Mantem as copias fisicas e o examinador apontando para a fonte arquivada.
 for _,m in ipairs(pecasFolder:GetChildren()) do
  if m:GetAttribute("Tipo")=="obj" and (m:GetAttribute("Pista")==true)==pista and m:GetAttribute("TokenName")==nome then m:SetAttribute("TokenName",novo) end
 end
 if pista then
  for _,bd in pairs(boards) do for _,v in ipairs(bd.pistas or {}) do if v.modelo==nome then v.modelo=novo end end end
 end
 return novo
end
local function listaObjetos()
 local out,seen,archived={},{},{}
 local folder=pastaObjetos()
 for _,m in ipairs(folder:GetChildren()) do
  if m:GetAttribute("CatalogoOculto")==true and m:GetAttribute("NomeCatalogoOriginal") then archived[m:GetAttribute("NomeCatalogoOriginal")]=true end
  if (m:IsA("Model") or m:IsA("BasePart")) and m:GetAttribute("CatalogoOculto")~=true then out[#out+1]=m.Name;seen[m.Name]=true end
 end
 for name,v in pairs(retainedSources[folder.Name] or {}) do
  if not seen[name] and not archived[name] and not v.oculto then out[#out+1]=name end
 end
 table.sort(out);return out
end
--==============================================================
-- PECAS
--==============================================================
local function parte(nome, tamanho)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.CastShadow = false
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local sincronizarColisao=function() end
local function aplicar(m)
	local corpo = m:FindFirstChild("Corpo")
	local base = m:FindFirstChild("Base")
	if not (corpo and base) then return end

	local w = tonumber(m:GetAttribute("W")) or PECA_W
	local h = tonumber(m:GetAttribute("H")) or PECA_H
	local fx, fz = base.Position.X, base.Position.Z
	local fy = base.Position.Y + (m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2)

	corpo.Size = Vector3.new(w, h, 0.4)
	corpo.CFrame = CFrame.new(fx, fy + PE + h / 2, fz)
	base.Shape=Enum.PartType.Cylinder
 base.Size=Vector3.new(BASE_ALT,BASE_TAM,BASE_TAM)
 base.CFrame = CFrame.new(fx, fy + (m:GetAttribute("Invertido")==true and -BASE_ALT/2 or BASE_ALT/2), fz)*CFrame.Angles(0,0,math.pi/2+(m:GetAttribute("Invertido")==true and math.pi or 0))
 corpo.CanCollide=false
	-- o pe SEMPRE colide (mesmo escondido): e ele que segura o token de pe
	base.CanCollide = COLIDE and m:GetAttribute("Tipo")~="obj" and m:GetAttribute("CenaSemColisao")~=true
	base.CanQuery = false
	base.CanTouch = false
	base.Transparency = 1
	-- Tokens podem deitar sem alterar o apoio da base.
	local roll=m:GetAttribute("Invertido")==true and math.pi or 0
 corpo.CFrame = CFrame.new(fx, fy + (m:GetAttribute("Invertido")==true and -1 or 1)*(PE + corpo.Size.Y / 2), fz)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),roll)
 -- Inversao usa apoio no teto: disco colidente acima da imagem.
 -- Corpo e imagem descem a partir da face inferior do teto.
 if m:GetAttribute("Tipo")=="img" and m:GetAttribute("Pista")~=true and m:GetAttribute("Deitado")==true then
  corpo.CFrame=CFrame.new(fx,fy+(m:GetAttribute("Invertido")==true and -1 or 1)*(.08+PE),fz)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)*CFrame.Angles(-math.pi/2,0,roll)
 end
 base:SetAttribute("Invertido",m:GetAttribute("Invertido")==true)
 sincronizarColisao(m)
end

local function contarDo(p)
	local n = 0
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("Dono") == p.UserId then
			n = n + 1
		end
	end
	return n
end

-- monta a peca (usado ao vivo e ao carregar do DataStore)
local function montar(tipo, valor, pos, w, h, revelado, luz, dono)
	seq = seq + 1
	local m = Instance.new("Model")
	m.Name = "Peca_" .. seq

	local base = parte("Base", Vector3.new(BASE_ALT, BASE_TAM, BASE_TAM))
	base.Shape=Enum.PartType.Cylinder
 base.CFrame = CFrame.new(pos.X, pos.Y + BASE_ALT / 2, pos.Z)*CFrame.Angles(0,0,math.pi/2)
	base.CanQuery = false
	base.Parent = m

	local corpo = parte("Corpo", Vector3.new(w, h, 0.4))
	corpo.CFrame = CFrame.new(pos.X, pos.Y + PE + h / 2, pos.Z)
	corpo.Parent = m

	m.PrimaryPart = corpo
	m:SetAttribute("Tipo", tipo)
	if tipo == "obj" then
		m:SetAttribute("TokenName", tostring(valor))
	else
		m:SetAttribute("ImageId", tostring(valor))
	end
	m:SetAttribute("Invertido",false)
 m:SetAttribute("RotacaoInicial",0)
 m:SetAttribute("RotacaoY",0)
 m:SetAttribute("BaseAlt",BASE_ALT)
 m:SetAttribute("W", w)
	m:SetAttribute("H", h)
	m:SetAttribute("Revelado", revelado == true)
	m:SetAttribute("Luz", tipo=="img" and luz == true)
 m:SetAttribute("Deitado",false)
	m:SetAttribute("Dono", tonumber(dono) or 0)
	m.Parent = pecasFolder

	aplicar(m)
	return m
end

local function categoria(tipo,pista) return pista==true and "pista" or (tipo=="obj" and "modelo" or "token") end
local function quantidadeCategoria(cat)
 local n=0
 for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") and categoria(m:GetAttribute("Tipo"),m:GetAttribute("Pista"))==cat then n=n+1 end end
 for _,it in pairs(unresolvedPieces) do if categoria(it.t,it.pista)==cat then n=n+1 end end
 return n
end
local function criarPeca(p,tipo,valor,pos,w,h,pista)
 local cat=categoria(tipo,pista)
 if quantidadeCategoria(cat)>=LIMITES[cat] then pecaAviso:FireClient(p,{erro="Limite por place: "..LIMITES[cat].." "..cat.."s."});return nil end
 local pending=0;for _ in pairs(unresolvedPieces) do pending=pending+1 end
 if #pecasFolder:GetChildren()+pending>=LIMITE_TOTAL then return nil end
 local m=montar(tipo,valor,pos,w,h,false,false,p.UserId)
 if pista then m:SetAttribute("Pista",true);m:SetAttribute("Luz",false) end
 m:SetAttribute("NexoraPieceId",HttpService:GenerateGUID(false))
 m:SetAttribute("MovimentoLivre",ehMestre(p));mudou=true;return m
end

local function posicaoOk(pos)
	if typeof(pos) ~= "Vector3" then return nil end
	if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z or math.abs(pos.X)==math.huge or math.abs(pos.Y)==math.huge or math.abs(pos.Z)==math.huge then return nil end
	return pos
end

local function tamanhoOk(v)
	v = tonumber(v)
	if not v or v ~= v then return nil end
	return math.clamp(v, TAM_MIN, TAM_MAX)
end

local avisoTipo = false
local function pecaDoCliente(p, m)
	if typeof(m) ~= "Instance" then
		if not avisoTipo then
			avisoTipo = true
			warn("[OrdemP] acao recusada: veio " .. typeof(m) .. " no lugar da peca - o cliente precisa mandar o Model")
		end
		return nil
	end
	if not m:IsA("Model") then return nil end
	if m.Parent ~= pecasFolder then return nil end
	return m
end

--==============================================================
-- SALVAR / CARREGAR
--==============================================================
local store, temStore = nil, false
local recoveryStore=nil
pcall(function() store=DataStoreService:GetDataStore("OrdemP_Pecas_v2") end)
temStore=store~=nil
pcall(function() libraryStore=DataStoreService:GetDataStore("Nexora_MasterImports_v406") end)
pcall(function() recoveryStore=DataStoreService:GetDataStore("Nexora_SceneRecovery_v406") end)

local function serializarPecas()
	local lista = {}
 for _,it in pairs(unresolvedPieces) do lista[#lista+1]=it end
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then
			local base = m:FindFirstChild("Base")
			if base then
				if not m:GetAttribute("NexoraPieceId") then m:SetAttribute("NexoraPieceId",HttpService:GenerateGUID(false)) end
    table.insert(lista, {uid=m:GetAttribute("NexoraPieceId"),
					t = m:GetAttribute("Tipo") or "img",
					v = m:GetAttribute("ImageId") or m:GetAttribute("TokenName") or "",
					x = base.Position.X,
					y = base.Position.Y + (m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2),
					z = base.Position.Z,
					w = tonumber(m:GetAttribute("W")) or PECA_W,
					h = tonumber(m:GetAttribute("H")) or PECA_H,
     profundidade=tonumber(m:GetAttribute("D")),
     token={id=m:GetAttribute("TokenDefId"),nome=m:GetAttribute("NomeToken"),frente1=m:GetAttribute("frente1"),costas1=m:GetAttribute("costas1"),frente2=m:GetAttribute("frente2"),costas2=m:GetAttribute("costas2")},
     aparencia=m:GetAttribute("Aparencia") or 1,invertido=m:GetAttribute("Invertido")==true,deitado=m:GetAttribute("Deitado")==true,
     rotacaoInicial=m:GetAttribute("RotacaoInicial") or m:GetAttribute("RotacaoY") or 0,
     rotacao=tonumber(m:GetAttribute("RotacaoY")) or 0,
     livre=m:GetAttribute("MovimentoLivre")==true,colisao=m:GetAttribute("Colisao")==true,travado=m:GetAttribute("Travado")==true,semColisao=m:GetAttribute("CenaSemColisao")==true,
     pista=m:GetAttribute("Pista")==true,pistaId=m:GetAttribute("PistaId"),
					r = m:GetAttribute("Revelado") == true,
					l = m:GetAttribute("Luz") == true,
					d = tonumber(m:GetAttribute("Dono")) or 0,
				})
			end
		end
	end
	return lista
end

local function regrasCenas()
 local mod=script.Parent:FindFirstChild("CenaRegras")
 if not mod or not mod:IsA("ModuleScript") then return nil end
 local ok,r=pcall(require,mod);return ok and r or nil
end
local function salvarFonteCena(m)
 local r=regrasCenas();if not r then return nil end
 local ok,nodes=pcall(r.capture,{m});return ok and nodes or nil
end
local function restaurarFonteCena(v,parent)
 local r=regrasCenas();if not r then return false end
 local ok,roots=pcall(r.build,v.nodes)
 if not ok or #roots~=1 then return false end
 local m=roots[1];m.Name=v.nome;m:SetAttribute("NexoraCenaFonte",true);m:SetAttribute("CatalogoOculto",v.oculto==true);m.Parent=parent;return true
end
local ultimoSalve = 0
local saving=false
local loadFailed=false
local lastLoadError=nil
local loaded=false
local function readKey(key)
 local options
 pcall(function() options=Instance.new("DataStoreGetOptions");options.UseCache=false end)
 local ok,value
 for attempt=1,3 do
  ok,value=pcall(function() return store:GetAsync(key,options) end)
  if ok then return value end
  task.wait(attempt)
 end
 error("Leitura falhou; dados preservados: "..tostring(value))
end
local function catalogSnapshot(folder)
 local out={}
 for _,m in ipairs(folder:GetChildren()) do
  if m:IsA("Model") or m:IsA("BasePart") then
   local nodes=salvarFonteCena(m)
   local id=tonumber(m:GetAttribute("AssetId"))
   local v={nome=m.Name,stamp=m:GetAttribute("CatalogoStamp"),original=m:GetAttribute("NomeCatalogoOriginal"),dono=m:GetAttribute("CatalogoDono"),oculto=m:GetAttribute("CatalogoOculto")==true}
   if id then v.id=id end
   if nodes then v.nodes=nodes
   elseif m:GetAttribute("ImagemPista")==true then v.imagem=true;v.frente=m:GetAttribute("Frente");v.tras=m:GetAttribute("Tras")
   elseif id then v.id=id;warn("[Nexora] Fonte "..m.Name.." salva por ID; geometria nao serializavel.")
   else
    local previous=(retainedSources[folder.Name] or {})[m.Name]
    if previous then v=previous else error("Fonte sem snapshot nem ID: "..m.Name..". Converta CSG para MeshPart.") end
   end
   out[#out+1]=v
  end
 end
 local found={};for _,v in ipairs(out) do found[v.nome]=true end
 for name,v in pairs(retainedSources[folder.Name] or {}) do if not found[name] then out[#out+1]=v end end
 return out
end
local function avatarSnapshot()
 local out=lastPositions
 for _,p in ipairs(Players:GetPlayers()) do
  local char=p.Character
  if char then out[tostring(p.UserId)]={char:GetPivot():GetComponents()} end
 end
 return out
end
local function salvar(agora)
 if not temStore then return false,"DataStore indisponivel." end
 if transferCommitted then return true end
 if not loaded or loadFailed then return false,"Leitura/restauracao incompleta; salvamento bloqueado para preservar dados." end
 if remotes:GetAttribute("CenaCarregando")==true then return false,"Cena carregando." end
 if not agora and (not mudou or os.clock()-ultimoSalve<3) then return true end
 for _,p in ipairs(Players:GetPlayers()) do
  if ehMestre(p) and ensureMasterLibrary then local ok,why=ensureMasterLibrary(p);if not ok then remotes:SetAttribute("NexoraBibliotecaAviso",tostring(why)) end end
 end
 local deadline=os.clock()+20
 while saving and os.clock()<deadline do task.wait(.05) end
 if saving then return false,"Salvamento ocupado." end
 saving=true;mudou=false
 local secondaryWarning=nil
 local ok,err=pcall(function()
  local payload={v=410,operation=HttpService:GenerateGUID(false),expectedRevision=sceneRevision,session=Context.init(),identityKind=Context.kind(),permanent=Context.isPermanent(),place=game.PlaceId,updated=os.time(),pecas=serializarPecas(),
   modelos=catalogSnapshot(pastaObjetos()),pistas=catalogSnapshot(pastaPistas()),boards=boards,papeis=papeis,avatars=avatarSnapshot()}
  -- Congela o snapshot antes de ceder ao DataStore; nunca mistura catalogo e pecas de instantes diferentes.
  local encoded=HttpService:JSONEncode(payload)
  if #encoded>3800000 then error("Cena excede 3,8 MB. Reduza a complexidade dos modelos; dados anteriores preservados.") end
  payload=HttpService:JSONDecode(encoded)
  local done,why
  for attempt=1,3 do
   done,why=pcall(function() return store:UpdateAsync(sessionKey,function(previous)
      if previous==nil and migrationSnapshot then previous=migrationSnapshot end
      if type(previous)=="table" and previous.session and previous.session~=payload.session and previous~=migrationSnapshot then error("Save pertence a outra campanha; sobrescrita bloqueada.") end
      local scenes={}
      if type(previous)=="table" then for k,v in pairs(previous.scenes or {}) do scenes[k]=v end end
      local oldScene=scenes[tostring(game.PlaceId)]
      if type(oldScene)=="table" and oldScene.operation==payload.operation then return previous end
      local rev=type(oldScene)=="table" and (tonumber(oldScene.revision) or 0) or 0
      if rev~=payload.expectedRevision then error("Outra instancia alterou esta scene. Salvamento bloqueado para nao perder dados; reentre apos encerrar a outra instancia.") end
      scenes[tostring(game.PlaceId)]={pecas=payload.pecas,avatars=payload.avatars,updated=payload.updated,revision=rev+1,operation=payload.operation}
      local combined={v=406,session=payload.session,identityKind=payload.identityKind,permanent=payload.permanent,updated=payload.updated,scenes=scenes,
       modelos=mergeSources(type(previous)=="table" and previous.modelos,payload.modelos),
       pistas=mergeSources(type(previous)=="table" and previous.pistas,payload.pistas),boards={},papeis={}}
      if type(previous)=="table" then
       for k,v in pairs(previous.boards or {}) do combined.boards[k]=v end
       for k,v in pairs(previous.papeis or {}) do combined.papeis[k]=v end
      end
      for k,v in pairs(payload.boards or {}) do combined.boards[k]=mergeBoard(combined.boards[k],v) end
      for k,v in pairs(payload.papeis or {}) do combined.papeis[k]=v end
      if #HttpService:JSONEncode(combined)>3800000 then error("Sessao excede 3,8 MB; cenas anteriores preservadas.") end
      return combined
     end) end)
   if done then break end
   task.wait(attempt)
  end
  if not done then
   -- A timeout can occur AFTER backend commit. Verify the operation before failing.
   local read,last=pcall(function() return readKey(sessionKey) end)
   local savedScene=read and type(last)=="table" and last.scenes and last.scenes[tostring(game.PlaceId)]
   if type(savedScene)=="table" and savedScene.operation==payload.operation then done=true;why=last end
  end
  if not done then error(why) end
  -- A gravacao principal foi confirmada: atualiza revisao antes do backup,
  -- para uma falha do backup nao tornar a proxima tentativa um falso conflito.
  local confirmedScene=type(why)=="table" and why.scenes and why.scenes[tostring(game.PlaceId)]
  sceneRevision=type(confirmedScene)=="table" and (tonumber(confirmedScene.revision) or (sceneRevision+1)) or sceneRevision+1
  if saveMasterLibraries then
   local libOk,libWhy=saveMasterLibraries()
   if not libOk then secondaryWarning="Scene salva; biblioteca pessoal pendente: "..tostring(libWhy) end
  end
  if recoveryStore then
   local backupOk,backupWhy
   local backupKey=Context.key()
   for attempt=1,3 do
    backupOk,backupWhy=pcall(function() recoveryStore:UpdateAsync(backupKey,function(old)
     local result={current=payload,updated=payload.updated}
     if type(old)=="table" and type(old.current)=="table" then
      result.previous=old.current
      -- Nao exceder o teto da API; preserva o backup atual se nao couber historico.
      if #HttpService:JSONEncode(result)>3800000 then result.previous=nil end
     end
     if #HttpService:JSONEncode(result)>3800000 then error("Backup excede 3,8 MB.") end
     return result
    end) end)
    if backupOk then break end;task.wait(attempt)
   end
   if not backupOk then secondaryWarning=(secondaryWarning and secondaryWarning.." | " or "").."Scene salva; backup auxiliar pendente: "..tostring(backupWhy) end
  end
 end)
 saving=false
 if ok then
  ultimoSalve=os.clock();remotes:SetAttribute("NexoraSaveEstado","salvo")
  remotes:SetAttribute("NexoraSaveAviso",secondaryWarning)
  if secondaryWarning then warn("[Nexora] "..secondaryWarning);pecaAviso:FireAllClients({avisoPersistencia=secondaryWarning}) end
  return true,secondaryWarning
 end
 mudou=true;remotes:SetAttribute("NexoraSaveEstado","erro")
 warn("[Nexora] Cena nao salva: "..tostring(err))
 pecaAviso:FireAllClients({erro="Cena nao salva: "..tostring(err)})
 return false,tostring(err)
end

local function reconstruir(it,semColisao)
 if type(it)~="table" then return nil end
 	local pos = Vector3.new(tonumber(it.x) or 0, tonumber(it.y) or 0, tonumber(it.z) or 0)
 	local tipo = (it.t == "obj") and "obj" or "img"
 	local w = tonumber(it.w) or PECA_W
 	local h = tonumber(it.h) or PECA_H
 	local m=montar(tipo, it.v or "", pos, w, h, it.r == true, it.l == true, tonumber(it.d) or 0)
   m:SetAttribute("NexoraPieceId",it.uid or HttpService:GenerateGUID(false))
   m:SetAttribute("CenaSemColisao",semColisao==true or it.semColisao==true)
   m:SetAttribute("MovimentoLivre",it.livre==true);m:SetAttribute("Colisao",not semColisao and it.colisao==true);m:SetAttribute("Travado",it.travado==true)
   if it.profundidade then m:SetAttribute("D",tonumber(it.profundidade)) end
   m:SetAttribute("Invertido",it.invertido==true)
   m:SetAttribute("Deitado",tipo=="img" and it.pista~=true and it.deitado==true)
   if it.invertido==true then local base=m:FindFirstChild("Base");base.CFrame=CFrame.new(pos.X,pos.Y-BASE_ALT/2,pos.Z)*CFrame.Angles(0,0,math.pi/2) end
   m:SetAttribute("RotacaoY",(tonumber(it.rotacao) or 0)%360)
   m:SetAttribute("RotacaoInicial",(tonumber(it.rotacaoInicial) or tonumber(it.rotacao) or 0)%360)
   if it.pista==true then m:SetAttribute("Luz",false);m:SetAttribute("Pista",true);m:SetAttribute("PistaId",it.pistaId);m:SetAttribute("Revelado",it.r==true) end
   if tipo=="img" then
    local t=type(it.token)=="table" and validarToken(it.token) or nil
    if t then t.id=it.token.id;atributosToken(m,t)
    else atributosToken(m,{nome="Token antigo",frente1=it.v,costas1=it.v}) end
    if it.aparencia==2 and m:GetAttribute("frente2") and m:GetAttribute("costas2") then m:SetAttribute("Aparencia",2) end
   end
   aplicar(m)
 return m
end

local savedAvatars={}
local avatarHooks={}
local playersHooked=false
local function restoreOne(list,folder,pista)
 for _,v in ipairs(type(list)=="table" and list or {}) do
  if type(v)~="table" or type(v.nome)~="string" then error("Catalogo invalido") end
  local m=folder:FindFirstChild(v.nome)
  if not m then
   if type(v.nodes)=="table" then
    local rebuilt=restaurarFonteCena(v,folder)
    if not rebuilt and tonumber(v.id) then
     local got,obj=carregarAsset(tonumber(v.id))
     if got and obj then limparModelo(obj);obj.Name=v.nome;obj.Parent=folder;rebuilt=true end
    end
    if not rebuilt then error("Fonte nao restaurada: "..v.nome..". Confira acesso ao asset e CenaRegras.") end
    m=folder:FindFirstChild(v.nome)
   elseif v.imagem then
    m=criarPistaImagem(v.nome,v.frente,v.tras)
    if not m then error("Imagem da pista nao restaurada: "..v.nome) end
    m.Parent=folder
   elseif tonumber(v.id) then
    local ok,obj=carregarAsset(tonumber(v.id))
    if not ok or not obj then error("Modelo nao autorizado: "..v.nome) end
    m=obj;limparModelo(m);m.Name=v.nome;m:SetAttribute("AssetId",tonumber(v.id));m.Parent=folder
   else error("Fonte sem geometria/ID: "..v.nome) end
  end
  m:SetAttribute("CatalogoStamp",v.stamp);m:SetAttribute("NomeCatalogoOriginal",v.original);m:SetAttribute("AssetId",tonumber(v.id));m:SetAttribute("CatalogoDono",tonumber(v.dono));m:SetAttribute("CatalogoOculto",v.oculto==true)
  if pista then m:SetAttribute("Pista",true) end
 end
end
local function restoreCatalog(list,folder,pista)
 retainedSources[folder.Name]=retainedSources[folder.Name] or {}
 for _,v in ipairs(type(list)=="table" and list or {}) do
  if type(v)=="table" and type(v.nome)=="string" then
   retainedSources[folder.Name][v.nome]=v
   local ok,why=pcall(function() restoreOne({v},folder,pista) end)
   if not ok then restorationWarnings[#restorationWarnings+1]=v.nome..": "..tostring(why);warn("[Nexora] Fonte preservada, restauracao pendente: "..tostring(why)) end
  else error("Registro de catalogo invalido; leitura principal protegida.") end
 end
end
local function restorePieces(items)
 for i,it in ipairs(items) do
  if type(it)~="table" then error("Registro de peca invalido") end
  it.uid=it.uid or ("legacy_"..tostring(game.PlaceId).."_"..tostring(i))
  local ok,m=pcall(function()
   if it.t=="obj" then
    local folder=it.pista and pastaPistas() or pastaObjetos()
    if not folder:FindFirstChild(it.v) then error("Fonte ausente: "..tostring(it.v)) end
   end
   return reconstruir(it)
  end)
  if ok and m then unresolvedPieces[it.uid]=nil
  else
   for _,partial in ipairs(pecasFolder:GetChildren()) do if partial:GetAttribute("NexoraPieceId")==it.uid then partial:Destroy() end end
   unresolvedPieces[it.uid]=it;restorationWarnings[#restorationWarnings+1]="Peca "..it.uid..": "..tostring(m) end
 end
end
local function carregar()
 if not temStore then loaded=true;loadFailed=true;lastLoadError="DataStore da cena indisponivel. Publique e confira permissoes de API.";return end
 local ok,err=pcall(function()
  sceneRevision=0
  local data=readKey(sessionKey)
  if data==nil and recoveryStore then
   if Context.oldKey and #Context.oldKey()<=50 then
    local oldOk,old=pcall(function() return recoveryStore:GetAsync(Context.oldKey()) end)
    if oldOk and type(old)=="table" and type(old.current)=="table" then data=old.current end
   end
   local okBackup,backup=pcall(function()
    local opt=Instance.new("DataStoreGetOptions");opt.UseCache=false
    return recoveryStore:GetAsync(Context.key(),opt)
   end)
   if not okBackup then warn("[Nexora] Backup auxiliar nao pode ser consultado: "..tostring(backup)) end
   if okBackup and type(backup)=="table" and type(backup.current)=="table" then
    data=backup.current;warn("[Nexora] Recuperando scene da copia de seguranca; chave principal ausente.")
   end
  end
  if data==nil then
   local legacy=Context.legacyKey()
   if legacy and legacy~=sessionKey then
    data=readKey(legacy)
    if data~=nil then migrationSnapshot=data;warn("[Nexora] Importando copia da sessao antiga selecionada; origem nao sera alterada.") end
   end
  end
  if type(data)=="table" and type(data.scenes)=="table" then
   local scene=data.scenes[tostring(game.PlaceId)] or {pecas={},avatars={},revision=0}
   data.pecas=scene.pecas;data.avatars=scene.avatars;sceneRevision=tonumber(scene.revision) or 0
  end
  if data==nil and not Context.allowGlobalLegacy() then data={pecas={},modelos={},pistas={},boards={},papeis={}} end
  if data==nil then
   -- Compatibilidade: somente leitura das chaves antigas. Nunca as sobrescreve.
   local old=readKey("tabuleiro")
   data={pecas=type(old)=="table" and old.pecas or {},modelos=readKey("catalogoModelos"),pistas=readKey("catalogoPistas"),boards=readKey("boards"),papeis=readKey("papeis")}
  end
  if type(data)~="table" or type(data.pecas)~="table" then error("Snapshot invalido") end
  restoreCatalog(data.modelos,pastaObjetos(),false)
  restoreCatalog(data.pistas,pastaPistas(),true)
  boards=type(data.boards)=="table" and data.boards or {}
  papeis=type(data.papeis)=="table" and data.papeis or {}
  savedAvatars=type(data.avatars)=="table" and data.avatars or {};lastPositions=savedAvatars
  restorePieces(data.pecas)
 end)
 if ok then
  for _,p in ipairs(Players:GetPlayers()) do
   local role=papeis[chave(p)]
   if (role=="Mestre" or role=="Player") and not p:GetAttribute("NexoraPapel") then p:SetAttribute("NexoraPapel",role) end
  end
  remotes:SetAttribute("NexoraRestauracaoPendente",#restorationWarnings)
  if #restorationWarnings>0 then warn("[Nexora] Itens pendentes preservados no save; outros itens e imports continuam disponiveis.") end
 end
 loaded=true;loadFailed=not ok;lastLoadError=not ok and tostring(err) or nil;mudou=false
 if not ok then warn("[Nexora] Restauracao incompleta; dados anteriores protegidos: "..tostring(err)) end
 local function restoreAvatar(p,char)
  local v=savedAvatars[tostring(p.UserId)]
  if type(v)=="table" and #v==12 then
   task.spawn(function()
    if not char:WaitForChild("HumanoidRootPart",10) then return end
    task.wait(.2)
    if p.Character==char then char:PivotTo(CFrame.new(table.unpack(v))) end
   end)
  end
 end
 local function hook(p)
  if not avatarHooks[p] then avatarHooks[p]=p.CharacterAdded:Connect(function(c) restoreAvatar(p,c) end) end
  if p.Character then restoreAvatar(p,p.Character) end
 end
 if not playersHooked then Players.PlayerAdded:Connect(hook);playersHooked=true end
 for _,p in ipairs(Players:GetPlayers()) do hook(p) end
end

--==============================================================
-- DADOS PARA O CLIENTE
--==============================================================
-- Biblioteca pessoal do Mestre: nao depende de PrivateServerId, JobId ou ticket.
-- Sem leitura confirmada, nenhuma escrita e permitida nessa biblioteca.
ensureMasterLibrary=function(p)
 if not ehMestre(p) then return true end
 local id=chave(p)
 if libraryLoaded[id] then return true end
 if libraryRetryAt[id] and os.clock()<libraryRetryAt[id] then return false,"Biblioteca pessoal aguardando nova tentativa; scene continua disponivel." end
 if libraryBusy[id] then return false,"Biblioteca carregando; tente novamente." end
 if not libraryStore then return false,"DataStore da biblioteca indisponivel." end
 libraryBusy[id]=true
 local ok,err=pcall(function()
  local data
  local read,why
  for attempt=1,3 do
   read,why=pcall(function() local opt=Instance.new("DataStoreGetOptions");opt.UseCache=false;return libraryStore:GetAsync("u_"..id,opt) end)
   if read then data=why;break end;task.wait(attempt)
  end
  if not read then error(why) end
  if data==nil and recoveryStore then
   local recovered,backup=pcall(function()
    local opt=Instance.new("DataStoreGetOptions");opt.UseCache=false
    return recoveryStore:GetAsync("library_u_"..id,opt)
   end)
   if not recovered then warn("[Nexora] Backup pessoal indisponivel; biblioteca principal foi lida com sucesso.") end
   if recovered and type(backup)=="table" and type(backup.current)=="table" then data=backup.current end
  end
  if data~=nil and type(data)~="table" then error("Biblioteca invalida; escrita bloqueada.") end
  if data then
   -- Fontes existentes da campanha prevalecem em conflitos de nome.
   local function missing(list,folder,pista)
    local out={}
    for _,v in ipairs(list or {}) do
     if not folder:FindFirstChild(v.nome) then
      out[#out+1]=v
     elseif tonumber(folder:FindFirstChild(v.nome):GetAttribute("CatalogoDono"))~=tonumber(v.dono) then
      error("Conflito de nome na biblioteca: "..v.nome..". Renomeie a fonte da campanha antes de carregar outro dono.")
     elseif v.oculto and (tonumber(v.stamp) or 0)>=(tonumber(folder:FindFirstChild(v.nome):GetAttribute("CatalogoStamp")) or 0) then
      -- Exclusao pessoal confirmada prevalece sobre um catalogo antigo.
      folder:FindFirstChild(v.nome):SetAttribute("CatalogoOculto",true)
     end
    end
    restoreCatalog(out,folder,pista)
   end
   missing(data.modelos,pastaObjetos(),false)
   missing(data.pistas,pastaPistas(),true)
   local bd=boardDe(p)
   local combined=mergeBoard(data.board,bd)
   combined.pastas=bd.pastas;combined.cores=bd.cores;combined.mapa=bd.mapa
   if #bd.pastas==0 and data.board then combined.pastas=data.board.pastas or {};combined.cores=data.board.cores or {};combined.mapa=data.board.mapa or {} end
   boards[id]=combined
  end
  libraryLoaded[id]=true;libraryOwners[id]=true;mudou=true
 end)
 libraryBusy[id]=nil
 if ok then libraryRetryAt[id]=nil else libraryRetryAt[id]=os.clock()+15 end
 return ok,ok and nil or tostring(err)
end
saveMasterLibraries=function()
 for _,p in ipairs(Players:GetPlayers()) do
  if ehMestre(p) then local ok,why=ensureMasterLibrary(p);if not ok then return false,why end end
 end
 for id in pairs(libraryOwners) do
  if not libraryLoaded[id] or not libraryStore then return false,"Biblioteca sem leitura confirmada." end
  local ok,why=pcall(function()
   -- Pistas antigas ja vinculadas ao board do Mestre ganham dono somente
   -- quando a fonte nao possui dono; nunca toma uma fonte de outra pessoa.
   for _,v in ipairs((boards[id] or {}).pistas or {}) do
    local fonte=pastaPistas():FindFirstChild(v.modelo)
    if fonte and fonte:GetAttribute("CatalogoDono")==nil then fonte:SetAttribute("CatalogoDono",tonumber(id)) end
   end
   local function owned(folder)
    local out={}
    for _,v in ipairs(catalogSnapshot(folder)) do if tostring(v.dono)==id then out[#out+1]=v end end
    return out
   end
   local payload={v=406,board=boards[id],modelos=owned(pastaObjetos()),pistas=owned(pastaPistas())}
   local signature=HttpService:JSONEncode(payload)
   if librarySignatures[id]==signature then return end
   payload.updated=os.time()
   local encoded=HttpService:JSONEncode(payload)
   if #encoded>3800000 then error("Biblioteca excede 3,8 MB; anterior preservada.") end
   payload=HttpService:JSONDecode(encoded)
   local saved,last,confirmed
   for attempt=1,3 do
    saved,last=pcall(function() return libraryStore:UpdateAsync("u_"..id,function(previous)
     previous=type(previous)=="table" and previous or {}
     local nextData={v=406,updated=payload.updated,board=mergeBoard(previous.board,payload.board),
      modelos=mergeSources(previous.modelos,payload.modelos),pistas=mergeSources(previous.pistas,payload.pistas)}
     if #HttpService:JSONEncode(nextData)>3800000 then error("Biblioteca excede 3,8 MB; anterior preservada.") end
     return nextData
    end) end)
    if saved then confirmed=last;break end;task.wait(attempt)
   end
   if not saved then error(last) end
   if recoveryStore and type(confirmed)=="table" then
    local backupOk,backupWhy
    for attempt=1,3 do
     backupOk,backupWhy=pcall(function() recoveryStore:UpdateAsync("library_u_"..id,function(old)
      local result={current=confirmed,updated=os.time()}
      if type(old)=="table" then result.previous=old.current end
      if #HttpService:JSONEncode(result)>3800000 then result.previous=nil end
      if #HttpService:JSONEncode(result)>3800000 then error("Backup pessoal excede 3,8 MB.") end
      return result
     end) end)
     if backupOk then break end;task.wait(attempt)
    end
    if not backupOk then error("Biblioteca salva, backup pessoal pendente: "..tostring(backupWhy)) end
   end
   librarySignatures[id]=signature
  end)
  if not ok then return false,tostring(why) end
 end
 return true
end
local function confirmImport(p,flag,value)
 local ok,why=salvar(true)
 if not ok then pecaAviso:FireClient(p,{erro="Item mantido nesta sessao, mas gravacao nao confirmada: "..tostring(why)..". Nao feche; tente novamente.",savePendente=true});return false end
 local data={}; -- dados completos enviados por avisar apos o retorno
 data[flag]=value;pecaAviso:FireClient(p,data);return true
end
local function pendingCatalog()
 local out={}
 for name,list in pairs(retainedSources) do
  local folder=name=="Pistas" and pastaPistas() or pastaObjetos()
  for key,v in pairs(list) do if not v.oculto and not folder:FindFirstChild(key) then out[key]="Fonte preservada no save; restauracao pendente de asset/permissao." end end
 end
 return out
end
local function dadosDe(p)
 if ehMestre(p) and not libraryLoaded[chave(p)] then
  local ok,why=ensureMasterLibrary(p)
  if not ok then remotes:SetAttribute("NexoraBibliotecaAviso",tostring(why)) end
 end
	local b = boardDe(p)
	return {
		papel = p:GetAttribute("NexoraPapel"),
		id = p.UserId,
		imagens = {},
  tokens = b.tokens,
		extras = b.extras,
		pastas = b.pastas,
		mapa = b.mapa,
  pistas = b.pistas,
  cores = b.cores,
		objetos = listaObjetos(),
  pendencias=pendingCatalog(),restauracaoPendente=#restorationWarnings,saveEstado=remotes:GetAttribute("NexoraSaveEstado"),saveAviso=remotes:GetAttribute("NexoraSaveAviso"),
	}
end

local function avisar(p)
	if p and p.Parent then
		pcall(function() pecaAviso:FireClient(p, dadosDe(p)) end)
	end
end

-- Colisoes opt-in: somente os modelos ativados bloqueiam o arrasto.
local colisoes=pastaEm(workspace,"NexoraColisoes")
local cacheColisao={}
sincronizarColisao=function(m)
 local v=cacheColisao[m]
 if m:GetAttribute("Colisao")~=true or m:GetAttribute("Tipo")~="obj" then
  if v then v.clone:Destroy();cacheColisao[m]=nil end
  return
 end
 if not v then
  local lib=m:GetAttribute("Pista")==true and pastaPistas() or pastaObjetos()
  local source=lib:FindFirstChild(tostring(m:GetAttribute("TokenName") or ""))
  if not source then return end
  local clone=source:Clone()
  if clone:IsA("BasePart") then local wrap=Instance.new("Model");clone.Parent=wrap;wrap.PrimaryPart=clone;clone=wrap end
  for _,o in ipairs(clone:GetDescendants()) do
   if o:IsA("BasePart") then
    o.Anchored=true;o.Transparency=1;o.CanCollide=true;o.CanTouch=false;o.CanQuery=true
   elseif o:IsA("LuaSourceContainer") or o:IsA("Decal") or o:IsA("Texture") or o:IsA("LayerCollector") or o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Light") or o:IsA("Sound") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") then o:Destroy() end
  end
  local ok,cf,size=pcall(function() return clone:GetBoundingBox() end)
  if not ok or size.X<=0 then clone:Destroy();return end
  v={clone=clone,size=size,scale=clone:GetScale(),offset=cf:ToObjectSpace(clone:GetPivot()),rot=cf.Rotation}
  clone.Name="Colisao_"..m.Name;clone.Parent=colisoes;cacheColisao[m]=v
 end
 local base=m:FindFirstChild("Base");if not base then return end
 local factor=(tonumber(m:GetAttribute("W")) or v.size.X)/v.size.X
 v.clone:ScaleTo(v.scale*factor)
 local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
 local box=CFrame.new(pe+Vector3.new(0,v.size.Y*factor/2,0))*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)*v.rot
 v.clone:PivotTo(box*CFrame.new(v.offset.Position*factor)*v.offset.Rotation)
end
pecasFolder.ChildRemoved:Connect(function(m)
 local v=cacheColisao[m];if v then v.clone:Destroy();cacheColisao[m]=nil end
end)
local grid={}
function grid:params(m,ignore)
 local list={}
 for owner,v in pairs(cacheColisao) do if owner~=m and owner.Parent and not (ignore and ignore[owner]) then table.insert(list,v.clone) end end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=list;rp.RespectCanCollide=true
 local op=OverlapParams.new();op.FilterType=Enum.RaycastFilterType.Include;op.FilterDescendantsInstances=list;op.RespectCanCollide=true
 return rp,op,#list
end
function grid:volume(m,p,w,h,d)
 local obj=m:GetAttribute("Tipo")=="obj"
 local size=obj and Vector3.new(w or tonumber(m:GetAttribute("W")) or 2.6,h or tonumber(m:GetAttribute("H")) or 3.8,d or tonumber(m:GetAttribute("D")) or 2.6) or Vector3.new(.6,tonumber(m:GetAttribute("H")) or 3.8,.3)
 if not obj and m:GetAttribute("Pista")~=true and m:GetAttribute("Deitado")==true then
  size=Vector3.new(w or tonumber(m:GetAttribute("W")) or 2.6,.3,h or tonumber(m:GetAttribute("H")) or 3.8)
 end
 local center=p+Vector3.new(0,(m:GetAttribute("Invertido")==true and -1 or 1)*(size.Y/2+.035),0)
 return CFrame.new(center)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0),size
end
function grid:livre(m,p,w,h,d,ignore)
 local _,op,n=self:params(m,ignore);if n==0 then return true end
 local cf,size=self:volume(m,p,w,h,d)
 return #workspace:GetPartBoundsInBox(cf,size,op)==0
end
function grid:superficie(x,z,y,up)
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude
 local list={pecasFolder,pastaObjetos(),pastaPistas(),colisoes}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(list,p.Character) end end
 rp.FilterDescendantsInstances=list;rp.RespectCanCollide=false;rp.IgnoreWater=false
 local hit=workspace:Raycast(Vector3.new(x,y+(up and .1 or -.1),z),Vector3.new(0,up and 12000 or -12000,0),rp)
 if hit then return hit.Position end
 return nil
end
function grid:teto(x,z,y) return self:superficie(x,z,y,true) end
function grid:destino(m,p) return posicaoOk(p) end
function grid:segmento(m,a,b,ignore)
 local rp,_,n=self:params(m,ignore);if n==0 then return true end
 local delta=b-a;if delta.Magnitude<.001 then return self:livre(m,b,nil,nil,nil,ignore) end
 local walked=0
 while walked<delta.Magnitude do
  local distance=math.min(512,delta.Magnitude-walked)
  local cf,size=self:volume(m,a+delta.Unit*walked)
  local hit=workspace:Blockcast(cf,size,delta.Unit*distance,rp)
  if hit then return false end
  walked=walked+distance
 end
 return self:livre(m,b,nil,nil,nil,ignore)
end
function grid:avancar(m,a,b)
 if self:segmento(m,a,b) then return b end
 local low,high=0,1
 for i=1,12 do local mid=(low+high)/2;if self:segmento(m,a,a+(b-a)*mid) then low=mid else high=mid end end
 return a+(b-a)*math.max(0,low-.002)
end
local function cabe(m,w,h)
 local base=m:FindFirstChild("Base");if not base then return false end
 local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
 local oldW=tonumber(m:GetAttribute("W")) or 2.6
 local d=(tonumber(m:GetAttribute("D")) or oldW)*((w or oldW)/oldW)
 return grid:livre(m,pe,w,h,d)
end
local function spawnSeguro(p,tipo,valor,pos,w,h,profundidade,pista)
 local m=criarPeca(p,tipo,valor,pos,w,h,pista)
 if not m then return nil end
 if profundidade then m:SetAttribute("D",profundidade) end
 local dest=pos
 local base=m:FindFirstChild("Base")
 base.CFrame=CFrame.new(dest.X,dest.Y+BASE_ALT/2,dest.Z)*CFrame.Angles(0,0,math.pi/2)
 aplicar(m);return m
end

local function retryPendingSources()
 restorationWarnings={}
 for name,list in pairs(retainedSources) do
  local folder=name=="Pistas" and pastaPistas() or pastaObjetos()
  local missing={};for _,v in pairs(list) do if not folder:FindFirstChild(v.nome) then missing[#missing+1]=v end end
  restoreCatalog(missing,folder,name=="Pistas")
 end
 local items={};for _,it in pairs(unresolvedPieces) do items[#items+1]=it end
 restorePieces(items)
 remotes:SetAttribute("NexoraRestauracaoPendente",#restorationWarnings)
end
local function tokenAction(p,m,acao,b)
 if not m or m.Parent~=pecasFolder or m:GetAttribute("Tipo")~="img" or m:GetAttribute("Pista")==true or not podeMexer(p,m) or m:GetAttribute("SelecionadorId")~=p.UserId then return false end
 if (acao=="inverter" or acao=="deitar" or acao=="turn") and m:GetAttribute("Travado")==true then return false end
 if acao=="aparencia" then
  if b~=1 and b~=2 then return false end
  if b==2 and (not m:GetAttribute("frente2") or not m:GetAttribute("costas2")) then return false,"Token sem aparencia 2: "..tostring(m:GetAttribute("NomeToken") or m.Name) end
  m:SetAttribute("Aparencia",b)
 elseif acao=="luz" then
  local novo=not (m:GetAttribute("Luz")==true);if b~=nil then novo=b==true end
  m:SetAttribute("Luz",novo)
 elseif acao=="turn" then
  m:SetAttribute("RotacaoY",((tonumber(m:GetAttribute("RotacaoY")) or 0)+180)%360)
  aplicar(m)
 elseif acao=="deitar" then
  local previous=m:GetAttribute("Deitado")==true
  m:SetAttribute("Deitado",not previous)
  if not cabe(m) then m:SetAttribute("Deitado",previous);return false,"Sem espaco para mudar postura: "..m.Name end
  aplicar(m)
 elseif acao=="inverter" then
  local base=m:FindFirstChild("Base");if not base then return false end
  local anterior=m:GetAttribute("Invertido")==true
  local anchor=base.Position+Vector3.new(0,anterior and BASE_ALT/2 or -BASE_ALT/2,0)
  local surface
  if anterior then surface=grid:superficie(anchor.X,anchor.Z,anchor.Y,false)
  else surface=grid:teto(anchor.X,anchor.Z,anchor.Y+.1,150) end
  if not surface then return false,"Token sem apoio valido no piso/teto: "..m.Name end
  local invertido=not anterior;m:SetAttribute("Invertido",invertido)
  local dest=Vector3.new(surface.X,surface.Y+(invertido and -.03 or .03),surface.Z)
  if not grid:livre(m,dest) then m:SetAttribute("Invertido",anterior);return false,"Sem espaco no apoio: "..m.Name end
  movimentacoes[p]=nil
  base.CFrame=CFrame.new(dest.X,dest.Y+(invertido and -BASE_ALT/2 or BASE_ALT/2),dest.Z)*CFrame.Angles(0,0,math.pi/2)
  aplicar(m)
 else return false end
 mudou=true;return true
end

-- Clipboard exclusivo por jogador no servidor. Nunca aceita imagens/tamanhos enviados pelo cliente.
local tokenClipboard={};local clipboardClock={}
local COPY_ATTRS={"TokenDefId","NomeToken","frente1","costas1","frente2","costas2","ImageId","Aparencia","W","H","RotacaoY","RotacaoInicial","Invertido","Deitado","Revelado","Luz","MovimentoLivre","CenaSemColisao"}
local function clipboardAction(p,acao,source)
 if acao=="pasteToken" then
  if clipboardClock[p] and os.clock()-clipboardClock[p]<.1 then return end
  clipboardClock[p]=os.clock()
 end
 if acao=="copyToken" then
  local m=pecaDoCliente(p,source);local group=selectedGroups[p]
  if not m or m:GetAttribute("Tipo")~="img" or m:GetAttribute("Pista")==true or not podeMexer(p,m) or m:GetAttribute("SelecionadorId")~=p.UserId or not group or #group~=1 or group[1]~=m then
   pecaAviso:FireClient(p,{erro="Selecione somente um token que voce possa editar para copiar."});return
  end
  local base=m:FindFirstChild("Base");if not base then return end
  local attrs={};for _,key in ipairs(COPY_ATTRS) do attrs[key]=m:GetAttribute(key) end
  local foot=base.Position+Vector3.new(0,attrs.Invertido==true and BASE_ALT/2 or -BASE_ALT/2,0)
  tokenClipboard[p]={attrs=attrs,origin=foot,pastes=0}
  pecaAviso:FireClient(p,{clipboardStatus="Token copiado: quatro faces e tamanho preservados."});return
 end
 if acao~="pasteToken" then return end
 local clip=tokenClipboard[p]
 if not clip then pecaAviso:FireClient(p,{erro="Copie um token com Ctrl+C antes de colar."});return end
 local attrs=clip.attrs;local origin=clip.origin
 local w=tonumber(attrs.W) or PECA_W;local h=tonumber(attrs.H) or PECA_H
 local step=math.max(BASE_TAM,w,attrs.Deitado==true and h or 0)+.4
 local yaw=math.rad(tonumber(attrs.RotacaoY) or 0)
 local right=Vector3.new(math.cos(yaw),0,-math.sin(yaw))
 local forward=Vector3.new(math.sin(yaw),0,math.cos(yaw))
 local m=nil;local accepted=nil
 for attempt=1,8 do
  local side=attempt%2==1 and 1 or -1
  local ring=math.ceil(attempt/2)
  local candidate=origin+right*(side*step*(clip.pastes+ring))
  if attempt>4 then candidate=origin+forward*(side*step*(clip.pastes+ring-2)) end
  local inverted=attrs.Invertido==true
  local support=grid:superficie(candidate.X,candidate.Z,origin.Y+(inverted and -.2 or .2),inverted)
  if support and math.abs(support.Y-origin.Y)<=(tonumber(grid.altura) or 3) then
   local dest=Vector3.new(candidate.X,support.Y+(inverted and -.03 or .03),candidate.Z)
   if not m then
    m=criarPeca(p,"img",attrs.ImageId or attrs.frente1 or "",dest,w,h)
    if not m then return end
    for _,key in ipairs(COPY_ATTRS) do if attrs[key]~=nil then m:SetAttribute(key,attrs[key]) end end
    -- Ownership belongs to the player pasting; never copy locks or the unique piece ID.
    m:SetAttribute("Dono",p.UserId)
   end
   if grid:livre(m,dest) and grid:segmento(m,origin,dest) then accepted=dest;break end
  end
 end
 if not m or not accepted then
  if m then m:Destroy() end
  pecaAviso:FireClient(p,{erro="Sem apoio/espaco livre ao lado para colar o token."});return
 end
 m.Base.CFrame=CFrame.new(accepted.X,accepted.Y+(attrs.Invertido==true and -BASE_ALT/2 or BASE_ALT/2),accepted.Z)*CFrame.Angles(0,0,math.pi/2)
 aplicar(m);clip.pastes=clip.pastes+1;mudou=true
 local ok,why=salvar(true)
 if ok then pecaAviso:FireClient(p,{clipboardStatus="Token colado ao lado, com as mesmas faces e tamanho."})
 else pecaAviso:FireClient(p,{erro="Token colado, mas save pendente: "..tostring(why)}) end
end
Players.PlayerRemoving:Connect(function(p) tokenClipboard[p]=nil;clipboardClock[p]=nil end)

local groupDrag={};local groupClock={};local groupActionClock={}
local function validGroup(p)
 local group=selectedGroups[p]
 if not group or #group==0 then return nil end
 for _,m in ipairs(group) do
  if m.Parent~=pecasFolder or m:GetAttribute("SelecionadorId")~=p.UserId or not podeMexer(p,m,true) then return nil end
 end
 return group
end
pecaControl.OnServerEvent:Connect(function(p,action,value,option)
 if action~="groupBegin" and action~="groupMove" and action~="groupEnd" and action~="groupReveal" and action~="restorePending" and action~="groupAction" then return end
 if not loaded or loadFailed or remotes:GetAttribute("CenaCarregando")==true or remotes:GetAttribute("MapTeleportando")==true then return end
 if action=="restorePending" then
  if not ehMestre(p) then return end
  retryPendingSources();mudou=true;salvar(true);return
 end
 local group=validGroup(p);if not group then return end
 if action=="groupReveal" then
  if not ehMestre(p) then return end
  for _,m in ipairs(group) do m:SetAttribute("Revelado",not (m:GetAttribute("Revelado")==true)) end
  mudou=true;salvar(true);return
 end
 if action=="groupAction" then
  if value~="aparencia" and value~="inverter" and value~="luz" and value~="deitar" and value~="turn" then return end
  if groupActionClock[p] and os.clock()-groupActionClock[p]<.05 then return end
  groupActionClock[p]=os.clock();groupDrag[p]=nil
  local failures={};local changed=false
  for _,m in ipairs(group) do
   local ok,why=tokenAction(p,m,value,option)
   if ok then changed=true elseif why then failures[#failures+1]=why end
  end
  if #failures>0 then pecaAviso:FireClient(p,{erro=table.concat(failures,"; ",1,math.min(3,#failures))}) end
  if changed then mudou=true;salvar(true) end
  return
 end
 local final=action=="groupEnd"
 if final then action="groupMove" end
 if action=="groupBegin" then
  local origins={}
  for _,m in ipairs(group) do
   if m:GetAttribute("Travado")==true then return end
   local base=m:FindFirstChild("Base");if not base then return end
   origins[m]=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
  end
  groupDrag[p]={origins=origins,group=group};return
 end
 if action=="groupMove" then
  if not final and groupClock[p] and os.clock()-groupClock[p]<1/40 then return end
  groupClock[p]=os.clock()
  local state=groupDrag[p];local delta=posicaoOk(value)
  if not state or state.group~=group or not delta or delta.Magnitude>100000 then return end
  local destinations={};local ignore={};for _,m in ipairs(group) do ignore[m]=true end
  for _,m in ipairs(group) do
   if m:GetAttribute("Travado")==true or not state.origins[m] then return end
   local target=state.origins[m]+delta;local base=m:FindFirstChild("Base")
   local current=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
   if not grid:segmento(m,current,target,ignore) then if final then groupDrag[p]=nil end;return end
   destinations[m]=target
  end
  for _,m in ipairs(group) do local target=destinations[m];m.Base.CFrame=CFrame.new(target.X,target.Y+(m:GetAttribute("Invertido")==true and -BASE_ALT/2 or BASE_ALT/2),target.Z)*CFrame.Angles(0,0,math.pi/2);aplicar(m) end
  mudou=true;if final then groupDrag[p]=nil;salvar(true) end
 end
end)
Players.PlayerRemoving:Connect(function(p) groupDrag[p]=nil;groupClock[p]=nil;groupActionClock[p]=nil end)
-- Pedidos de colocacao: nunca cria a peca antes da decisao do Mestre.
local pedidos={}
local ordemPedidos=0
local function snapshotPedidos()
 local out={}
 for id,r in pairs(pedidos) do
  if os.clock()-r.instante<120 and r.p.Parent then
   table.insert(out,{id=id,usuario=r.p.Name,nome=r.nome,tipo=r.acao=="spawn" and "TOKEN" or "MODELO",ordem=r.ordem})
  else pedidos[id]=nil end
 end
 table.sort(out,function(a,b) return a.ordem<b.ordem end)
 return out
end
local function atualizarPedidos()
 local data=snapshotPedidos()
 for _,pl in ipairs(Players:GetPlayers()) do if ehMestre(pl) then pedidosEvento:FireClient(pl,data) end end
end
pedidosDados.OnServerInvoke=function(p) return ehMestre(p) and snapshotPedidos() or {} end
local function colocar(p,acao,a,b,c)
 if not p.Parent or not p:GetAttribute("NexoraPapel") then return end
 if acao=="spawn" then
  local t=encontrarToken(p,a);local pos=posicaoOk(b)
  if not t or not pos then return end
  local m=spawnSeguro(p,"img",t.frente1,pos,PECA_W,PECA_H)
  if m then
   atributosToken(m,t)
   local yaw=tonumber(c)
   if yaw and yaw==yaw and math.abs(yaw)<math.huge then m:SetAttribute("RotacaoY",yaw%360);m:SetAttribute("RotacaoInicial",yaw%360) end
   aplicar(m)
  end
  avisar(p);return
 end

	if acao == "spawnToken" then
		local nome = tostring(a or "")
		local pos = posicaoOk(b)
		local pasta = pastaObjetos()
		if not (pos and pasta) then return end
		if not pasta:FindFirstChild(nome) then pecaAviso:FireClient(p,{erro="Modelo preservado no save, mas asset ainda nao restaurado. Confira permissao; o sistema tentara novamente."});return end
  if not pasta:FindFirstChild(nome):IsA("BasePart") and not pasta:FindFirstChild(nome):FindFirstChildWhichIsA("BasePart",true) then return end
		local original=pasta:FindFirstChild(nome)
  if original:GetAttribute("CatalogoOculto")==true then return end
  local ok,cf,size=pcall(function() if original:IsA("BasePart") then return original.CFrame,original.Size end return original:GetBoundingBox() end)
  local m=spawnSeguro(p,"obj",nome,pos,ok and size.X or PECA_W,ok and size.Y or PECA_H,ok and size.Z or nil)
  if m and ok then m:SetAttribute("D",size.Z) end
		avisar(p)
		return
	end

end
local function solicitar(p,acao,a,pos,yaw)
 if posicaoOk(pos) then colocar(p,acao,a,pos,yaw) end
end
Players.PlayerRemoving:Connect(function(p)
 for id,r in pairs(pedidos) do if r.p==p then pedidos[id]=nil end end
 atualizarPedidos()
end)
local TransferContext=require(script.Parent:WaitForChild("TeleporteContexto"))
local function aplicarChegada(p)
 local role=TransferContext.arrive(p)
 if refreshPending then refreshReturn() end
 if not role then role=papeis[chave(p)];if role=="Mestre" or role=="Player" then p:SetAttribute("NexoraPapel",role) end end
 if role then papeis[chave(p)]=role;avisar(p) end
end
Players.PlayerAdded:Connect(function(p)
 p:GetAttributeChangedSignal("NexoraPapel"):Connect(atualizarPedidos)
 task.spawn(function() aplicarChegada(p) end)
end)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(function() aplicarChegada(p) end) end
--==============================================================
-- ACOES
--==============================================================
pecaControl.OnServerEvent:Connect(function(p, acao, a, b, c)
 if not loaded then
  local deadline=os.clock()+30
  repeat task.wait(.1) until loaded or os.clock()>=deadline
  if not loaded then pecaAviso:FireClient(p,{erro="Tabuleiro ainda carregando. Tente novamente."});return end
 end
 if not p.Parent or remotes:GetAttribute("CenaCarregando")==true or remotes:GetAttribute("MapTeleportando")==true then return end
	if type(acao) ~= "string" then return end

	if acao == "papel" then
  -- Revalida chegada antes de aceitar escolha, inclusive se o ticket ainda esta lendo.
  if not p:GetAttribute("NexoraPapel") then aplicarChegada(p) end
  if p:GetAttribute("NexoraPapel") then avisar(p); return end
  if a~="Player" and a~="Mestre" then return end
		local novo = (a == "Mestre") and "Mestre" or "Player"
		papeis[chave(p)] = novo
  p:SetAttribute("NexoraPapel", novo)
		mudou = true
		-- grava na hora: se o jogador sair logo, o papel nao se perde
		salvar(true)
		avisar(p)
		print("[OrdemP] papel de " .. p.Name .. ": " .. novo)
		return
	end

	if not p:GetAttribute("NexoraPapel") then return end
 if loadFailed then pecaAviso:FireClient(p,{erro="Restauracao incompleta; alteracoes bloqueadas para proteger o save."});return end
 if ehMestre(p) then local ok,why=ensureMasterLibrary(p);if not ok then remotes:SetAttribute("NexoraBibliotecaAviso",tostring(why)) end end

 if acao=="retrySave" then
  local ok,why=salvar(true)
  pecaAviso:FireClient(p,ok and {saveConfirmado=true} or {erro="Gravacao ainda pendente: "..tostring(why),savePendente=true})
  return
 end
 if acao=="addModel" then
  if type(a)~="table" or type(a.nome)~="string" then return end
  local nome=a.nome:match("^%s*(.-)%s*$")
  local num=tonumber(assetDigits(a.id))
  local function erro(txt) pecaAviso:FireClient(p,{erro=txt,modeloErro=true}) end
  if nome=="" or #nome>80 or not num then erro("Informe nome de ate 80 bytes e ID valido.");return end
  local pasta=pastaObjetos()
  if #listaObjetos()>=350 then erro("Limite de 350 modelos no catalogo.");return end
  if pasta:FindFirstChild(nome) then erro("Ja existe um modelo com esse nome.");return end
  local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
  if ok and info and info.AssetTypeId~=Enum.AssetType.Model.Value then erro("Use o ID de um modelo 3D da Creator Store.");return end
  local certo,pacote=carregarAsset(num)
  if not certo or not pacote then erro("Ative Allow Loading Third Party Assets nas configuracoes da experiencia para modelos publicos gratuitos; assets privados exigem permissao.");return end
  limparModelo(pacote)
  if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();erro("Modelo sem partes 3D.");return end
  if not p.Parent or remotes:GetAttribute("MapTeleportando")==true or not p:GetAttribute("NexoraPapel") then pacote:Destroy();erro("Importacao cancelada: teleporte ou saida em andamento.");return end
  if #listaObjetos()>=350 then pacote:Destroy();erro("Limite de 350 modelos no catalogo.");return end
  if pasta:FindFirstChild(nome) then pacote:Destroy();erro("Nome ja utilizado.");return end
  pacote.Name=nome;pacote:SetAttribute("AssetId",num);pacote:SetAttribute("CatalogoStamp",DateTime.now().UnixTimestampMillis);pacote:SetAttribute("CatalogoDono",p.UserId);pacote.Parent=pasta;mudou=true
  confirmImport(p,"modeloOk",nome);avisar(p)
  for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then avisar(pl) end end
  return
 end
 if acao=="addToken" then
  local t,erro=validarToken(a)
  if not t then pecaAviso:FireClient(p,{erro=erro,cadastroErro=true});return end
  for _,k in ipairs({"frente1","costas1","frente2","costas2"}) do if t[k] then t[k]=resolverImagem(t[k]) end end
  if not p.Parent or remotes:GetAttribute("MapTeleportando")==true then pecaAviso:FireClient(p,{erro="Cadastro cancelado: teleporte ou saida em andamento.",cadastroErro=true});return end
  local bd=boardDe(p)
  if #bd.tokens>=500 then pecaAviso:FireClient(p,{erro="Limite de 500 tokens no board.",cadastroErro=true});return end
  t.id="TOK_"..HttpService:GenerateGUID(false)
  table.insert(bd.tokens,t);mudou=true
  confirmImport(p,"cadastroOk",t.id);avisar(p);return
 end
 if acao=="deleteToken" then
  local bd=boardDe(p)
  local t=encontrarToken(p,a)
  if not t then return end
  -- Apenas o catalogo pessoal: copias colocadas no mapa ficam intactas.
  for i,v in ipairs(bd.tokens) do if v.id==t.id then table.remove(bd.tokens,i);break end end
  bd.deletedTokens=bd.deletedTokens or {};bd.deletedTokens[t.id]=true;bd.mapa[t.id]=nil;mudou=true;salvar(true);avisar(p);return
 end
 if acao=="deleteModel" then
  if type(a)~="string" then return end
  local fonte=pastaObjetos():FindFirstChild(a)
  if not fonte then return end
  local dono=tonumber(fonte:GetAttribute("CatalogoDono"))
  if (dono and dono>0 and dono~=p.UserId) or (not dono and not ehMestre(p)) then pecaAviso:FireClient(p,{erro="Somente quem importou pode apagar este modelo do catalogo."});return end
  -- Fonte permanece oculta para reconstruir copias ja colocadas no mapa.
  arquivarFonte(fonte,false)
  mudou=true;salvar(true)
  for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
  return
 end
 if acao=="spawn" or acao=="spawnToken" then solicitar(p,acao,a,b,c);return end
 if acao=="copyToken" or acao=="pasteToken" then clipboardAction(p,acao,a);return end
 if acao=="limparMapa" then
  if not ehMestre(p) or a~=true then return end
  for pl in pairs(selecionados) do liberar(pl) end
  for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") then m:Destroy() end end
  unresolvedPieces={};pedidos={};atualizarPedidos();mudou=true;salvar(true)
  for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
  return
 end
 if acao=="aparencia" or acao=="inverter" or acao=="deitar" or (acao=="turn" and typeof(a)=="Instance" and a:GetAttribute("Tipo")=="img") then
  local ok,why=tokenAction(p,pecaDoCliente(p,a),acao,b)
  if why then pecaAviso:FireClient(p,{erro=why}) end
  return
 end

 if acao=="resize" or acao=="rotate" or acao=="turn" or acao=="inverter" then
  local m=pecaDoCliente(p,a)
  if m and m:GetAttribute("Travado")==true then return end
 end
 if acao=="move" then
  local m=pecaDoCliente(p,a);local pos=posicaoOk(b)
  if not m or not pos or m:GetAttribute("Travado")==true or not podeMexer(p,m,true) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  movimentacoes[p]={m=m,alvo=pos};mudou=true;return
 end
 if acao=="travar" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="obj" or (not ehMestre(p) and not podeMexer(p,m,true)) then return end
  m:SetAttribute("Travado",not (m:GetAttribute("Travado")==true))
  -- Cancela inclusive movimento ja recebido antes do clique em Travar.
  for pl,estado in pairs(movimentacoes) do if estado.m==m then movimentacoes[pl]=nil end end
  mudou=true;return
 end
 if acao=="colisao" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="obj" or not podeMexer(p,m,true) then return end
  m:SetAttribute("Colisao",not (m:GetAttribute("Colisao")==true));aplicar(m);mudou=true;return
 end

 if acao=="rotate" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="obj" or not podeMexer(p,m) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  local old=tonumber(m:GetAttribute("RotacaoY")) or 0
  m:SetAttribute("RotacaoY",(old+90)%360)
  if not cabe(m) then
   m:SetAttribute("RotacaoY",old)
   pecaAviso:FireClient(p,{erro="Sem espaco para girar o Model."});return
  end
  mudou=true;return
 end

	if acao == "resize" then
		local m = pecaDoCliente(p, a)
		if not m then return end
		if not podeMexer(p, m) then return end
		local w = tamanhoOk(b)
		local h = tamanhoOk(c)
		if not (w and h) then return end
  if m:GetAttribute("SelecionadorId") ~= p.UserId then return end
  if m:GetAttribute("Tipo")=="obj" then h=(tonumber(m:GetAttribute("H")) or h)*(w/(tonumber(m:GetAttribute("W")) or w)) end
  if not cabe(m,w,h) then
   pecaAviso:FireClient(p,{redimRecusado=m,erro="Model sem espaco livre para este tamanho."});return
  end
		if m:GetAttribute("Tipo")=="obj" then
   local old=tonumber(m:GetAttribute("W")) or w
   m:SetAttribute("D",(tonumber(m:GetAttribute("D")) or old)*(w/old))
  end
  m:SetAttribute("BaseAlt",BASE_ALT)
 m:SetAttribute("W", w)
		m:SetAttribute("H", h)
		aplicar(m)
		mudou = true
		return
	end

 if acao=="turn" then
  local m=pecaDoCliente(p,a)
  if not m or not podeMexer(p,m) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  do
   local old=tonumber(m:GetAttribute("RotacaoY")) or 0
   m:SetAttribute("RotacaoY",(old+180)%360)
   if m:GetAttribute("Tipo")=="obj" and not cabe(m) then m:SetAttribute("RotacaoY",old);return end
   aplicar(m)
  end
  mudou=true;return
 end

	if acao == "reveal" then
		if not ehMestre(p) then return end
		local m = pecaDoCliente(p, a)
		if not m or not podeMexer(p,m) then return end
		m:SetAttribute("Revelado", b==nil and not (m:GetAttribute("Revelado")==true) or b==true)
		aplicar(m)
		mudou = true
		return
	end

 if acao=="luz" then
  local ok,why=tokenAction(p,pecaDoCliente(p,a),acao,b)
  if why then pecaAviso:FireClient(p,{erro=why}) end
  return
 end

	if acao == "remove" then
		local m = pecaDoCliente(p, a)
		if not m then return end
		if not podeMexer(p, m) then return end
  for pl,sel in pairs(selecionados) do if sel==m then liberar(pl) end end
  for pl,mov in pairs(movimentacoes) do if mov.m==m then movimentacoes[pl]=nil end end
		m:Destroy()
		mudou = true
		return
	end

	if acao == "addId" then
		if importar(p, a) then
   for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
  end
		return
	end

	-- pastas: cada jogador tem as suas
	local bd = boardDe(p)

	if acao == "newFolder" then
		local nome = tostring(a or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if nome == "" or #nome > 18 or RESERVADAS[nome] then return end
		if #bd.pastas >= 24 then return end
		for _, n in ipairs(bd.pastas) do
			if n == nome then return end
		end
		table.insert(bd.pastas, nome)
  if type(b)=="string" and CORES_PASTA[b] then bd.cores[nome]=b end
		mudou = true
		avisar(p)
		return
	end

	if acao == "renomearPasta" then
		local velho = tostring(a or "")
		local novo = tostring(b or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if novo == "" or #novo > 18 or novo == velho or RESERVADAS[novo] then return end

		local achou = false
		for _, n in ipairs(bd.pastas) do
			if n == novo then return end
			if n == velho then achou = true end
		end
		if not achou then return end

		for i, n in ipairs(bd.pastas) do
			if n == velho then bd.pastas[i] = novo end
		end
		bd.cores[novo]=bd.cores[velho];bd.cores[velho]=nil
		for id, n in pairs(bd.mapa) do
			if n == velho then bd.mapa[id] = novo end
		end
		mudou = true
		avisar(p)
		return
	end

	if acao == "delFolder" then
		local nome = tostring(a or "")
  bd.cores[nome]=nil
		for i, n in ipairs(bd.pastas) do
			if n == nome then
				table.remove(bd.pastas, i)
				break
			end
		end
		for id, n in pairs(bd.mapa) do
			if n == nome then bd.mapa[id] = nil end
		end
		mudou = true
		avisar(p)
		return
	end

  if acao == "folderColor" then
   local nome=tostring(a or "")
   local cor=tostring(b or "")
   if not CORES_PASTA[cor] then return end
   local existe=false
   for _,n in ipairs(bd.pastas) do if n==nome then existe=true end end
   if not existe then return end
   bd.cores[nome]=cor;mudou=true;avisar(p);return
  end

  if acao == "delPista" then
   if not ehMestre(p) or type(a)~="string" then return end
   local removida=nil
   for i,v in ipairs(bd.pistas) do if v.id==a then removida=v;table.remove(bd.pistas,i);break end end
   if not removida then return end
   bd.deletedPistas=bd.deletedPistas or {};bd.deletedPistas[a]=true;bd.mapa["PST:"..a]=nil
   local fonte=pastaPistas():FindFirstChild(removida.modelo)
   if fonte then arquivarFonte(fonte,true) end
   mudou=true;salvar(true)
   for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
   return
  end

  if acao == "addPista" then
   if not ehMestre(p) then pecaAviso:FireClient(p,{erro="Somente o Mestre adiciona pistas."});return end
   if type(a)~="table" then return end
   local nome=tostring(a.nome or ""):gsub("^%s+",""):gsub("%s+$","")
   local num=tonumber(assetDigits(a.id))
   local function erro(t) pecaAviso:FireClient(p,{erro=t,pistaErro=true}) end
   if nome=="" or #nome>48 then erro("Informe nome de ate 48 caracteres.");return end
   local frente=normalizar(a.frente);local tras=normalizar(a.tras)
   if not num and (not frente or not tras) then erro("Informe Frente e Tras, ou ID de modelo.");return end
   if num and (frente or tras) then erro("Escolha imagens OU modelo; nao use os dois.");return end
   if #bd.pistas>=400 then erro("Limite de 400 pistas.");return end
   for _,v in ipairs(bd.pistas) do if v.nome==nome then erro("Ja existe uma pista com esse nome.");return end end
   local pasta=pastaPistas();if not pasta then erro("Pasta Pistas indisponivel.");return end
   if pasta:FindFirstChild(nome) then erro("Ja existe um modelo com esse nome.");return end
   if not num then
    frente=resolverImagem(frente);tras=resolverImagem(tras)
    local pacote=criarPistaImagem(nome,frente,tras)
    if not pacote then erro("Instale PistaImagem em ServerScriptService.");return end
    if not ehMestre(p) or not p.Parent or remotes:GetAttribute("MapTeleportando")==true or pasta:FindFirstChild(nome) or #bd.pistas>=400 then pacote:Destroy();erro("Cadastro cancelado.");return end
    pacote:SetAttribute("CatalogoStamp",DateTime.now().UnixTimestampMillis);pacote:SetAttribute("CatalogoDono",p.UserId);pacote.Parent=pasta
    table.insert(bd.pistas,{id="PST_"..HttpService:GenerateGUID(false),nome=nome,modelo=nome,tipo="imagem",frente=frente,tras=tras})
    mudou=true;confirmImport(p,"pistaOk",nome);avisar(p);return
   end
   local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
   if ok and info and info.AssetTypeId~=Enum.AssetType.Model.Value then erro("Use o ID de um modelo 3D da Creator Store.");return end
   local certo,pacote=carregarAsset(num)
   if not certo or not pacote then erro("Ative Allow Loading Third Party Assets nas configuracoes da experiencia para modelos publicos gratuitos; assets privados exigem permissao.");return end
   limparPista(pacote)
   if not ehMestre(p) or not p.Parent or remotes:GetAttribute("MapTeleportando")==true or pasta:FindFirstChild(nome) or #bd.pistas>=400 then pacote:Destroy();erro("Importacao cancelada: papel ou catalogo alterado.");return end
   local partes=0;for _,o in ipairs(pacote:GetDescendants()) do if o:IsA("BasePart") then partes=partes+1 end end
   if partes>1500 then pacote:Destroy();erro("Pista muito complexa: limite de 1500 partes.");return end
   if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();erro("Modelo sem partes 3D.");return end
   pacote.Name=nome;pacote:SetAttribute("AssetId",num);pacote:SetAttribute("Pista",true);pacote:SetAttribute("CatalogoStamp",DateTime.now().UnixTimestampMillis);pacote:SetAttribute("CatalogoDono",p.UserId);pacote.Parent=pasta
   table.insert(bd.pistas,{id="PST_"..HttpService:GenerateGUID(false),nome=nome,modelo=nome})
   mudou=true
   confirmImport(p,"pistaOk",nome);avisar(p)
   for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then avisar(pl) end end
   return
  end

  if acao == "spawnPista" then
   if not ehMestre(p) then pecaAviso:FireClient(p,{erro="Somente o Mestre coloca pistas no mapa."});return end
   local pos=posicaoOk(b)
   local pista=nil
   for _,v in ipairs(bd.pistas) do if v.id==tostring(a or "") then pista=v end end
   if not (pista and pos) then return end
   if #pecasFolder:GetChildren()>=LIMITE_TOTAL then return end
   local pasta=pastaPistas();local original=pasta and pasta:FindFirstChild(pista.modelo)
   if not original then pecaAviso:FireClient(p,{erro="Pista preservada no save; fonte pendente de restauracao. Confira permissao do asset."});return end
   local ok,cf,size=pcall(function() if original:IsA("BasePart") then return original.CFrame,original.Size end return original:GetBoundingBox() end)
   local m=spawnSeguro(p,"obj",pista.modelo,pos,ok and size.X or PECA_W,ok and size.Y or PECA_H,ok and size.Z or nil,true)
   if not m then return end
   m:SetAttribute("Pista",true)
   m:SetAttribute("Revelado",true)
   m:SetAttribute("PistaId",pista.id)
   m:SetAttribute("NomeToken",pista.modelo)
   if ok then m:SetAttribute("D",size.Z) end
   local yaw=tonumber(c)
   if yaw and yaw==yaw and math.abs(yaw)<math.huge then m:SetAttribute("RotacaoY",yaw%360);m:SetAttribute("RotacaoInicial",yaw%360) end
   aplicar(m);avisar(p);
   print("[OrdemP] pista colocada: "..pista.nome)
   return
  end

	if acao == "assign" then
  if type(a)~="string" then return end
  local kind=c or "token"
  local id
  if kind=="token" then local t=encontrarToken(p,a);id=t and t.id
  elseif kind=="modelo" then
   local model=pastaObjetos():FindFirstChild(a)
   if model and model:GetAttribute("CatalogoOculto")~=true then id="MDL:"..a end
  elseif kind=="pista" and ehMestre(p) then
   for _,v in ipairs(bd.pistas) do if v.id==a then id="PST:"..a;break end end
  end
  if not id then return end
		if b == nil then
			bd.mapa[id] = nil
		else
			local existe = false
			for _, n in ipairs(bd.pastas) do
				if n == b then existe = true end
			end
			if not existe then return end
			bd.mapa[id] = tostring(b)
		end
		mudou = true
  local ok,why=salvar(true);if not ok then pecaAviso:FireClient(p,{erro="Organizacao pendente: "..tostring(why)}) end
		avisar(p)
		return
	end
end)

getDados.OnServerInvoke = function(p)
	return dadosDe(p)
end

RunService.Heartbeat:Connect(function(dt)
 if remotes:GetAttribute("CenaCarregando")==true or remotes:GetAttribute("MapTeleportando")==true then movimentacoes={};return end
 for p,estado in pairs(movimentacoes) do
  local m=estado.m
  if not p.Parent or not m or not m.Parent or m:GetAttribute("SelecionadorId")~=p.UserId or m:GetAttribute("Travado")==true or not podeMexer(p,m,true) then movimentacoes[p]=nil
  else
   local base=m:FindFirstChild("Base")
   if base then
    local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
    local dest=grid:avancar(m,pe,estado.alvo)
    base.CFrame=CFrame.new(dest.X,dest.Y+(m:GetAttribute("Invertido")==true and -BASE_ALT/2 or BASE_ALT/2),dest.Z)*CFrame.Angles(0,0,math.pi/2)
    aplicar(m);mudou=true
   end
   movimentacoes[p]=nil
  end
 end
end)

--==============================================================
-- JOGADORES / SALVAMENTO AUTOMATICO
--==============================================================
Players.PlayerRemoving:Connect(function(p)
 if p.Character then lastPositions[tostring(p.UserId)]={p.Character:GetPivot():GetComponents()} end
 liberar(p)
	salvar(true)
 local remaining=0;for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then remaining=remaining+1 end end
 if remaining==0 then refreshPending=true end
 if avatarHooks[p] then avatarHooks[p]:Disconnect();avatarHooks[p]=nil end
end)

--==============================================================
-- CENAS (API interna para MapServer)
--==============================================================
local ServerStorage=game:GetService("ServerStorage")
local mapasAviso=remote("MapasAviso","RemoteEvent")
local cenasApi=ServerStorage:FindFirstChild("NexoraCenas")
if not cenasApi or not cenasApi:IsA("BindableFunction") then
 if cenasApi then cenasApi:Destroy() end
 cenasApi=Instance.new("BindableFunction");cenasApi.Name="NexoraCenas";cenasApi.Parent=ServerStorage
end
local carregandoCena=false
local cenasProntas=false
local function limparPecas()
 for m,v in pairs(cacheColisao) do v.clone:Destroy();cacheColisao[m]=nil end
 for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") then m:Destroy() end end
end
local function carregarCena(itens,restaurar)
 if carregandoCena then return false,"Uma cena ja esta carregando." end
 if type(itens)~="table" then return false,"Dados da cena invalidos." end
 if #itens>LIMITE_TOTAL then return false,"A cena excede o limite de pecas." end
 local counts={token=0,modelo=0,pista=0}
 for _,it in ipairs(itens) do
  if type(it)~="table" then return false,"Peca de cena invalida." end
  local cat=categoria(it.t,it.pista);counts[cat]=counts[cat]+1
  if counts[cat]>LIMITES[cat] then return false,"A cena excede o limite de "..cat.."s por place." end
 end
 carregandoCena=true
 local total=#itens;local feitos=0;local falhas=0
 local ok,err=pcall(function()
  for p in pairs(selecionados) do liberar(p) end
  limparPecas();task.wait(.25)
  for i=1,total,6 do
   for j=i,math.min(i+5,total) do
    local m=reconstruir(itens[j],not restaurar)
    if m then if not restaurar then m:SetAttribute("Colisao",false) end;m:SetAttribute("Entrando",true);feitos=feitos+1 else falhas=falhas+1 end
   end
   mapasAviso:FireAllClients({tipo="progresso",atual=feitos,total=total})
   task.wait(.12)
  end
  for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") and not restaurar then m:SetAttribute("Colisao",false) end end
  task.delay(5,function() for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") then m:SetAttribute("Entrando",false) end end end)
 end)
 carregandoCena=false
 if falhas>0 then ok=false;err="Scene incompleta: "..falhas.." pecas nao restauradas." end
 if not ok then loadFailed=true;lastLoadError=tostring(err);cenasProntas=false else mudou=true end
 mapasAviso:FireAllClients({tipo="pronto",ok=ok,erro=err,total=total,falhas=falhas})
 return ok,err
end
cenasApi.OnInvoke=function(acao,dados)
 if acao=="snapshot" then return {ok=true,itens=serializarPecas()} end
 if acao=="carregar" then return carregarCena(dados) end
 if acao=="restaurar" then return carregarCena(dados,true) end
 if acao=="limpar" then if loadFailed then return false,"Restauracao incompleta." end;unresolvedPieces={};limparPecas();mudou=true;return salvar(true) end
 if acao=="commit" then mudou=true;return salvar(true) end
 if acao=="transferir" then transferCommitted=true;return true end
 if acao=="retomar" then transferCommitted=false;return true end
 if acao=="estado" then return {pronto=cenasProntas and not loadFailed,carregando=carregandoCena,total=#pecasFolder:GetChildren(),erro=lastLoadError,pendentes=#restorationWarnings,aviso=remotes:GetAttribute("NexoraSaveAviso")} end
 return false,"Acao interna desconhecida."
end

game:BindToClose(function()
	salvar(true)
end)

task.spawn(function()
	while true do
		task.wait(8)
		salvar(false)
	end
end)

refreshReturn=function()
 if not refreshPending then return end
 refreshPending=false;loaded=false;transferCommitted=false;sceneRevision=0;unresolvedPieces={};retainedSources={};restorationWarnings={}
 libraryLoaded={};libraryOwners={};librarySignatures={};libraryRetryAt={}
 remotes:SetAttribute("CenaCarregando",true)
 for p in pairs(selecionados) do liberar(p) end
 limparPecas()
 -- Fontes podem ter sido cadastradas/alteradas na outra place da mesma sessao.
 for _,folder in ipairs({pastaObjetos(),pastaPistas()}) do
  for _,m in ipairs(folder:GetChildren()) do if m:IsA("Model") or m:IsA("BasePart") then m:Destroy() end end
 end
 carregar()
 remotes:SetAttribute("CenaCarregando",false)
 for _,p in ipairs(Players:GetPlayers()) do avisar(p) end
end
carregar()
cenasProntas=true
task.spawn(function()
 while true do
  task.wait(45)
  if loaded and not loadFailed and not transferCommitted and not carregandoCena and remotes:GetAttribute("MapTeleportando")~=true and #restorationWarnings>0 then retryPendingSources();mudou=true;salvar(true) end
  if loadFailed and not carregandoCena and not transferCommitted then
   -- No modifications permitted in read-failure state, safe to reload authoritative snapshot.
   limparPecas();unresolvedPieces={};retainedSources={};restorationWarnings={}
   carregar();cenasProntas=not loadFailed
   for _,p in ipairs(Players:GetPlayers()) do avisar(p) end
  end
 end
end)
for _,p in ipairs(Players:GetPlayers()) do avisar(p) end
pcall(Context.register)

remotes:SetAttribute("NexoraTokenVersao","4.2.0")
print("[OrdemP] TokenServer pronto (" .. #pecasFolder:GetChildren() .. " pecas no mapa)")
if not temStore then
	print("[OrdemP] TokenServer: ligue Enable Studio Access to API Services pra salvar")
end

local modelos=pastaObjetos()
local agendado=false
local function atualizarCatalogo()
 mudou=true
 if agendado then return end
 agendado=true
 task.delay(0.4,function() agendado=false; for _,p in ipairs(Players:GetPlayers()) do avisar(p) end end)
end
modelos.ChildAdded:Connect(atualizarCatalogo)
modelos.ChildRemoved:Connect(atualizarCatalogo)

pastaPistas().ChildAdded:Connect(atualizarCatalogo)
pastaPistas().ChildRemoved:Connect(atualizarCatalogo)

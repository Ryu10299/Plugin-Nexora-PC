local function sha256(text)
 local b=bit32
 local K={0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2}
 local H={0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19}
 local function word(n) return string.char(b.band(b.rshift(n,24),255),b.band(b.rshift(n,16),255),b.band(b.rshift(n,8),255),b.band(n,255)) end
 local bits=#text*8
 local msg=text..string.char(128)..string.rep(string.char(0),(55-#text)%64)..word(math.floor(bits/4294967296))..word(bits%4294967296)
 for start=1,#msg,64 do
  local W={}
  for j=0,15 do local x,y,z,t=string.byte(msg,start+j*4,start+j*4+3);W[j]=x*16777216+y*65536+z*256+t end
  for j=16,63 do
   local x,y=W[j-15],W[j-2]
   local s0=b.bxor(b.rrotate(x,7),b.rrotate(x,18),b.rshift(x,3))
   local s1=b.bxor(b.rrotate(y,17),b.rrotate(y,19),b.rshift(y,10))
   W[j]=(W[j-16]+s0+W[j-7]+s1)%4294967296
  end
  local a,c,d,e,f,g,h,i=H[1],H[2],H[3],H[4],H[5],H[6],H[7],H[8]
  for j=0,63 do
   local s1=b.bxor(b.rrotate(f,6),b.rrotate(f,11),b.rrotate(f,25))
   local ch=b.bxor(b.band(f,g),b.band(b.bnot(f),h))
   local t1=(i+s1+ch+K[j+1]+W[j])%4294967296
   local s0=b.bxor(b.rrotate(a,2),b.rrotate(a,13),b.rrotate(a,22))
   local maj=b.bxor(b.band(a,c),b.band(a,d),b.band(c,d))
   local t2=(s0+maj)%4294967296
   i=h;h=g;g=f;f=(e+t1)%4294967296;e=d;d=c;c=a;a=(t1+t2)%4294967296
  end
  local v={a,c,d,e,f,g,h,i}
  for j=1,8 do H[j]=(H[j]+v[j])%4294967296 end
 end
 local result={};for j=1,8 do result[j]=string.format("%08x",H[j]) end
 return table.concat(result)
end

-- NEXORA — PLUGIN ATUALIZADOR DO GITHUB
-- Salve como plugin local no Studio. Remova o Script original da place.
-- Baixa somente ao clicar; nao usa loadstring e nao executa codigo remoto no plugin.
if not plugin then warn("[Nexora] Salve este Script como plugin local, nao como script do jogo.");return end
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local SS=game:GetService("ServerStorage")
local SP=game:GetService("StarterPlayer")
local History=game:GetService("ChangeHistoryService")
local REPO="Ryu10299/Plugin-Nexora-PC"
local BRANCH="main"
local esperados={
 {"FichaRegras","ModuleScript","ReplicatedStorage"},
 {"TurnoRegras","ModuleScript","ReplicatedStorage"},
 {"Ui_Kit","ModuleScript","ReplicatedStorage"},
 {"UiKit","ModuleScript","ReplicatedStorage"},
 {"TeleportConfig","ModuleScript","ReplicatedStorage"},
 {"CamServer","Script","ServerScriptService"},
 {"ClimaServer","Script","ServerScriptService"},
 {"FichaServer","Script","ServerScriptService"},
 {"TokenServer","Script","ServerScriptService"},
 {"TeleportServer","Script","ServerScriptService"},
 {"CamGui","LocalScript","StarterPlayer/StarterPlayerScripts"},
 {"ClimaGui","LocalScript","StarterPlayer/StarterPlayerScripts"},
 {"FichaGui","LocalScript","StarterPlayer/StarterPlayerScripts"},
 {"InimigoGui","LocalScript","StarterPlayer/StarterPlayerScripts"},
 {"PistasGui","LocalScript","StarterPlayer/StarterPlayerScripts"},
 {"TokenGui","LocalScript","StarterPlayer/StarterPlayerScripts"},
 {"TeleportGui","LocalScript","StarterPlayer/StarterPlayerScripts"},
}
local function get(url,maximo)
 local ultimo
 for tentativa=1,3 do
  local ok,texto=pcall(function() return Http:GetAsync(url,true) end)
  if ok then
   assert(type(texto)=="string" and #texto<=maximo,"Resposta vazia/grande demais do GitHub.")
   return texto
  end
  ultimo=texto
  if tentativa<3 then task.wait(tentativa) end
 end
 error("Falha ao baixar do GitHub: "..tostring(ultimo)..". Confira internet, permissoes HTTP do plugin e limite da API.")
end
local function snapshot()
 -- Fixa um unico commit para nao misturar arquivos durante um upload.
 local info=Http:JSONDecode(get("https://api.github.com/repos/"..REPO.."/git/ref/heads/"..BRANCH,32768))
 local sha=info.object and info.object.sha
 assert(type(sha)=="string" and #sha==40 and sha:match("^[%da-f]+$"),"Commit invalido retornado pelo GitHub.")
 local base="https://raw.githubusercontent.com/"..REPO.."/"..sha.."/"
 local ok,raw=pcall(function() return get(base.."version.json",131072) end)
 assert(ok,"version.json nao esta acessivel na raiz de main. Suba o manifesto e os scripts do mesmo pacote juntos. Detalhe: "..tostring(raw))
 local manifest=Http:JSONDecode(raw)
 assert(manifest.schema_version==1 and type(manifest.version)=="string" and #manifest.version<=40,"version.json invalido/incompativel.")
 assert(type(manifest.files)=="table" and #manifest.files==#esperados,"O manifesto precisa listar os 17 componentes Nexora.")
 local encontrados={}
 for _,f in ipairs(manifest.files) do
  assert(type(f)=="table" and type(f.name)=="string" and not encontrados[f.name],"Componente invalido/duplicado no manifesto.")
  encontrados[f.name]=f
 end
 for _,e in ipairs(esperados) do
  local f=encontrados[e[1]]
  assert(f and f.path==e[1]..".lua" and f.type==e[2] and f.target==e[3],"Caminho/classe/destino incorreto: "..e[1])
  assert(type(f.sha256)=="string" and #f.sha256==64 and f.sha256:match("^[%da-fA-F]+$"),"Hash SHA-256 ausente/invalido: "..e[1])
 end
 return manifest,sha,base,encontrados
end
local function reportar(manifest,commit)
 local localv=SSS:GetAttribute("NexoraVersaoInstalada") or "sem registro"
 print("[Nexora] GitHub: "..manifest.version.." | instalada: "..tostring(localv).." | commit: "..commit:sub(1,12))
 print("[Nexora] Clique Instalar/Atualizar para aplicar os arquivos do GitHub na place aberta.")
end
local function instalar()
 local manifest,commit,base,index=snapshot()
 reportar(manifest,commit)
 local SPS=SP:FindFirstChildOfClass("StarterPlayerScripts")
 assert(SPS,"StarterPlayerScripts nao encontrado.")
 local destinos={ReplicatedStorage=RS,ServerScriptService=SSS,["StarterPlayer/StarterPlayerScripts"]=SPS}
 local preparados={}
 local preservados=0
 -- Baixa e confere TODOS os arquivos antes de tocar nos scripts da place.
 local ok,erro=pcall(function()
  for n,e in ipairs(esperados) do
   local f=index[e[1]]
   print("[Nexora] Baixando "..n.."/"..#esperados..": "..f.path)
   local fonte=get(base..f.path,1048576)
   assert(#fonte>0 and sha256(fonte)==string.lower(f.sha256),"Hash diferente em "..f.path..". Atualize os hashes em version.json junto com os arquivos; nada foi instalado.")
   local destino=destinos[e[3]]
   local antigos={}
   for _,obj in ipairs(destino:GetChildren()) do if obj.Name==e[1] then table.insert(antigos,obj) end end
   if e[1]=="TeleportConfig" and #antigos>0 then
    assert(#antigos==1 and antigos[1]:IsA("ModuleScript"),"TeleportConfig duplicado ou com classe errada.")
    preservados=preservados+1
   else
    for _,obj in ipairs(antigos) do assert(obj:IsA("LuaSourceContainer"),"Objeto nao-script com nome "..e[1]) end
    local novo=Instance.new(e[2]);novo.Name=e[1]
    if novo:IsA("BaseScript") then novo.Disabled=true end
    table.insert(preparados,{novo=novo,destino=destino,antigos=antigos})
    novo.Source=fonte -- Requer autorizacao para editar scripts no Studio.
   end
  end
 end)
 if not ok then
  for _,t in ipairs(preparados) do t.novo:Destroy() end
  error("Preparacao cancelada; scripts existentes intactos: "..tostring(erro))
 end
 if Run:IsRunning() then
  for _,t in ipairs(preparados) do t.novo:Destroy() end
  error("Pare o Play/Run. A instalacao nao foi aplicada.")
 end
 local backup=Instance.new("Folder")
 backup.Name="NexoraBackup_"..os.date("%Y%m%d_%H%M%S").."_"..Http:GenerateGUID(false):sub(1,8)
 local oldVersion=SSS:GetAttribute("NexoraVersaoInstalada")
 local oldCommit=SSS:GetAttribute("NexoraCommitInstalado")
 local restaurar={}
 local aplicado,falha=pcall(function()
  History:SetWaypoint("Antes de atualizar Nexora pelo GitHub")
  backup.Parent=SS
  for _,t in ipairs(preparados) do
   for _,antigo in ipairs(t.antigos) do
    table.insert(restaurar,{obj=antigo,parent=antigo.Parent,disabled=antigo:IsA("BaseScript") and antigo.Disabled or false})
    if antigo:IsA("BaseScript") then antigo.Disabled=true end
    local pasta=backup:FindFirstChild(t.destino.Name)
    if not pasta then pasta=Instance.new("Folder");pasta.Name=t.destino.Name;pasta.Parent=backup end
    antigo.Parent=pasta
   end
   t.novo.Parent=t.destino
  end
  for _,t in ipairs(preparados) do if t.novo:IsA("BaseScript") then t.novo.Disabled=false end end
  SSS:SetAttribute("NexoraVersaoInstalada",manifest.version)
  SSS:SetAttribute("NexoraCommitInstalado",commit)
 end)
 if not aplicado then
  for _,t in ipairs(preparados) do t.novo:Destroy() end
  for _,r in ipairs(restaurar) do
   r.obj.Parent=r.parent
   if r.obj:IsA("BaseScript") then r.obj.Disabled=r.disabled end
  end
  SSS:SetAttribute("NexoraVersaoInstalada",oldVersion)
  SSS:SetAttribute("NexoraCommitInstalado",oldCommit)
  backup:Destroy();error("Instalacao revertida: "..tostring(falha))
 end
 pcall(function() History:SetWaypoint("Nexora atualizado: "..manifest.version) end)
 print("[Nexora] Versao "..manifest.version.." instalada do GitHub. Backup em ServerStorage > "..backup.Name)
 print("[Nexora] TeleportConfig preservado: "..preservados..". Confira IDs 3 a 7 e permissoes.")
 print("[Nexora] PUBLIQUE esta place. Repita o botao nas outras places da mesma experiencia.")
end
local toolbar=plugin:CreateToolbar("Nexora GitHub")
local atualizar=toolbar:CreateButton("NexoraGitHubAtualizar","Baixar e instalar os scripts do repositorio na place aberta","","Instalar/Atualizar")
local verificar=toolbar:CreateButton("NexoraGitHubVerificar","Consultar versao disponivel no GitHub sem instalar","","Verificar GitHub")
atualizar.ClickableWhenViewportHidden=true;verificar.ClickableWhenViewportHidden=true
local ocupado=false
local function executar(botao,acao)
 if ocupado then warn("[Nexora] Aguarde a operacao atual.");return end
 if not Run:IsStudio() or Run:IsRunning() then warn("[Nexora] Use o Studio em modo de edicao, fora do Play/Run.");return end
 ocupado=true;botao:SetActive(true)
 task.spawn(function()
  local ok,err=pcall(acao)
  ocupado=false;botao:SetActive(false)
  if not ok then warn("[Nexora] "..tostring(err)) end
 end)
end
atualizar.Click:Connect(function() executar(atualizar,instalar) end)
verificar.Click:Connect(function() executar(verificar,function() local m,c=snapshot();reportar(m,c) end) end)
print("[Nexora] Plugin GitHub pronto. Use Verificar GitHub ou Instalar/Atualizar; acompanhe em Output.")

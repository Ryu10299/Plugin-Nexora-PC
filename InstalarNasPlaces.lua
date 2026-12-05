-- NEXORA PC 3.3.0 — INSTALADOR OFFLINE PARA A PLACE ABERTA
-- Execute TODO este arquivo na Command Bar do Roblox Studio, em modo de edicao.
-- Repita nas sete places e publique cada uma. Nao coloque isto em um Script do jogo.
-- O instalador nao publica places nem modifica DataStores.
local RunService=game:GetService("RunService")
assert(RunService:IsStudio() and not RunService:IsRunning(),"Pare o Play/Run antes de instalar.")
local pacote={}
table.insert(pacote,{nome="FichaRegras",classe="ModuleScript",destino="ReplicatedStorage",preservar=false,fonte=[=[
-- Nexora V3.1
-- TIPO: ModuleScript | ONDE: ReplicatedStorage | NOME: FichaRegras
-- Regras compartilhadas: atributos, pericias, fotos, combate e historico.
local R={}
R.atributos={"Agilidade","Força","Vigor","Intelecto","Presença"}
R.siglas={Agilidade="AGI",["Força"]="FOR",Vigor="VIG",Intelecto="INT",["Presença"]="PRE"}
R.grupos={
 {atributo="Agilidade",pericias={
  {"Acrobacia"},{"Crime",true},{"Furtividade"},{"Iniciativa"},{"Pilotagem",true},{"Pontaria"},{"Reflexos"}}},
 {atributo="Intelecto",pericias={
  {"Atualidades"},{"Ciências",true},{"Investigação"},{"Medicina"},{"Ocultismo",true},{"Profissão",true},{"Sobrevivência"},{"Tática",true},{"Tecnologia",true}}},
 {atributo="Presença",pericias={
  {"Adestramento",true},{"Artes",true},{"Diplomacia"},{"Enganação"},{"Intimidação"},{"Intuição"},{"Percepção"},{"Religião",true},{"Vontade"}}},
 {atributo="Força",pericias={{"Atletismo"},{"Luta"}}},
 {atributo="Vigor",pericias={{"Fortitude"}}},
}
R.pericias={}
for _,g in ipairs(R.grupos) do for _,p in ipairs(g.pericias) do R.pericias[p[1]]={atributo=g.atributo,somenteTreinada=p[2]==true} end end
R.alias={Ciencias="Ciências",Investigacao="Investigação",Profissao="Profissão",Tatica="Tática",Enganacao="Enganação",Intimidacao="Intimidação",Intuicao="Intuição",Percepcao="Percepção",Religiao="Religião"}
function R.inteiro(v,lo,hi,default)
 v=tonumber(v)
 if not v or v~=v or math.abs(v)==math.huge then return default end
 return math.clamp(math.floor(v),lo,hi)
end
R.coresInimigo={
 {nome="Vermelho",cor={220,45,65}},{nome="Roxo",cor={148,92,255}},
 {nome="Amarelo Dourado",cor={224,178,42}},{nome="Cinza",cor={140,150,165}},
 {nome="Branca",cor={238,244,255}},{nome="Laranja",cor={240,130,45}},
 {nome="Verde",cor={52,196,120}},{nome="Azul",cor={45,140,240}},
 {nome="Rosa",cor={236,110,170}},{nome="Marrom",cor={150,96,62}},
 {nome="Turquesa",cor={40,200,200}},{nome="Preta",cor={26,30,42}},
}
function R.corInimigo(nome)
 for _,c in ipairs(R.coresInimigo) do if c.nome==nome then return Color3.fromRGB(c.cor[1],c.cor[2],c.cor[3]) end end
 return Color3.fromRGB(140,150,165)
end
function R.nomeCorValido(nome)
 for _,c in ipairs(R.coresInimigo) do if c.nome==nome then return true end end
 return false
end
function R.novosAtributos()
 local t={};for _,n in ipairs(R.atributos) do t[n]=1 end;return t
end
function R.sanearAtributos(t)
 local out=R.novosAtributos()
 if type(t)=="table" then for _,n in ipairs(R.atributos) do out[n]=R.inteiro(t[n],1,100,1) end end
 return out
end
function R.sanearPericias(t)
 local out={}
 if type(t)=="table" then for k,v in pairs(t) do local n=R.alias[k] or k;if R.pericias[n] then out[n]=R.inteiro(v,0,99,0) end end end
 return out
end
function R.sanearTreinamento(t,bonus)
 local out={}
 for nome in pairs(R.pericias) do
  local v=type(t)=="table" and t[nome] or nil
  if v==nil and type(t)=="table" then for old,new in pairs(R.alias) do if new==nome then v=t[old] end end end
  if type(v)=="boolean" then out[nome]=v else out[nome]=(tonumber((bonus or {})[nome]) or 0)>0 end
 end
 return out
end
function R.sanearTripla(t)
 local out={0,0,0}
 if type(t)=="table" then for i=1,3 do out[i]=R.inteiro(t[i],-9999,9999,0) end end
 return out
end

-- Texto curto: sem caracteres de controle, sem espacos nas pontas.
function R.limpo(v,max)
 if type(v)~="string" then return nil end
 v=v:gsub("[%z\1-\31]",""):gsub("^%s*(.-)%s*$","%1")
 if v=="" then return nil end
 return v:sub(1,max or 40)
end

-- Foto: aceita "1234567" ou "rbxassetid://1234567".
function R.foto(v)
 if type(v)~="string" then return "" end
 v=v:gsub("%s","")
 local n=v:match("^rbxassetid://(%d+)$") or v:match("^(%d+)$")
 if n and #n<=20 then return "rbxassetid://"..n end
 return ""
end

-- Circulos de ritual: 1 a 4 (o quinto nao existe nesta mesa).
function R.circuloRitual(v)
 return R.inteiro(v,1,4,1)
end

-- Rolagem de formula de dano: "2d6+3", "1d8-1", "3d6".
function R.formula(txt,rng)
 if type(txt)~="string" then return nil end
 txt=txt:lower():gsub("%s","")
 if txt=="" or #txt>60 then return nil end
 rng=rng or math.random
 local total,dados,count=0,{},0
 local pos,first=1,true
 while pos<=#txt do
  count=count+1;if count>20 then return nil end
  local sign=1
  local ch=txt:sub(pos,pos)
  if ch=="+" or ch=="-" then
   if first then return nil end
   if ch=="-" then sign=-1 end
   pos=pos+1
  elseif not first then return nil end
  first=false
  local rest=txt:sub(pos)
  local q,l,term=rest:match("^(%d*)d(%d+)()")
  if l then
   q=(q=="" and 1 or tonumber(q));l=tonumber(l)
   if not q or q<1 or q>100 or l<1 or l>1000000 or #dados+q>100 then return nil end
   for _=1,q do local d=rng(1,l);total=total+sign*d;table.insert(dados,{d=d,l=l}) end
   pos=pos+term-1
  else
   local n,fin=rest:match("^(%d+)()")
   n=tonumber(n)
   if not n or n>1000000 then return nil end
   total=total+sign*n;pos=pos+fin-1
  end
 end
 return total,dados
end

-- Item de combate: nada e obrigatorio.
function R.combateItem(t)
 if type(t)~="table" then return nil end
 local o={}
 o.nome=R.limpo(t.nome,40) or "Item"
 o.dano=R.limpo(t.dano,30) or ""
 o.critico=R.inteiro(t.critico,0,100,0)
 o.tipo=R.limpo(t.tipo,30) or ""
 o.valorCrit=R.inteiro(t.valorCrit,0,999,0)
 o.alcance=R.limpo(t.alcance,30) or ""
 local p=R.limpo(t.pericia,20) or ""
 if p~="Pontaria" and p~="Luta" then p="" end
 o.pericia=p
 o.bio=type(t.bio)=="string" and t.bio:gsub("[%z\1-\8\11\12\14-\31]",""):sub(1,3000) or ""
 if type(t.id)=="string" and #t.id<=60 and t.id:match("^[%w_%-]+$") then o.id=t.id end
 return o
end
function R.sanearCombate(t)
 local out={}
 if type(t)~="table" then return out end
 for _,it in ipairs(t) do
  if #out>=40 then break end
  local o=R.combateItem(it)
  if o and o.id then table.insert(out,o) end
 end
 return out
end

--==============================================================
-- RITUAIS: ficha propria, somente dano (nao rola ataque)
--==============================================================
R.ritualElementos={"Sangue","Conhecimento","Energia","Morte","Medo"}
R.ritualExecucoes={"Padrão","Movimento","Completa"}
R.ritualAlcances={"Pessoal","Toque","Curto","Médio","Longo","Extremo","Ilimitado"}

local function naLista(lista,valor)
 if type(valor)~="string" then return nil end
 for _,v in ipairs(lista) do if v==valor then return v end end
 return nil
end

function R.ritualItem(t)
 if type(t)~="table" then return nil end
 local o={}
 o.nome=R.limpo(t.nome or t.n,40) or "Ritual"
 o.dano=R.limpo(t.dano,30) or ""
 o.elemento=naLista(R.ritualElementos,t.elemento) or ""
 o.circulo=R.circuloRitual(t.circulo or t.c)
 o.execucao=naLista(R.ritualExecucoes,t.execucao) or "Padrão"
 o.alcance=naLista(R.ritualAlcances,t.alcance) or ""
 o.area=R.limpo(t.area,60) or ""
 o.alvo=R.limpo(t.alvo,60) or ""
 o.duracao=R.limpo(t.duracao,60) or ""
 o.efeito=R.limpo(t.efeito,600) or ""
 o.resistencia=R.limpo(t.resistencia,80) or ""
 o.pericia="Ocultismo" -- obrigatoria
 o.danoDiscente=R.limpo(t.danoDiscente,30) or ""
 o.danoVerdadeiro=R.limpo(t.danoVerdadeiro,30) or ""
 o.bio=type(t.bio)=="string" and t.bio:gsub("[%z\1-\8\11\12\14-\31]",""):sub(1,3000) or ""
 if type(t.id)=="string" and #t.id<=60 and t.id:match("^[%w_%-]+$") then o.id=t.id end
 return o
end
function R.sanearRituais(t)
 local out={}
 if type(t)~="table" then return out end
 for i,it in ipairs(t) do
  if #out>=40 then break end
  local o=R.ritualItem(it)
  if o and not o.id and type(it.n)=="string" then o.id="LEG_RIT_"..i end
  if o and o.id then table.insert(out,o) end
 end
 return out
end

-- Ataque (pericia + atributo) e dano (formula x multiplicador de critico).
function R.rolarAtaque(f,item,rng)
 if type(item)~="table" then return nil end
 rng=rng or math.random
 local res={}
 local regra=item.pericia~="" and R.pericias[item.pericia] or nil
 if regra then
  local qtd=R.inteiro((f.atributos or {})[regra.atributo],1,100,1)
  local bonus=R.inteiro((f.pericias or {})[item.pericia],0,99,0)
  local dados,maior={},0
  for i=1,qtd do local d=R.inteiro(rng(1,20),1,20,1);dados[i]=d;if d>maior then maior=d end end
  res.pericia=item.pericia;res.atributo=regra.atributo;res.dados=dados;res.maior=maior;res.bonus=bonus
  res.ataque=maior+bonus
  if (item.valorCrit or 0)>0 then res.critico=res.ataque>=item.valorCrit else res.critico=maior==20 end
 end
 if item.dano~="" then
  local total,dados=R.formula(item.dano,rng)
  if total then
   local mult=(item.critico or 0)>0 and item.critico or 2
   res.danoBase=total;res.danoDados=dados;res.mult=res.critico and mult or 1
   res.dano=total*res.mult
  end
 end
 if res.ataque==nil and res.dano==nil then return nil end
 res.nome=item.nome
 return res
end

function R.teste(f,nome,rng)
 local regra=R.pericias[nome]
 if not regra then return nil,"Perícia inválida." end
 if regra.somenteTreinada and not (f.treinamento and f.treinamento[nome]==true) then return nil,""..nome..": somente treinada. Marque Treinada antes do teste." end
 local qtd=R.inteiro((f.atributos or {})[regra.atributo],1,100,1)
 local bonus=R.inteiro((f.pericias or {})[nome],0,99,0)
 local dados={};local maior=0
 for i=1,qtd do local d=R.inteiro(rng(1,20),1,20,1);dados[i]=d;maior=math.max(maior,d) end
 return {pericia=nome,atributo=regra.atributo,dados=dados,maior=maior,bonus=bonus,total=maior+bonus,lados=20,critico=maior==20,instante=os.time()}
end

function R.sanearDados(t)
 local out={}
 for _,v in ipairs(type(t)=="table" and t or {}) do
  if #out>=100 then break end
  if type(v)=="table" then local l=R.inteiro(v.l,1,1000000,6);table.insert(out,{l=l,d=R.inteiro(v.d,1,l,1)}) end
 end
 return out
end
-- Historico: testes de pericia, rolagens de item (arma) e dados livres.
function R.sanearHistorico(t)
 local out={}
 if type(t)~="table" then return out end
 for _,it in ipairs(t) do
  if #out>=10 then break end
  if type(it)=="table" then
   local inst=R.inteiro(it.instante,0,2147483647,0)
   if it.tipo=="arma" then
    local o={tipo="arma",nome=R.limpo(it.nome,40) or "Item",instante=inst,critico=it.critico==true}
    if tonumber(it.ataque) then
     o.ataque=R.inteiro(it.ataque,-9999,9999,0)
     o.dados={}
     for _,d in ipairs(type(it.dados)=="table" and it.dados or {}) do if #o.dados>=100 then break end;table.insert(o.dados,R.inteiro(d,1,20,1)) end
     o.maior=R.inteiro(it.maior,1,20,1);o.bonus=R.inteiro(it.bonus,0,99,0)
     o.pericia=R.pericias[it.pericia] and it.pericia or ""
    end
    if tonumber(it.dano) then
     o.dano=R.inteiro(it.dano,-99999999999,99999999999,0)
     o.danoBase=R.inteiro(it.danoBase,-99999999999,99999999999,o.dano)
     o.mult=R.inteiro(it.mult,1,100,1);o.danoDados=R.sanearDados(it.danoDados)
    end
    table.insert(out,o)
   elseif it.tipo=="ritual" then
    table.insert(out,{tipo="ritual",nome=R.limpo(it.nome,60) or "Ritual",formula=R.limpo(it.formula,30) or "",danoDados=R.sanearDados(it.danoDados),total=R.inteiro(it.total,-999999999,999999999,0),instante=inst,critico=false})
   elseif it.tipo=="dado" then
    table.insert(out,{tipo="dado",nome=R.limpo(it.nome,30) or "Dados",formula=R.limpo(it.formula,60) or "",dadoDados=R.sanearDados(it.dadoDados),total=R.inteiro(it.total,-999999999,999999999,0),instante=inst})
   elseif R.pericias[it.pericia] and type(it.dados)=="table" then
    local dados={};local maior=0
    for _,d in ipairs(it.dados) do if #dados>=100 then break end;d=R.inteiro(d,1,20,1);table.insert(dados,d);maior=math.max(maior,d) end
    if #dados>0 then local bonus=R.inteiro(it.bonus,0,99,0);table.insert(out,{pericia=it.pericia,atributo=R.pericias[it.pericia].atributo,dados=dados,maior=maior,bonus=bonus,total=maior+bonus,lados=20,critico=maior==20,instante=inst}) end
   end
  end
 end
 return out
end
--==============================================================
-- TURNOS DE COMBATE (compartilhados)
--==============================================================
local function turnoOrdenar(c)
 table.sort(c.membros,function(a,b)
  if a.inic~=b.inic then return a.inic>b.inic end
  if a.nome~=b.nome then return a.nome<b.nome end
  return tostring(a.ref)<tostring(b.ref)
 end)
end
function R.turnoNovo(nome,id)
 return {id=id,nome=nome or "Combate",membros={},atual=1}
end
function R.turnoAchar(lista,id)
 if type(lista)~="table" then return nil end
 for _,c in ipairs(lista) do if c.id==id then return c end end
 return nil
end
function R.turnoEntrar(c,m)
 if type(c)~="table" or type(m)~="table" then return end
 local atualRef=c.iniciado and c.membros[c.atual] and c.membros[c.atual].ref or nil
 local achou=nil
 for _,v in ipairs(c.membros) do if v.ref==m.ref then achou=v end end
 if achou then achou.nome=m.nome;achou.inic=m.inic;achou.tipo=m.tipo
 else table.insert(c.membros,{ref=m.ref,nome=m.nome,inic=m.inic,tipo=m.tipo}) end
 turnoOrdenar(c)
 if not c.iniciado then c.atual=1 end
 if atualRef then for i,v in ipairs(c.membros) do if v.ref==atualRef then c.atual=i end end end
 if c.atual<1 then c.atual=1 end
 if c.atual>#c.membros then c.atual=math.max(1,#c.membros) end
end
function R.turnoAvancar(c)
 if type(c)~="table" then return end
 if #c.membros==0 then c.atual=1;return end
 c.iniciado=true;c.atual=c.atual%#c.membros+1
end
function R.turnoVoltar(c)
 if type(c)~="table" then return end
 if #c.membros==0 then c.atual=1;return end
 c.iniciado=true;c.atual=c.atual-1
 if c.atual<1 then c.atual=#c.membros end
end
function R.turnoRetirar(c,ref)
 if type(c)~="table" or ref==nil then return false end
 for i,v in ipairs(c.membros) do
  if tostring(v.ref)==tostring(ref) then
   local eraAtual=(i==c.atual)
   table.remove(c.membros,i)
   if eraAtual then
    if c.atual>#c.membros then c.atual=1 end
   elseif i<c.atual then c.atual=c.atual-1 end
   if c.atual<1 then c.atual=1 end
   return true
  end
 end
 return false
end
function R.turnoSair(lista,ref)
 for _,c in ipairs(lista or {}) do R.turnoRetirar(c,ref) end
end
function R.turnoSnapshot(estado)
 local out={combates={},ativo=estado and estado.ativo or nil}
 for _,c in ipairs((estado and estado.combates) or {}) do
  local m={}
  for _,v in ipairs(c.membros) do table.insert(m,{ref=v.ref,nome=v.nome,inic=v.inic,tipo=v.tipo}) end
  table.insert(out.combates,{id=c.id,nome=c.nome,atual=c.atual,membros=m})
 end
 return out
end
-- V3.1: recursos independentes e perfis sem referencias compartilhadas.
function R.copiar(v)
 if type(v)~="table" then return v end
 local r={};for k,x in pairs(v) do r[k]=R.copiar(x) end;return r
end
function R.sanearBarras(t)
 local out={};local ids={}
 if type(t)~="table" or #t==0 then t={{id="vida",nome="Vida",atual=20,maximo=20},{id="determinacao",nome="Pontos de Determinação",atual=10,maximo=10}} end
 for i,b in ipairs(t) do
  if #out>=12 then break end
  if type(b)=="table" then
   local id=R.limpo(b.id,80) or ("barra_"..i)
   if not ids[id] then
    ids[id]=true
    local max=R.inteiro(b.maximo,0,1000000,0)
    table.insert(out,{id=id,nome=R.limpo(b.nome,48) or ("Barra "..i),atual=R.inteiro(b.atual,0,max,0),maximo=max})
   end
  end
 end
 if #out==0 then return R.sanearBarras(nil) end
 return out
end
function R.sanearHabilidades(t)
 local out={};local ids={}
 for _,b in ipairs(type(t)=="table" and t or {}) do
  if #out>=40 then break end
  if type(b)=="table" and R.limpo(b.nome,48) then
   local id=R.limpo(b.id,80)
   if id and not ids[id] then
    ids[id]=true
    local bio=type(b.bio)=="string" and b.bio:gsub("[%z\1-\8\11\12\14-\31]",""):sub(1,8000) or ""
    table.insert(out,{id=id,nome=R.limpo(b.nome,48),bio=bio})
   end
  end
 end
 return out
end
R.camposPerfil={"nome","origem","classe","nex","nivel","pericias","atributos","treinamento","defesa","esquiva","resistencias","deslocamento","rolagens","itens","foto","combate","rituais","atk","dano","inic","barras","habilidades"}
function R.perfil(f)
 local r={};for _,k in ipairs(R.camposPerfil) do r[k]=R.copiar(f[k]) end;return r
end
function R.sanearPerfil(t)
 t=type(t)=="table" and t or {};local f={}
 f.nome=R.limpo(t.nome,24) or "Sem nome";f.origem=R.limpo(t.origem,24) or "Sem origem"
 f.classe=({Ocultista=true,Combatente=true,Especialista=true})[t.classe] and t.classe or "Nenhuma"
 f.nex=R.inteiro(t.nex,1,99,5);f.nivel=R.inteiro(t.nivel,1,20,1)
 f.atributos=R.sanearAtributos(t.atributos);f.pericias=R.sanearPericias(t.pericias)
 f.treinamento=R.sanearTreinamento(t.treinamento,f.pericias)
 f.defesa=R.sanearTripla(t.defesa);f.esquiva=R.sanearTripla(t.esquiva)
 f.resistencias=R.limpo(t.resistencias,300) or "";f.deslocamento=R.limpo(t.deslocamento,80) or ""
 f.rolagens=R.sanearHistorico(t.rolagens);f.foto=R.foto(t.foto);f.combate=R.sanearCombate(t.combate);f.rituais=R.sanearRituais(t.rituais)
 f.itens={};for _,it in ipairs(type(t.itens)=="table" and t.itens or {}) do
  if #f.itens>=40 then break end
  if type(it)=="table" and R.limpo(it.n,24) then table.insert(f.itens,{n=R.limpo(it.n,24),q=R.inteiro(it.q,1,999,1)}) end
 end
 f.atk=R.inteiro(t.atk,-50,99,0);f.inic=R.inteiro(t.inic,-50,99,0);f.dano=R.limpo(t.dano,20) or ""
 f.barras=R.sanearBarras(t.barras);f.habilidades=R.sanearHabilidades(t.habilidades)
 return f
end
function R.carregarPerfis(f,salvo)
 local t=type(salvo.perfis)=="table" and salvo.perfis or {}
 -- Legado: nao inventa a ficha anterior; preserva os dados antigos nos dois perfis.
 local base=R.perfil(f)
 f.perfis={normal=R.sanearPerfil(t.normal or base),transformada=R.sanearPerfil(t.transformada or base)}
 local ativo=f.intencao and "transformada" or "normal"
 for _,k in ipairs(R.camposPerfil) do f[k]=R.copiar(f.perfis[ativo][k]) end
 f.efeito=salvo.efeito~=false
end
function R.trocarPerfil(f,ligar)
 if f.intencao==ligar then return end
 if type(f.perfis)~="table" then f.perfis={normal=R.perfil(f),transformada=R.perfil(f)} end
 f.perfis[f.intencao and "transformada" or "normal"]=R.perfil(f)
 local destino=ligar and "transformada" or "normal"
 local perfil=f.perfis[destino] or R.perfil(f)
 for _,k in ipairs(R.camposPerfil) do f[k]=R.copiar(perfil[k]) end
 f.intencao=ligar
end
return R
]=]})
table.insert(pacote,{nome="TurnoRegras",classe="ModuleScript",destino="ReplicatedStorage",preservar=false,fonte=[=[
-- Nexora V3.1: ponte de compatibilidade (opcional).
-- TIPO: ModuleScript | ONDE: ReplicatedStorage | NOME: TurnoRegras
local R=require(script.Parent:WaitForChild("FichaRegras"))
return {novo=R.turnoNovo,achar=R.turnoAchar,entrar=R.turnoEntrar,avancar=R.turnoAvancar,
 voltar=R.turnoVoltar,retirar=R.turnoRetirar,sair=R.turnoSair,snapshot=R.turnoSnapshot}
]=]})
table.insert(pacote,{nome="Ui_Kit",classe="ModuleScript",destino="ReplicatedStorage",preservar=false,fonte=[=[
-- Nexora V3.1 - pacote completo
--[[
TIPO: ModuleScript
ONDE: ReplicatedStorage
NOME: UI_Kit
Utilitarios de interface. Sem dependencia do sistema de movimento.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = {}

Kit.isMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

Kit.COR = {
	FUNDO    = Color3.fromRGB(10, 18, 34),
	PAINEL   = Color3.fromRGB(16, 30, 56),
	LINHA    = Color3.fromRGB(12, 20, 40),
	BRANCO   = Color3.fromRGB(240, 250, 255),
	CIANO    = Color3.fromRGB(130, 225, 255),
	AZUL     = Color3.fromRGB(70, 140, 240),
	VERMELHO = Color3.fromRGB(255, 70, 90),
	VERDE    = Color3.fromRGB(90, 240, 160),
	LARANJA  = Color3.fromRGB(255, 185, 105),
	LAVANDA  = Color3.fromRGB(160, 175, 255),
	CINZA    = Color3.fromRGB(190, 205, 225),
	APAGADO  = Color3.fromRGB(150, 172, 200),
	ROXO     = Color3.fromRGB(170, 120, 255),
	SANGUE   = Color3.fromRGB(200, 40, 60),
}

Kit.BTN  = Kit.isMobile and 46 or 60
Kit.MARG = Kit.isMobile and 10 or 14
Kit.TOPO = Kit.isMobile and 12 or 18

function Kit.criar(cls, props, pai)
	local obj = Instance.new(cls)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if pai then obj.Parent = pai end
	return obj
end

function Kit.tween(obj, tempo, props)
	TweenService:Create(obj, TweenInfo.new(tempo or 0.2), props):Play()
end

Kit.log = function(msg)
	print("[OrdemP] " .. tostring(msg))
end

-- Botao redondo de canto (Clima / Fic / Ficha)
function Kit.botaoRedondo(pai, nome, texto, indice, cor)
	local b = Kit.criar("TextButton", {
		Name = nome,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Kit.MARG, 0, Kit.TOPO + indice * (Kit.BTN + 10)),
		Size = UDim2.fromOffset(Kit.BTN, Kit.BTN),
		BackgroundColor3 = Kit.COR.PAINEL,
		BackgroundTransparency = 0.05,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = Kit.COR.BRANCO,
		TextSize = Kit.isMobile and 11 or 12,
		Font = Enum.Font.GothamBold,
		ZIndex = 10,
		Visible = false,
	}, pai)
	Kit.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local st = Kit.criar("UIStroke", { Color = cor or Kit.COR.CIANO, Thickness = 2, Transparency = 0.2 }, b)
	TweenService:Create(st, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.6 }):Play()
	return b, st
end

-- Linha clicavel padrao (usada nos menus)
function Kit.linha(pai, ordem, texto, cor, altura)
	local row = Kit.criar("TextButton", {
		Size = UDim2.new(1, 0, 0, altura or (Kit.isMobile and 34 or 36)),
		LayoutOrder = ordem,
		BackgroundColor3 = Kit.COR.LINHA,
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 22,
	}, pai)
	Kit.criar("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
	local st = Kit.criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.7 }, row)
	Kit.criar("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Font = Enum.Font.Gotham,
		Text = texto,
		TextColor3 = Kit.COR.BRANCO,
		TextSize = Kit.isMobile and 13 or 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	return row, st
end

-- Botao pequeno de escolha (Classe / Clima etc.)
function Kit.chip(pai, ordem, texto, cor, altura)
	local b = Kit.criar("TextButton", {
		Size = UDim2.fromOffset(0, altura or 30),
		LayoutOrder = ordem,
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Kit.COR.PAINEL,
		BackgroundTransparency = 0.1,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = Kit.COR.APAGADO,
		TextSize = Kit.isMobile and 12 or 13,
		Font = Enum.Font.GothamBold,
		ZIndex = 23,
	}, pai)
	local pad = Kit.criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, b)
	local canto = Kit.criar("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	local st = Kit.criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.75 }, b)
	return b, st, pad, canto
end

return Kit
]=]})
table.insert(pacote,{nome="UiKit",classe="ModuleScript",destino="ReplicatedStorage",preservar=false,fonte=[=[
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = {}

Kit.isMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

Kit.COR = {
	FUNDO    = Color3.fromRGB(10, 18, 34),
	PAINEL   = Color3.fromRGB(16, 30, 56),
	LINHA    = Color3.fromRGB(12, 20, 40),
	BRANCO   = Color3.fromRGB(240, 250, 255),
	CIANO    = Color3.fromRGB(130, 225, 255),
	AZUL     = Color3.fromRGB(70, 140, 240),
	VERMELHO = Color3.fromRGB(255, 70, 90),
	VERDE    = Color3.fromRGB(90, 240, 160),
	LARANJA  = Color3.fromRGB(255, 185, 105),
	LAVANDA  = Color3.fromRGB(160, 175, 255),
	CINZA    = Color3.fromRGB(190, 205, 225),
	APAGADO  = Color3.fromRGB(150, 172, 200),
	ROXO     = Color3.fromRGB(170, 120, 255),
	SANGUE   = Color3.fromRGB(200, 40, 60),
}

Kit.BTN  = Kit.isMobile and 46 or 60
Kit.MARG = Kit.isMobile and 10 or 14
Kit.TOPO = Kit.isMobile and 12 or 18

function Kit.criar(cls, props, pai)
	local obj = Instance.new(cls)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if pai then obj.Parent = pai end
	return obj
end

function Kit.tween(obj, tempo, props)
	TweenService:Create(obj, TweenInfo.new(tempo or 0.2), props):Play()
end

Kit.log = function(msg)
	print("[OrdemP] " .. tostring(msg))
end

-- Botao redondo de canto (Clima / Fic / Ficha)
function Kit.botaoRedondo(pai, nome, texto, indice, cor)
	local b = Kit.criar("TextButton", {
		Name = nome,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Kit.MARG, 0, Kit.TOPO + indice * (Kit.BTN + 10)),
		Size = UDim2.fromOffset(Kit.BTN, Kit.BTN),
		BackgroundColor3 = Kit.COR.PAINEL,
		BackgroundTransparency = 0.05,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = Kit.COR.BRANCO,
		TextSize = Kit.isMobile and 11 or 12,
		Font = Enum.Font.GothamBold,
		ZIndex = 10,
		Visible = false,
	}, pai)
	Kit.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local st = Kit.criar("UIStroke", { Color = cor or Kit.COR.CIANO, Thickness = 2, Transparency = 0.2 }, b)
	TweenService:Create(st, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.6 }):Play()
	return b, st
end

-- Linha clicavel padrao (usada nos menus)
function Kit.linha(pai, ordem, texto, cor, altura)
	local row = Kit.criar("TextButton", {
		Size = UDim2.new(1, 0, 0, altura or (Kit.isMobile and 34 or 36)),
		LayoutOrder = ordem,
		BackgroundColor3 = Kit.COR.LINHA,
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 22,
	}, pai)
	Kit.criar("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
	local st = Kit.criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.7 }, row)
	Kit.criar("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Font = Enum.Font.Gotham,
		Text = texto,
		TextColor3 = Kit.COR.BRANCO,
		TextSize = Kit.isMobile and 13 or 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	return row, st
end

-- Botao pequeno de escolha (Classe / Clima etc.)
function Kit.chip(pai, ordem, texto, cor, altura)
	local b = Kit.criar("TextButton", {
		Size = UDim2.fromOffset(0, altura or 30),
		LayoutOrder = ordem,
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Kit.COR.PAINEL,
		BackgroundTransparency = 0.1,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = Kit.COR.APAGADO,
		TextSize = Kit.isMobile and 12 or 13,
		Font = Enum.Font.GothamBold,
		ZIndex = 23,
	}, pai)
	local pad = Kit.criar("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, b)
	local canto = Kit.criar("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	local st = Kit.criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.75 }, b)
	return b, st, pad, canto
end

return Kit
]=]})
table.insert(pacote,{nome="TeleportConfig",classe="ModuleScript",destino="ReplicatedStorage",preservar=true,fonte=[=[
-- TIPO: ModuleScript | ONDE: ReplicatedStorage | NOME: TeleportConfig
-- As sete places precisam pertencer a MESMA experiencia.
return {
 Places = {
  [1] = 128376219359121,
  [2] = 89461016633602,
  [3] = 0, -- Preencha o PlaceId real.
  [4] = 0,
  [5] = 0,
  [6] = 0,
  [7] = 0,
 },
 -- Por padrao, usa o papel Mestre existente no pacote.
 -- ATENCAO: o pacote original permite escolher Mestre na primeira entrada.
 -- Para restringir de verdade, defina SomenteLista = true e preencha UserIds.
 SomenteLista = false,
 MestresAutorizados = { -- UserIds, NAO nomes nem PlaceIds.
  -- [123456789] = true,
 },
 ServidorReservado = true, -- Mantem o grupo no mesmo servidor de destino.
 Intervalo = 8,
}
]=]})
table.insert(pacote,{nome="CamServer",classe="Script",destino="ServerScriptService",preservar=false,fonte=[=[
-- Nexora V3.1 | Script: CamServer em ServerScriptService
-- Permissoes e personagem no servidor; somente o Mestre lider envia o enquadramento.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local pasta=RS:FindFirstChild("NexoraCamRemotes")
if not pasta then pasta=Instance.new("Folder");pasta.Name="NexoraCamRemotes";pasta.Parent=RS end
local function remote(nome,classe)
 local r=pasta:FindFirstChild(nome)
 if r and not r:IsA(classe) then r:Destroy();r=nil end
 if not r then r=Instance.new(classe);r.Name=nome;r.Parent=pasta end
 return r
end
local control=remote("Control","RemoteFunction")
local stateEvent=remote("Estado","RemoteEvent")
local frameEvent=remote("Enquadramento","RemoteEvent")
local playersOn=false
local lider=nil
local livres={}
local backups={}
local lastFrame=0
local lastPose=nil
local lastFov=70
local function mestre(p) return p:GetAttribute("NexoraPapel")=="Mestre" end
local function modo(p)
 if lider then return p==lider and "lider" or "seguir" end
 return livres[p] and "livre" or "normal"
end
local function definir(record,obj,k,v)
 if record[obj] and record[obj][k]~=nil then return end
 local ok,old=pcall(function() return obj[k] end)
 if not ok then return end
 record[obj]=record[obj] or {};record[obj][k]=old
 pcall(function() obj[k]=v end)
end
local function ocultar(p)
 local char=p.Character
 if not char then return end
 local backup=backups[p]
 if backup and backup.char~=char then
  if backup.conn then backup.conn:Disconnect() end
  backups[p]=nil;backup=nil
 end
 if not backup then backup={char=char,props={}};backups[p]=backup end
 local function item(o)
  local rec=backup.props
  if o:IsA("BasePart") then
   definir(rec,o,"Transparency",1)
   if o.Name=="HumanoidRootPart" then definir(rec,o,"Anchored",true) end
  elseif o:IsA("Decal") or o:IsA("Texture") then definir(rec,o,"Transparency",1)
  elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("BillboardGui") then definir(rec,o,"Enabled",false)
  elseif o:IsA("Humanoid") then
   definir(rec,o,"WalkSpeed",0);definir(rec,o,"JumpPower",0);definir(rec,o,"JumpHeight",0)
   definir(rec,o,"AutoRotate",false);definir(rec,o,"DisplayDistanceType",Enum.HumanoidDisplayDistanceType.None)
  end
 end
 for _,o in ipairs(char:GetDescendants()) do item(o) end
 if not backup.conn then backup.conn=char.DescendantAdded:Connect(item) end
end
local function restaurar(p)
 local backup=backups[p]
 if not backup then return end
 if backup.conn then backup.conn:Disconnect() end
 for o,props in pairs(backup.props) do
  if o.Parent then for k,v in pairs(props) do pcall(function() o[k]=v end) end end
 end
 backups[p]=nil
end
local function snapshot(p)
 return {players=playersOn,seguir=lider~=nil,lider=lider and lider.UserId or nil,modo=modo(p),pose=lastPose,fov=lastFov}
end
local function divulgar()
 for _,p in ipairs(Players:GetPlayers()) do
  local m=modo(p)
  p:SetAttribute("NexoraCamModo",m)
  if m=="normal" then restaurar(p) else ocultar(p) end
  stateEvent:FireClient(p,snapshot(p))
 end
end
control.OnServerInvoke=function(p,acao,value)
 if acao=="dados" then return snapshot(p) end
 local papel=p:GetAttribute("NexoraPapel")
 if papel~="Mestre" and papel~="Player" then return {erro="Escolha seu papel."} end
 if acao=="players" then
  if not mestre(p) or type(value)~="boolean" then return {erro="Somente o Mestre altera Players."} end
  playersOn=value
  if not value then for pl in pairs(livres) do if not mestre(pl) then livres[pl]=nil end end end
 elseif acao=="seguir" then
  if not mestre(p) or type(value)~="boolean" then return {erro="Somente o Mestre controla Seguir Camera."} end
  if lider and lider~=p then return {erro="Outro Mestre esta controlando a camera compartilhada."} end
  livres={};lider=value and p or nil;lastPose=nil;lastFrame=0
 elseif acao=="livre" then
  if not mestre(p) and not playersOn then return {erro="Camera livre desativada pelo Mestre."} end
  if lider then
   if lider~=p then return {erro="A camera esta seguindo o Mestre."} end
   lider=nil;livres={};lastPose=nil
  else livres[p]=not livres[p] or nil end
 else return {erro="Acao invalida."} end
 divulgar();return snapshot(p)
end
local function valido(cf)
 if typeof(cf)~="CFrame" then return false end
 for _,v in ipairs({cf:GetComponents()}) do if v~=v or math.abs(v)==math.huge then return false end end
 return cf.Position.Magnitude<1000000
end
frameEvent.OnServerEvent:Connect(function(p,cf,fov)
 if p~=lider or not mestre(p) or not valido(cf) then return end
 local now=os.clock();if now-lastFrame<1/25 then return end;lastFrame=now
 lastPose=cf;lastFov=math.clamp(tonumber(fov) or 70,1,150)
 if lastFov~=lastFov then lastFov=70 end
 for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then frameEvent:FireClient(pl,lastPose,lastFov) end end
end)
local function ligar(p)
 p.CharacterAdded:Connect(function()
  task.defer(function() if modo(p)~="normal" then ocultar(p) end end)
 end)
 p:GetAttributeChangedSignal("NexoraPapel"):Connect(function()
  if lider==p and not mestre(p) then lider=nil;livres={};lastPose=nil end
  if not mestre(p) and not playersOn then livres[p]=nil end
  divulgar()
 end)
 p:SetAttribute("NexoraCamModo",modo(p))
 if modo(p)~="normal" then ocultar(p) end
end
Players.PlayerAdded:Connect(ligar)
Players.PlayerRemoving:Connect(function(p)
 restaurar(p);livres[p]=nil
 if lider==p then lider=nil;livres={};lastPose=nil end
 divulgar()
end)
for _,p in ipairs(Players:GetPlayers()) do ligar(p) end
game:BindToClose(function() for p in pairs(backups) do restaurar(p) end end)
print("[Nexora] CamServer V3.1 pronto")
]=]})
table.insert(pacote,{nome="ClimaServer",classe="Script",destino="ServerScriptService",preservar=false,fonte=[=[
-- Nexora V3.1 - pacote completo
--[[
TIPO: Script
ONDE: ServerScriptService
NOME: ClimaServer
Clima e transicoes de iluminacao; autorizacao do Mestre no servidor.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

print("[ClimaServer] iniciando...")

--==============================================================
-- REMOTE
--==============================================================
local pasta = ReplicatedStorage:FindFirstChild("ClimaRemotes")
if not pasta then
	pasta = Instance.new("Folder")
	pasta.Name = "ClimaRemotes"
	pasta.Parent = ReplicatedStorage
end

local remote = pasta:FindFirstChild("MudarClima")
if not remote or not remote:IsA("RemoteEvent") then
	if remote then remote:Destroy() end
	remote = Instance.new("RemoteEvent")
	remote.Name = "MudarClima"
	remote.Parent = pasta
end
print("[ClimaServer] remote em: " .. remote:GetFullName())

--==============================================================
-- ATMOSFERA / NEVOA / COR  (exatamente um de cada)
--==============================================================
local function garantir(nome, classe)
	local obj = Lighting:FindFirstChild(nome)
	if obj and not obj:IsA(classe) then
		obj:Destroy()
		obj = nil
	end
	if not obj then
		obj = Instance.new(classe)
		obj.Name = nome
		obj.Parent = Lighting
	end
	return obj
end

-- UMA SO atmosfera. E nela que a nevoa aparece (Density = 0.51 em toda cena).
-- Duas atmosferas no Lighting brigam entre si e a nevoa "some" -- era esse
-- o motivo de a nevoa nao ativar em nenhuma cena na versao anterior.
local atmosfera = garantir("AtmosferaClima", "Atmosphere")
local correcao = garantir("CorClima", "ColorCorrectionEffect")

local DENSIDADE_NEVOA = 0.51 -- pedido: sempre 0.51
local DENSIDADE_NEVOA_SANGUE = 0.51
local OFFSET_NEVOA = 0      -- pedido: offset 0 em toda cena
local HAZE_NEVOA = 0.21     -- pedido: Haze 0.21 em toda cena (nunca sai disso)

-- limpa atmosferas antigas/sobrando (so pode existir uma)
for _, obj in ipairs(Lighting:GetDescendants()) do
	if obj:IsA("Atmosphere") and obj ~= atmosfera then
		obj:Destroy()
	end
end

correcao.Enabled = true

-- (o script antigo as vezes deixava o Lighting.Brightness alto; aqui garantimos)
print("[ClimaServer] atmosfera, nevoa e correcao de cor prontas")

--==============================================================
-- TABELA DAS CENAS
--==============================================================
local CLIMAS = {}

local function cena(t)
	t.sat = t.sat or 0
	t.contrast = t.contrast or 0
	t.cor = t.cor or 0
	t.tint = t.tint or Color3.fromRGB(255, 255, 255)
	t.fogStart = t.fogStart or 0
	t.escuro = t.escuro or 1 -- multiplicador de luz (1 = normal, 0.4 = noite escura)
	return t
end

-- MANHA = por do sol (pedido do usuario)
CLIMAS.Manha = cena({
	clockTime = 17.6,
	brightness = 2.1,
	ambient = Color3.fromRGB(168, 132, 118),
	outdoor = Color3.fromRGB(238, 176, 124),
	fogColor = Color3.fromRGB(252, 190, 140),
	fogStart = 0,
	fogEnd = 5200,
	atmColor = Color3.fromRGB(255, 186, 132),
	atmDecay = Color3.fromRGB(196, 96, 84),
	atmGlare = 0.06,
	sat = 0.1,
	contrast = 0.02,
	cor = -0.005,
	tint = Color3.fromRGB(255, 236, 220),
})

CLIMAS.Dia = cena({
	clockTime = 13.5,
	brightness = 2.5,
	ambient = Color3.fromRGB(126, 136, 158),
	outdoor = Color3.fromRGB(170, 186, 210),
	fogColor = Color3.fromRGB(218, 232, 250),
	fogStart = 0,
	fogEnd = 5200,
	atmColor = Color3.fromRGB(202, 218, 238),
	atmDecay = Color3.fromRGB(112, 148, 194),
	atmGlare = 0,
})

CLIMAS.Tarde = cena({
	clockTime = 17.1,
	brightness = 1.45,
	ambient = Color3.fromRGB(96, 86, 90),
	outdoor = Color3.fromRGB(150, 118, 100),
	fogColor = Color3.fromRGB(164, 138, 120),
	fogStart = 0,
	fogEnd = 3600,
	atmColor = Color3.fromRGB(150, 124, 108),
	atmDecay = Color3.fromRGB(96, 74, 88),
	atmGlare = 0.01,
	sat = 0.03,
	contrast = 0.05,
	tint = Color3.fromRGB(236, 222, 214),
})

CLIMAS.Noite = cena({
	clockTime = 0,
	brightness = 1.0,
	ambient = Color3.fromRGB(88, 98, 132),
	outdoor = Color3.fromRGB(104, 118, 158),
	fogColor = Color3.fromRGB(14, 18, 36),
	fogStart = 0,
	fogEnd = 2400,
	atmColor = Color3.fromRGB(44, 54, 96),
	atmDecay = Color3.fromRGB(20, 26, 52),
	atmGlare = 0,
	contrast = 0.04,
	cor = -0.035,
	sat = -0.12,
	tint = Color3.fromRGB(200, 216, 255),
	escuro = 1,
})

CLIMAS.Sangue = cena({
	clockTime = 0.4,
	brightness = 0.95,
	ambient = Color3.fromRGB(120, 52, 48),
	outdoor = Color3.fromRGB(140, 64, 58),
	fogColor = Color3.fromRGB(92, 16, 16),
	fogStart = 0,
	fogEnd = 1900,
	-- valores pedidos para a cena de Lua de Sangue
	atmColor = Color3.fromRGB(85, 0, 0),
	atmDecay = Color3.fromRGB(165, 0, 0),
	atmHaze = 10,
	atmGlare = 10,
	sat = 0.22,
	contrast = 0.1,
	cor = -0.04,
	tint = Color3.fromRGB(255, 215, 215),
	escuro = 1,
})

--==============================================================
-- ANACRONISMO: passagem temporal rapida (manha -> noite, sem nevoa)
--==============================================================
local CICLO_ANACRONISMO = 12 -- 24 horas em 12 segundos
local ANACRO = {
	{ h = 6, c = cena({ clockTime = 6, brightness = 1.8, ambient = Color3.fromRGB(120, 110, 120), outdoor = Color3.fromRGB(205, 170, 146), fogColor = Color3.fromRGB(252, 196, 150), fogStart = 0, fogEnd = 5200, atmColor = Color3.fromRGB(255, 190, 150), atmDecay = Color3.fromRGB(175, 112, 100), atmGlare = 0.05, sat = 0.05 }) },
	{ h = 12, c = cena({ clockTime = 12, brightness = 2.5, ambient = Color3.fromRGB(126, 136, 158), outdoor = Color3.fromRGB(170, 186, 210), fogColor = Color3.fromRGB(218, 232, 250), fogStart = 0, fogEnd = 5200, atmColor = Color3.fromRGB(202, 218, 238), atmDecay = Color3.fromRGB(112, 148, 194), atmGlare = 0 }) },
	{ h = 18, c = cena({ clockTime = 18, brightness = 1.5, ambient = Color3.fromRGB(96, 86, 90), outdoor = Color3.fromRGB(150, 118, 100), fogColor = Color3.fromRGB(164, 138, 120), fogStart = 0, fogEnd = 3600, atmColor = Color3.fromRGB(150, 124, 108), atmDecay = Color3.fromRGB(96, 74, 88), atmGlare = 0.01, sat = 0.03, contrast = 0.05 }) },
	{ h = 22, c = cena({ clockTime = 22, brightness = 0.95, ambient = Color3.fromRGB(88, 98, 132), outdoor = Color3.fromRGB(104, 118, 158), fogColor = Color3.fromRGB(14, 18, 36), fogStart = 0, fogEnd = 2400, atmColor = Color3.fromRGB(44, 54, 96), atmDecay = Color3.fromRGB(20, 26, 52), atmGlare = 0, sat = -0.12, tint = Color3.fromRGB(200, 216, 255) }) },
}
ANACRO[#ANACRO + 1] = { h = 30, c = ANACRO[1].c }

--==============================================================
-- NEVOA  (usa a MESMA atmosfera do ceu)
-- Pedido do usuario: Density SEMPRE 0.51 e Offset SEMPRE 0.
-- O que muda e so a COR: branca nas cenas normais, vermelha no Ceu de Sangue.
--==============================================================
local NEVOA = {
	Dia   = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(255, 255, 255), decay = Color3.fromRGB(232, 238, 248) },
	Manha = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(255, 246, 238), decay = Color3.fromRGB(240, 226, 216) },
	Tarde = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(255, 250, 246), decay = Color3.fromRGB(236, 232, 230) },
	Noite = { density = DENSIDADE_NEVOA, haze = HAZE_NEVOA, offset = OFFSET_NEVOA, color = Color3.fromRGB(228, 236, 250), decay = Color3.fromRGB(170, 184, 210) },
}

-- nevoa desligada: mesma cor, so a densidade vai a zero (transicao suave)
local function semNevoa(t)
	return { density = 0, haze = t.haze, offset = OFFSET_NEVOA, color = t.color, decay = t.decay, corCeu = true }
end

-- nevoa da Lua de Sangue: sobe aos poucos (0.22 -> 0.38 -> 0.51).
local SANGUE = {
	-- estagios: so a densidade cresce; Haze 10, Glare 10, Color 85,0,0, Decay 165,0,0
	estagios = {
		{ density = 0.22, haze = 10, glare = 10, offset = OFFSET_NEVOA, color = Color3.fromRGB(85, 0, 0), decay = Color3.fromRGB(165, 0, 0) },
		{ density = 0.38, haze = 10, glare = 10, offset = OFFSET_NEVOA, color = Color3.fromRGB(85, 0, 0), decay = Color3.fromRGB(165, 0, 0) },
		{ density = DENSIDADE_NEVOA_SANGUE, haze = 10, glare = 10, offset = OFFSET_NEVOA, color = Color3.fromRGB(85, 0, 0), decay = Color3.fromRGB(165, 0, 0) },
	},
	intervalo = 1.4, -- segundos de cada estagio (3 x 1.4 = 4.2s, dentro do limite de 6s)
}

--==============================================================
-- UTILITARIOS
--==============================================================
local DURACAO_CENA = 2.5   -- segundos da transicao entre cenas
local DURACAO_NEVOA = 2.0  -- segundos para ligar/desligar a nevoa branca
-- SANGUE: cena (2.5s) + nevoa (2.0s) = tudo pronto em ~4.5s (limite 6s)

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerpCor(a, b, t)
	return Color3.new(lerp(a.R, b.R, t), lerp(a.G, b.G, t), lerp(a.B, b.B, t))
end

local function suavizar(t)
	return t * t * (3 - 2 * t) -- comeca e termina devagar
end

local function copiar(c)
	local n = {}
	for k, v in pairs(c) do n[k] = v end
	return n
end

local function interpolar(a, b, t)
	local r = {}
	for k, v in pairs(b) do
		local av = a[k]
		if type(v) == "number" and type(av) == "number" then
			r[k] = lerp(av, v, t)
		elseif typeof(v) == "Color3" and typeof(av) == "Color3" then
			r[k] = lerpCor(av, v, t)
		else
			r[k] = (t >= 1) and v or av
		end
	end
	return r
end

-- Cena interpolada do ciclo de 24h do Anacronismo.
local function paletaAnacronismo(hora)
	local h = hora % 24
	if h < 6 then h = h + 24 end
	for i = 1, #ANACRO - 1 do
		local a, b = ANACRO[i], ANACRO[i + 1]
		if h >= a.h and h <= b.h then
			local t = suavizar((h - a.h) / (b.h - a.h))
			local c = interpolar(a.c, b.c, t)
			c.clockTime = h % 24
			return c
		end
	end
	return ANACRO[1].c
end

-- A Atmosfera do Roblox deixa o ceu claro mesmo de madrugada (ela "brilha").
-- Por isso a noite tem, alem de ClockTime 0, brilho baixo e atmosfera fraca,
-- um "filtro" de escurecimento no ColorCorrection (multiplicando a cor).

local atualNevoa = nil -- declarado aqui para o escrever poder consultar

local function escurecer(cor, m)
	if m >= 1 then return cor end
	return Color3.new(cor.R * m, cor.G * m, cor.B * m)
end

local function escrever(c)
	local m = c.escuro or 1
	Lighting.ClockTime = c.clockTime
	Lighting.Brightness = c.brightness * m
	-- Ambiente/OutdoorAmbient garantem que o mapa continue visivel a noite
	Lighting.Ambient = escurecer(c.ambient, m)
	Lighting.OutdoorAmbient = escurecer(c.outdoor, m)
	Lighting.FogColor = c.fogColor
	Lighting.FogStart = c.fogStart
	Lighting.FogEnd = c.fogEnd

	correcao.Enabled = true
	correcao.Saturation = c.sat
	correcao.Contrast = c.contrast
	correcao.Brightness = c.cor
	correcao.TintColor = c.tint

	-- COR DO CEU na atmosfera: e isso que deixa o ceu vermelho no sangue.
	-- Se a nevoa (branca) estiver ligada, a nevoa mantem a cor dela.
	atmosfera.Glare = c.atmGlare or 0
	if not (atualNevoa and (atualNevoa.density or 0) > 0.02) then
		atmosfera.Haze = c.atmHaze or HAZE_NEVOA
	end
	if not (atualNevoa and (atualNevoa.density or 0) > 0.02) then
		atmosfera.Color = c.atmColor
		atmosfera.Decay = c.atmDecay
	end
end

-- a nevoa e escrita NA MESMA atmosfera do ceu (so uma no Lighting)
-- a nevoa mexe em Density/Offset/Haze. A COR vem dela quando a nevoa esta
-- ligada (>0) e vem da cena quando esta desligada (nevoa.corCeu = true).
local function escreverNevoa(n)
	atmosfera.Density = n.density
	atmosfera.Haze = n.haze
	atmosfera.Offset = n.offset
	if n.glare then atmosfera.Glare = n.glare end
	if not n.corCeu then
		atmosfera.Color = n.color
		atmosfera.Decay = n.decay
	end
end

--==============================================================
-- ESTADO
--==============================================================
local climaAtual = "Dia"
local nevooLigada = false
local anacronismoAtivo = false
local anacronismoHora = 6
local nevoaAntesAnacronismo = false

local atualCena = copiar(CLIMAS.Dia)  -- o que esta na tela agora
atualNevoa = copiar(NEVOA.Dia)

-- transicoes em andamento
local trCena = nil   -- {de=, para=, tempo=, total=}
local trNevoa = nil

local estagioSangue = 0
local timerSangue = nil

local function novo(tipo, de, para, total)
	if tipo == "cena" then
		trCena = { de = copiar(de), para = copiar(para), tempo = 0, total = total }
	else
		trNevoa = { de = copiar(de), para = copiar(para), tempo = 0, total = total }
	end
end

--==============================================================
-- LOOP DE TRANSICAO
--==============================================================
RunService.Heartbeat:Connect(function(dt)
	if anacronismoAtivo then
		anacronismoHora = (anacronismoHora + dt * (24 / CICLO_ANACRONISMO)) % 24
		local c = paletaAnacronismo(anacronismoHora)
		pcall(function()
			escrever(c)
            atualCena=copiar(c)
            atualNevoa=semNevoa(NEVOA[climaAtual] or NEVOA.Dia)
            Lighting.FogStart=100000;Lighting.FogEnd=1000000
			-- sem nevoa: a passagem temporal fica limpa
			atmosfera.Density = 0
			atmosfera.Haze = 0
			atmosfera.Offset = 0
			atmosfera.Glare = c.atmGlare or 0
			atmosfera.Color = c.atmColor
			atmosfera.Decay = c.atmDecay
		end)
		return
	end
	if trCena then
		trCena.tempo = trCena.tempo + dt
		local p = math.clamp(trCena.tempo / trCena.total, 0, 1)
		local e = suavizar(p)
		atualCena = interpolar(trCena.de, trCena.para, e)
		pcall(escrever, atualCena)
		if p >= 1 then
			atualCena = copiar(trCena.para)
			pcall(escrever, atualCena)
			trCena = nil
		end
	end

	if trNevoa then
		trNevoa.tempo = trNevoa.tempo + dt
		local p = math.clamp(trNevoa.tempo / trNevoa.total, 0, 1)
		local e = suavizar(p)
		atualNevoa = interpolar(trNevoa.de, trNevoa.para, e)
		pcall(escreverNevoa, atualNevoa)
		if p >= 1 then
			atualNevoa = copiar(trNevoa.para)
			pcall(escreverNevoa, atualNevoa)
			trNevoa = nil
		end
	end
end)

--==============================================================
-- SANGUE: nevoa que cresce aos poucos
--==============================================================
local function pararSangue()
	estagioSangue = 0
	if timerSangue then
		task.cancel(timerSangue)
		timerSangue = nil
	end
end

local function iniciarSangue()
	pararSangue()
	estagioSangue = 1
	-- sai de qualquer nevoa branca/desligada e vai para o estagio 1 (vermelho leve)
	novo("nevoa", atualNevoa, SANGUE.estagios[1], SANGUE.intervalo)
	print("[ClimaServer] nevoa de sangue: estagio 1")

	timerSangue = task.delay(SANGUE.intervalo, function()
		if climaAtual ~= "Sangue" then return end
		for i = 2, #SANGUE.estagios do
			task.wait(SANGUE.intervalo)
			if climaAtual ~= "Sangue" then return end
			estagioSangue = i
			novo("nevoa", atualNevoa, SANGUE.estagios[i], SANGUE.intervalo)
			print(string.format("[ClimaServer] nevoa de sangue: estagio %d | Density=%.2f", i, atmosfera.Density))
		end
	end)
end

--==============================================================
-- APLICAR CENA (com transicao)
--==============================================================
local function estado()
	return {
		clima = climaAtual,
		nevoa = not anacronismoAtivo and ((climaAtual == "Sangue") or nevooLigada),
		sangue = not anacronismoAtivo and (climaAtual == "Sangue"),
		anacronismo = anacronismoAtivo,
	}
end

local function avisar()
	for _, plr in ipairs(Players:GetPlayers()) do
		pcall(function() remote:FireClient(plr, estado()) end)
	end
end

local function transicionar(nome)
	local cfg = CLIMAS[nome]
	if not cfg then
		warn("[ClimaServer] cena desconhecida: " .. tostring(nome))
		return false
	end

	climaAtual = nome
	novo("cena", atualCena, cfg, DURACAO_CENA)

	if nome == "Sangue" then
		nevooLigada = false
		iniciarSangue()
	else
		pararSangue()
		local alvo = NEVOA[nome] or NEVOA.Dia
		if not nevooLigada then
			alvo = semNevoa(alvo)
		end
		novo("nevoa", atualNevoa, alvo, DURACAO_NEVOA)
	end

	print(string.format("[ClimaServer] CENA -> %s (transicao %.1fs) | Atmosfera: Density=%.2f Haze=%.2f Glare=%.2f Color=%s Decay=%s",
		nome, DURACAO_CENA, atmosfera.Density, atmosfera.Haze, atmosfera.Glare,
		tostring(atmosfera.Color), tostring(atmosfera.Decay)))
	avisar()
	return true
end

local function mexerNevoa(ligar)
	if climaAtual == "Sangue" then return end
	nevooLigada = ligar
	local alvo = NEVOA[climaAtual] or NEVOA.Dia
	if not ligar then
		alvo = semNevoa(alvo)
	end
	novo("nevoa", atualNevoa, alvo, DURACAO_NEVOA)
	print(string.format("[ClimaServer] nevoa -> %s | Density=%.2f Offset=%.2f cor=%s",
		tostring(ligar), atmosfera.Density, atmosfera.Offset, tostring(atmosfera.Color)))
	avisar()
end

--==============================================================
-- PEDIDOS DO CLIENTE
--==============================================================
remote.OnServerEvent:Connect(function(plr, acao, valor)
	print("[ClimaServer] pedido de " .. tostring(plr and plr.Name) .. ": " .. tostring(acao) .. " / " .. tostring(valor))

	if acao == "Estado" then
		remote:FireClient(plr, estado())
		return
	end

	if plr:GetAttribute("NexoraPapel")~="Mestre" then return end

 if acao == "Nevoa" then
        if anacronismoAtivo then avisar();return end
		mexerNevoa(valor == true)
		return
	end

	if acao == "Anacronismo" then
		local ligar=valor==true
        if ligar==anacronismoAtivo then avisar();return end
        anacronismoAtivo = ligar
		if anacronismoAtivo then
			nevoaAntesAnacronismo = nevooLigada
			nevooLigada = false
			pararSangue()
			trCena = nil
			trNevoa = nil
			anacronismoHora = 6
			print("[ClimaServer] anacronismo ON: ciclo de 24h em " .. CICLO_ANACRONISMO .. "s, sem nevoa")
		else
			nevooLigada = nevoaAntesAnacronismo
            transicionar(climaAtual)
			local alvo = NEVOA[climaAtual] or NEVOA.Dia
			if not nevooLigada then alvo = semNevoa(alvo) end
			novo("nevoa", atualNevoa, alvo, 0.8)
			print("[ClimaServer] anacronismo OFF: cena " .. tostring(climaAtual) .. " restaurada")
		end
		avisar()
		return
	end

	-- Pedidos invalidos nao interrompem o ciclo.
    if not CLIMAS[acao] then return end
    -- escolher uma cena fixa encerra o anacronismo
	if anacronismoAtivo then
		anacronismoAtivo = false
		nevooLigada = nevoaAntesAnacronismo
		print("[ClimaServer] cena escolhida: anacronismo desativado")
	end

	transicionar(acao)
end)

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function()
		task.wait(1)
		pcall(function() remote:FireClient(plr, estado()) end)
	end)
end)

-- estado inicial: aplica Dia direto, sem transicao longa
atualCena = copiar(CLIMAS.Dia)
atualNevoa = copiar(NEVOA.Dia)
pcall(escrever, atualCena)
pcall(function()
	escreverNevoa(atualNevoa)
	print(string.format("[ClimaServer] nevoa inicial: Density=%.2f Offset=%.2f", atmosfera.Density, atmosfera.Offset))
end)

print("[ClimaServer] pronto.")
]=]})
table.insert(pacote,{nome="FichaServer",classe="Script",destino="ServerScriptService",preservar=false,fonte=[=[
-- Nexora V3.1 - pacote completo
--[[
TIPO: Script
ONDE: ServerScriptService
NOME: FichaServer
Ficha, elemento, Intencao e permissoes de edicao do Mestre.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local modRegras=ReplicatedStorage:WaitForChild("FichaRegras",10)
if not modRegras or not modRegras:IsA("ModuleScript") then
 warn("[Nexora] Instale FICHA_REGRAS.lua como ModuleScript FichaRegras em ReplicatedStorage.")
 return
end
local okRegras,Regras=pcall(require,modRegras)
if not okRegras or type(Regras)~="table" or type(Regras.turnoSnapshot)~="function" then
 warn("[Nexora] FichaRegras incorreto/desatualizado: atualize com o arquivo V3.1. "..tostring(Regras))
 return
end
local function ehInimigo(alvo)
 return type(alvo)=="table" and rawget(alvo,"inimigo")==true
end

local CLASSES = { Ocultista = true, Combatente = true, Especialista = true }
local ELEMENTOS = { Morte = true, Sangue = true, Conhecimento = true, Energia = true }

--==============================================================
-- REMOTES
--==============================================================
local pasta = ReplicatedStorage:FindFirstChild("OrdemRemotes")
if not pasta then
	pasta = Instance.new("Folder")
	pasta.Name = "OrdemRemotes"
	pasta.Parent = ReplicatedStorage
end

-- cria o remote certo; se existir outro de tipo diferente, troca
local function garantir(nome, classe)
	local r = pasta:FindFirstChild(nome)
	if r and r.ClassName ~= classe then
		warn("[OrdemP] " .. nome .. " estava como " .. r.ClassName .. " e virou " .. classe)
		r:Destroy()
		r = nil
	end
	if not r then
		r = Instance.new(classe)
		r.Name = nome
		r.Parent = pasta
	end
	return r
end

garantir("MudarClima", "RemoteEvent")        -- usado pelo CLIMA_GUI
local testePericia = garantir("TestePericia", "RemoteFunction")
local pedirFicha = garantir("PedirFicha", "RemoteFunction")
local mudarFicha = garantir("MudarFicha", "RemoteEvent")
local fichaAtualizada = garantir("FichaAtualizada", "RemoteEvent")
local eventoIntencao = garantir("Intencao", "RemoteEvent")
local eventoAviso = garantir("AvisoIntencao", "RemoteEvent")
local turnoDados=garantir("TurnoDados","RemoteFunction")
local turnoControl=garantir("TurnoControl","RemoteFunction")
local turnoAtualizado=garantir("TurnoAtualizado","RemoteEvent")
local combateControl=garantir("CombateControl","RemoteFunction")
local rolarCombate=garantir("RolarCombate","RemoteFunction")

--==============================================================
-- SALVAMENTO (DataStore, opcional)
--==============================================================
local DataStoreService = game:GetService("DataStoreService")
local store = nil
do
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore("OrdemFichas_v2")
	end)
	if ok and s then
		store = s
	else
		warn("[OrdemP] DataStore indisponivel: a ficha vale so nesta sessao")
	end
end

-- Snapshots independentes e gravacoes serializadas por chave.
local gravacoes={}
local errosGravacao={}
local function copiarDados(v)
 if type(v)~="table" then return v end
 local r={};for k,x in pairs(v) do r[k]=copiarDados(x) end;return r
end
local function gravar(chaveDados,dados)
 if not store then return end
 local q=gravacoes[chaveDados]
 if q then q.pendente=copiarDados(dados);return end
 q={pendente=copiarDados(dados)};gravacoes[chaveDados]=q
 task.spawn(function()
  while q.pendente do
   local snapshot=q.pendente;q.pendente=nil
   local sucesso=false
   for tentativa=1,3 do
    local ok,err=pcall(function()
     store:UpdateAsync(chaveDados,function() return snapshot end)
    end)
    if ok then sucesso=true;errosGravacao[chaveDados]=nil;break end
    errosGravacao[chaveDados]=tostring(err)
    if tentativa<3 then task.wait(tentativa) end
   end
   if not sucesso then warn("[Nexora] Falha ao salvar "..chaveDados..": "..tostring(errosGravacao[chaveDados])) end
  end
  gravacoes[chaveDados]=nil
 end)
end

local function chave(p)
	return "ficha_" .. tostring(p.UserId)
end

local function dadosParaSalvar(f)
 local perfis=Regras.copiar(f.perfis or {normal=Regras.perfil(f),transformada=Regras.perfil(f)})
 perfis[f.intencao and "transformada" or "normal"]=Regras.perfil(f)
 return {
		nome = f.nome,
		origem = f.origem,
		classe = f.classe,
		nex = f.nex,
		nivel = f.nivel,
		elemento = f.elemento,
		intencao = f.intencao, efeito=f.efeito,perfis=perfis,barras=f.barras,habilidades=f.habilidades,
		pericias = f.pericias,
  atributos=f.atributos,treinamento=f.treinamento,defesa=f.defesa,esquiva=f.esquiva,resistencias=f.resistencias,deslocamento=f.deslocamento,rolagens=f.rolagens,
		itens = f.itens, foto=f.foto,combate=f.combate,
		rituais = f.rituais,
		atk = f.atk,
		dano = f.dano,
		inic = f.inic,
	}
end

local carregandoFichas={}
local erroLeituraFichas={}
local inimigos={}
local bancosInimigos={}
local salvarInimigos=function() end
local enviarInimigo=function() end
local function salvarFicha(p, f)
	if ehInimigo(p) then salvarInimigos(p.dono);return end
 if p:GetAttribute("NexoraFichaSalvaTeleport") then return end
 if not store or not f or carregandoFichas[p] or erroLeituraFichas[p] then return end
 gravar(chave(p),dadosParaSalvar(f))
end

local function carregarFicha(p)
	if not store then return nil end
	local ok, valor = pcall(function()
		local op=DataStoreGetOptions.new();op.UseCache=false
  return store:GetAsync(chave(p),op)
	end)
	if not ok then
  erroLeituraFichas[p]=true
  warn("[Nexora] Falha ao ler ficha; salvamento bloqueado para preservar os dados antigos: "..tostring(valor))
  return nil
 end
 if type(valor)=="table" then return valor end
 return nil
end

--==============================================================
-- FICHAS
--==============================================================
local fichas = {}
local observando = {}
local caracteresLigados={}
local listar = garantir("ListarFichas", "RemoteFunction")
local function mestre(p) return p:GetAttribute("NexoraPapel")=="Mestre" end
-- Todos os clientes veem somente nome, iniciativa e turno; nenhuma ficha privada.
local estadoTurnos={combates={},ativo=nil}
local numeroCombate=0
local turnosAlterados=false
local turnosCarregando=true
local erroLeituraTurnos=false
local hs25=game:GetService("HttpService")
-- Combates persistem no mesmo DataStore sem misturar dados privados das fichas.
local carregamentoTurnos=function()
if store then
 local ok,d=pcall(function() return store:GetAsync("combates_v25") end)
 if not ok then erroLeituraTurnos=true;warn("[Nexora] Leitura de combates falhou; salvamento bloqueado: "..tostring(d)) end
 if ok and not turnosAlterados and type(d)=="table" and type(d.combates)=="table" then
  numeroCombate=Regras.inteiro(d.numero,0,1000000,0)
  local used={}
  for _,c in ipairs(d.combates) do
   if #estadoTurnos.combates>=30 then break end
   if type(c)=="table" and type(c.id)=="string" and #c.id<=80 and c.id:sub(1,4)=="CMB_" and not used[c.id] then
    used[c.id]=true
    local clean=Regras.turnoNovo(Regras.limpo(c.nome,40) or "Combate",c.id)
    local refs={}
    for _,m in ipairs(type(c.membros)=="table" and c.membros or {}) do
     if #clean.membros>=400 then break end
     if type(m)=="table" and type(m.ref)=="string" and #m.ref<=80 and not refs[m.ref] then
      local nome=Regras.limpo(m.nome,40)
      if nome then refs[m.ref]=true;table.insert(clean.membros,{ref=m.ref,nome=nome,inic=Regras.inteiro(m.inic,-9999,9999,0),tipo=m.tipo=="inimigo" and "inimigo" or "player"}) end
     end
    end
    clean.atual=Regras.inteiro(c.atual,1,math.max(1,#clean.membros),1);clean.iniciado=c.iniciado==true
    table.insert(estadoTurnos.combates,clean)
   end
  end
  numeroCombate=math.max(numeroCombate,#estadoTurnos.combates)
  estadoTurnos.ativo=Regras.turnoAchar(estadoTurnos.combates,d.ativo) and d.ativo or (estadoTurnos.combates[1] and estadoTurnos.combates[1].id)
 end
end
end

local function salvarTurnos()
 if not store or turnosCarregando or erroLeituraTurnos then return end
 local data=Regras.turnoSnapshot(estadoTurnos);data.numero=numeroCombate
 for i,c in ipairs(estadoTurnos.combates) do data.combates[i].iniciado=c.iniciado==true end
 gravar("combates_v25",data)
end
local saveTurnosPendente=false
local versaoTurnos=0
local function agendarTurnos()
 if not store or saveTurnosPendente then return end
 saveTurnosPendente=true
 task.delay(1.5,function()
  local v=versaoTurnos
  salvarTurnos();saveTurnosPendente=false
  if v~=versaoTurnos then agendarTurnos() end
 end)
end
local function divulgarTurnos()
 turnosAlterados=true
 turnoAtualizado:FireAllClients(Regras.turnoSnapshot(estadoTurnos))
 versaoTurnos=versaoTurnos+1;agendarTurnos()
end
game:BindToClose(salvarTurnos)
local function combateAtivo()
 return Regras.turnoAchar(estadoTurnos.combates,estadoTurnos.ativo)
end
local function criarCombate(nome)
 if #estadoTurnos.combates>=30 then return nil end
 numeroCombate=numeroCombate+1
 local c=Regras.turnoNovo(nome or ("Combate "..tostring(numeroCombate)),"CMB_"..hs25:GenerateGUID(false))
 table.insert(estadoTurnos.combates,c);estadoTurnos.ativo=c.id;return c
end
local function registrarIniciativa(alvo,f,res)
 if turnosCarregando then return end
 local c=combateAtivo()
 if not c then c=criarCombate() end
 if not c then return end
 if #c.membros>=400 then
  local existente=false;for _,m in ipairs(c.membros) do if m.ref==tostring(alvo.UserId) then existente=true end end
  if not existente then return end
 end
 Regras.turnoEntrar(c,{ref=tostring(alvo.UserId),nome=f.nome,inic=res.total,tipo=ehInimigo(alvo) and "inimigo" or "player"})
 divulgarTurnos()
end
turnoDados.OnServerInvoke=function(p)
 if not p:GetAttribute("NexoraPapel") then return {erro="Escolha seu papel."} end
 return Regras.turnoSnapshot(estadoTurnos)
end
turnoControl.OnServerInvoke=function(p,acao,data)
 if pasta:GetAttribute("NexoraTeleportando") then return {erro="Teleporte em andamento. Aguarde."} end
 if not mestre(p) then return {erro="Somente o Mestre controla turnos."} end
 if turnosCarregando then return {erro="Combates ainda carregando. Tente novamente."} end
 if type(data)~="table" then data={} end
 local c=combateAtivo()
 if acao=="criar" then
  local nome=Regras.limpo(data.nome,40)
  if not criarCombate(nome) then return {erro="Limite de 30 combates."} end
 elseif acao=="selecionar" then
  if not Regras.turnoAchar(estadoTurnos.combates,data.id) then return {erro="Combate inexistente."} end
  estadoTurnos.ativo=data.id
 elseif acao=="apagar" then
  if not Regras.turnoAchar(estadoTurnos.combates,data.id) then return {erro="Combate inexistente."} end
  for i,v in ipairs(estadoTurnos.combates) do if v.id==data.id then table.remove(estadoTurnos.combates,i);break end end
  if estadoTurnos.ativo==data.id then estadoTurnos.ativo=estadoTurnos.combates[1] and estadoTurnos.combates[1].id or nil end
 elseif acao=="avancar" or acao=="retornar" then
  if not c then return {erro="Nenhum combate ativo."} end
  if acao=="avancar" then Regras.turnoAvancar(c) else Regras.turnoVoltar(c) end
 elseif acao=="retirar" then
  if not c or not Regras.turnoRetirar(c,data.ref) then return {erro="Selecione uma ficha do combate."} end
 else return {erro="Acao invalida."} end
 divulgarTurnos();return Regras.turnoSnapshot(estadoTurnos)
end

local function resolverAlvo(autor,id)
 if type(id)=="string" and id:sub(1,4)=="INI_" then
  local e=inimigos[id]
  if e and mestre(autor) and e.dono==autor.UserId then return e end
  return nil
 end
 return Players:GetPlayerByUserId(tonumber(id) or 0)
end

local function novaFicha()
	return {
		nome = "Sem nome",
		origem = "Sem origem",
		classe = "Nenhuma",
		nex = 5,
		nivel = 1,
		elemento = "",
		intencao = false, efeito=true,barras=Regras.sanearBarras(nil),habilidades={},
		pericias = {},
  atributos=Regras.novosAtributos(),treinamento={},defesa={0,0,0},esquiva={0,0,0},resistencias="",deslocamento="",rolagens={},
		itens = {}, foto="",combate={},
		rituais = {},
		atk = 0,
		dano = "",
		inic = 0,
	}
end

local function limitar(v, minimo, maximo, padrao)
	v = tonumber(v)
	if not v or v~=v or math.abs(v)==math.huge then return padrao end
	v = math.floor(v + 0.5)
	if v < minimo then v = minimo end
	if v > maximo then v = maximo end
	return v
end

local function limparTexto(v, limite)
	if type(v) ~= "string" then return nil end
	v = string.gsub(v, "[%z\1-\31]", "")
	v = string.sub(v, 1, limite or 24)
	v = string.gsub(v, "^%s*(.-)%s*$", "%1")
	if v == "" then return nil end
	return v
end

local sanearPericias=Regras.sanearPericias

local function sanearItens(t)
	local out = {}
	if type(t) ~= "table" then return out end
	for _, it in ipairs(t) do
		if type(it) == "table" then
			local n = limparTexto(it.n, 24)
			local q = limitar(it.q, 0, 999, 1)
			if n and q > 0 and #out < 40 then
				table.insert(out, { n = n, q = q })
			end
		end
	end
	return out
end

local function sanearRituais(t)
	if type(Regras.sanearRituais)=="function" then return Regras.sanearRituais(t) end
	local out = {}
	if type(t) ~= "table" then return out end
	for _, it in ipairs(t) do
		if type(it) == "table" then
			local n = limparTexto(it.n, 24)
			local c = limitar(it.c, 1, 4, 1)
			if n and #out < 40 then
				table.insert(out, { n = n, c = c })
			end
		end
	end
	return out
end

local function dadosCliente(alvo)
 local f=fichas[alvo];if not f then return nil end
 local d=copiarDados(f);d.perfis=nil;d._perfil=f.intencao and "transformada" or "normal";d._carregando=carregandoFichas[alvo]==true;d._erroLeitura=erroLeituraFichas[alvo]==true
 return d
end

local function enviarPara(destino)
 if ehInimigo(destino) then enviarInimigo(destino);return end
	if destino and destino.Parent then
		if not fichas[destino] then return end
  fichaAtualizada:FireClient(destino, dadosCliente(destino), destino.UserId)
  for p,alvo in pairs(observando) do
   if alvo==destino and p.Parent and mestre(p) then fichaAtualizada:FireClient(p,dadosCliente(destino),destino.UserId) end
  end
	end
end

local function agendarSalvar(p)
	task.delay(1.5, function()
		if fichas[p] then salvarFicha(p, fichas[p]) end
	end)
end

local function aplicarMudanca(p, campo, valor)
	if not fichas[p] then fichas[p] = novaFicha() end
	local f = fichas[p]

	if campo == "nome" then
		local t = limparTexto(valor, 24)
		if not t then return false end
		f.nome = t
	elseif campo == "origem" then
		local t = limparTexto(valor, 24)
		if not t then return false end
		f.origem = t
	elseif campo == "classe" then
		if not CLASSES[valor] then return false end
		f.classe = valor
	elseif campo == "elemento" then
		if valor~="" and not ELEMENTOS[valor] then return false end
		f.elemento = valor
	elseif campo == "nex" then
		f.nex = limitar(valor, 1, 99, f.nex)
	elseif campo == "nivel" then
		f.nivel = limitar(valor, 1, 20, f.nivel)
	elseif campo == "pericias" then
		f.pericias = sanearPericias(valor)
	elseif campo=="efeito" then
  f.efeito=valor==true
 elseif campo=="barras" then
  f.barras=Regras.sanearBarras(valor)
 elseif campo=="habilidades" then
  -- Criacao/edicao de habilidades usa CombateControl com IDs do servidor.
  return false
 elseif campo=="atributos" then
  f.atributos=Regras.sanearAtributos(valor)
 elseif campo=="treinamento" then
  f.treinamento=Regras.sanearTreinamento(valor,f.pericias)
 elseif campo=="defesa" or campo=="esquiva" then
  f[campo]=Regras.sanearTripla(valor)
 elseif campo=="resistencias" or campo=="deslocamento" then
  if type(valor)~="string" then return false end
  f[campo]=valor:gsub("[%z\1-\31]",""):sub(1,campo=="resistencias" and 300 or 80)
 elseif campo=="foto" then
  if type(valor)~="string" then return false end
  f.foto=Regras.foto(valor)
 elseif campo=="combate" then
  f.combate=Regras.sanearCombate(valor)
 elseif campo == "itens" then
		f.itens = sanearItens(valor)
	elseif campo == "rituais" then
		f.rituais = sanearRituais(valor)
	elseif campo == "atk" then
		f.atk = limitar(valor, -50, 99, f.atk or 0)
	elseif campo == "inic" then
		f.inic = limitar(valor, -50, 99, f.inic or 0)
	elseif campo == "dano" then
		local t = tostring(valor or "")
		if #t > 20 or string.find(t, "[^%dd%+%-%s]") then return false end
		f.dano = string.gsub(t, "^%s*(.-)%s*$", "%1")
	else
		return false
	end
	return true
end

-- Inimigos: fichas privadas do Mestre, persistidas por UserId.
do
 local get=garantir("InimigosDados","RemoteFunction")
 local ctl=garantir("InimigosControl","RemoteFunction")
 local hs=game:GetService("HttpService")
 local function texto(v,max)
  if type(v)~="string" then return nil end
  v=v:gsub("[%z\1-\31]",""):match("^%s*(.-)%s*$")
  if v=="" or #v>max then return nil end
  return v
 end
 local function target(id,dono,f)
  local e={inimigo=true,UserId=id,dono=dono,Parent=true,Name=f.nome}
  function e:GetAttribute(k) if k=="NexoraPapel" then return "Player" end end
  inimigos[id]=e;fichas[e]=f
  return e
 end
 local function banco(p)
  local key=tostring(p.UserId)
  if bancosInimigos[key] then return bancosInimigos[key] end
  local b={pastas={},entradas={},carregando=true}
  bancosInimigos[key]=b
  if store then
   local ok,d=pcall(function() return store:GetAsync("inimigos_"..key) end)
   if not ok then b.erroLeitura=true;warn("[Nexora] Falha ao carregar inimigos; salvamento bloqueado: "..tostring(d)) end
   if ok and type(d)=="table" then
    for _,folder in ipairs(type(d.pastas)=="table" and d.pastas or {}) do
     if #b.pastas>=60 then break end
     if type(folder)=="table" and type(folder.id)=="string" and texto(folder.nome,40) and Regras.nomeCorValido(folder.cor) then table.insert(b.pastas,{id=folder.id,nome=folder.nome,cor=folder.cor}) end
    end
    for _,entry in ipairs(type(d.entradas)=="table" and d.entradas or {}) do
     if #b.entradas>=300 then break end
     if type(entry)=="table" and type(entry.id)=="string" and entry.id:sub(1,4)=="INI_" and type(entry.ficha)=="table" then
      local f=novaFicha();local e=target(entry.id,p.UserId,f)
      for campo,valor in pairs(entry.ficha) do aplicarMudanca(e,campo,valor) end
      f.intencao=entry.ficha.intencao==true
      f.rolagens=Regras.sanearHistorico(entry.ficha.rolagens)
      f.treinamento=Regras.sanearTreinamento(entry.ficha.treinamento,f.pericias)
      Regras.carregarPerfis(f,entry.ficha)
      local pastaValida=nil
      for _,folder in ipairs(b.pastas) do if folder.id==entry.pasta then pastaValida=entry.pasta end end
      table.insert(b.entradas,{id=entry.id,pasta=pastaValida})
     end
    end
   end
  end
  b.carregando=false
  return b
 end
 local function snapshot(p)
  local b=banco(p);if b.carregando then return {erro="Inimigos ainda carregando."} end;local entries={}
  for _,entry in ipairs(b.entradas) do
   local e=inimigos[entry.id];local f=e and fichas[e]
   if f then table.insert(entries,{id=entry.id,nome=f.nome,foto=f.foto,pasta=entry.pasta}) end
  end
  return {pastas=b.pastas,inimigos=entries}
 end
 salvarInimigos=function(dono)
  local b=bancosInimigos[tostring(dono)]
  if not store or not b or b.carregando or b.erroLeitura then return end
  local entries={}
  for _,entry in ipairs(b.entradas) do
   local e=inimigos[entry.id];local f=e and fichas[e]
   if f then table.insert(entries,{id=entry.id,pasta=entry.pasta,ficha=dadosParaSalvar(f)}) end
  end
  local payload={v=1,pastas=b.pastas,entradas=entries}
  gravar("inimigos_"..tostring(dono),payload)
 end
 enviarInimigo=function(e)
  local dono=Players:GetPlayerByUserId(e.dono)
  if dono and mestre(dono) then fichaAtualizada:FireClient(dono,dadosCliente(e),e.UserId) end
 end
 get.OnServerInvoke=function(p)
  if not mestre(p) then return {erro="Apenas o Mestre pode acessar inimigos."} end
  return snapshot(p)
 end
 ctl.OnServerInvoke=function(p,acao,data)
 if pasta:GetAttribute("NexoraTeleportando") then return {erro="Teleporte em andamento. Aguarde."} end
  if not mestre(p) then return {erro="Apenas o Mestre pode gerenciar inimigos."} end
  if type(data)~="table" then return {erro="Dados invalidos."} end
  local b=banco(p)
  if b.carregando then return {erro="Inimigos ainda carregando. Tente novamente."} end
  local function folder(id) for _,v in ipairs(b.pastas) do if v.id==id then return v end end end
  local function enemy(id) for i,v in ipairs(b.entradas) do if v.id==id then return v,i end end end
  local created
  if acao=="criar" then
   local nome=texto(data.nome,24)
   if not nome or #b.entradas>=300 then return {erro="Informe nome de ate 24 bytes; limite 300 fichas."} end
   if data.pasta and not folder(data.pasta) then return {erro="Pasta invalida."} end
   local id="INI_"..hs:GenerateGUID(false)
   local f=novaFicha();f.nome=nome;f.foto=Regras.foto(data.foto);target(id,p.UserId,f)
   table.insert(b.entradas,{id=id,pasta=data.pasta});created=id
  elseif acao=="pasta" then
   local nome=texto(data.nome,40)
   if not nome or not Regras.nomeCorValido(data.cor) or #b.pastas>=60 then return {erro="Nome/cor invalidos ou limite 60 pastas."} end
   table.insert(b.pastas,{id="FOL_"..hs:GenerateGUID(false),nome=nome,cor=data.cor})
  elseif acao=="editarPasta" then
   local f=folder(data.id);local nome=texto(data.nome,40)
   if not f or not nome or not Regras.nomeCorValido(data.cor) then return {erro="Pasta invalida."} end
   f.nome=nome;f.cor=data.cor
  elseif acao=="apagarPasta" then
   if not folder(data.id) then return {erro="Pasta invalida."} end
   for i,v in ipairs(b.pastas) do if v.id==data.id then table.remove(b.pastas,i);break end end
   for _,v in ipairs(b.entradas) do if v.pasta==data.id then v.pasta=nil end end
  elseif acao=="mover" then
   local entry=enemy(data.id)
   if not entry or (data.pasta and not folder(data.pasta)) then return {erro="Ficha/pasta invalida."} end
   entry.pasta=data.pasta
  elseif acao=="apagar" then
   local entry,i=enemy(data.id);if not entry then return {erro="Ficha invalida."} end
   local e=inimigos[entry.id];table.remove(b.entradas,i)
   if e then fichas[e]=nil;e.Parent=nil end
   inimigos[entry.id]=nil;Regras.turnoSair(estadoTurnos.combates,entry.id);divulgarTurnos();fichaAtualizada:FireClient(p,nil,entry.id)
  else return {erro="Acao invalida."} end
  salvarInimigos(p.UserId)
  local d=snapshot(p);d.criado=created;return d
 end
 Players.PlayerRemoving:Connect(function(p) salvarInimigos(p.UserId) end)
 game:BindToClose(function() for dono in pairs(bancosInimigos) do salvarInimigos(tonumber(dono)) end end)
end

--==============================================================
-- ENTRADA / SAIDA DE JOGADORES
--==============================================================
local function prepararJogador(p)
 if ehInimigo(p) then return end
	if p:GetAttribute("NexoraPapel")~="Player" or fichas[p] then return end
	fichas[p] = novaFicha()
 carregandoFichas[p]=true
 local fichaInicial=fichas[p]
 task.spawn(function()
		local salvo = carregarFicha(p)
  if not fichas[p] or fichas[p]~=fichaInicial then return end
  carregandoFichas[p]=nil
  if not salvo then enviarPara(p);return end
		local f = fichas[p]
		if type(salvo.nome) == "string" then f.nome = salvo.nome end
		if type(salvo.origem) == "string" then f.origem = salvo.origem end
		if CLASSES[salvo.classe] then f.classe = salvo.classe end
		f.nex = limitar(salvo.nex, 1, 99, f.nex)
		f.nivel = limitar(salvo.nivel, 1, 20, f.nivel)
		if ELEMENTOS[salvo.elemento] then f.elemento = salvo.elemento end
		f.intencao = (salvo.intencao == true)
		f.pericias = sanearPericias(salvo.pericias)
  f.atributos=Regras.sanearAtributos(salvo.atributos)
  f.treinamento=Regras.sanearTreinamento(salvo.treinamento,f.pericias)
  f.defesa=Regras.sanearTripla(salvo.defesa);f.esquiva=Regras.sanearTripla(salvo.esquiva)
  f.resistencias=type(salvo.resistencias)=="string" and salvo.resistencias:sub(1,300) or ""
  f.deslocamento=type(salvo.deslocamento)=="string" and salvo.deslocamento:sub(1,80) or ""
  f.rolagens=Regras.sanearHistorico(salvo.rolagens)
		f.foto=Regras.foto(salvo.foto);f.combate=Regras.sanearCombate(salvo.combate)
  f.itens = sanearItens(salvo.itens)
		f.rituais = sanearRituais(salvo.rituais)
		f.atk = limitar(salvo.atk, -50, 99, 0)
		f.inic = limitar(salvo.inic, -50, 99, 0)
		if type(salvo.dano) == "string" and #salvo.dano <= 20 and not string.find(salvo.dano, "[^%dd%+%-%s]") then
			f.dano = salvo.dano
		end
		Regras.carregarPerfis(f,salvo)
		enviarPara(p)
		print("[OrdemP] ficha carregada de " .. p.Name)
	end)

 if not caracteresLigados[p] then
  caracteresLigados[p]=p.CharacterAdded:Connect(function()
   task.wait(1);enviarPara(p)
  end)
 end
end

Players.PlayerAdded:Connect(function(p)
	p:GetAttributeChangedSignal("NexoraPapel"):Connect(function()
  if mestre(p) then if fichas[p] then salvarFicha(p,fichas[p]) end;fichas[p]=nil else prepararJogador(p) end
 end)
 prepararJogador(p)
end)

Players.PlayerRemoving:Connect(function(p)
	if fichas[p] then salvarFicha(p, fichas[p]) end
	fichas[p] = nil
 if caracteresLigados[p] then caracteresLigados[p]:Disconnect();caracteresLigados[p]=nil end
 carregandoFichas[p]=nil;erroLeituraFichas[p]=nil
 observando[p]=nil
 for pl,alvo in pairs(observando) do if alvo==p then observando[pl]=nil; fichaAtualizada:FireClient(pl,nil,p.UserId) end end
end)

for _, p in ipairs(Players:GetPlayers()) do
 p:GetAttributeChangedSignal("NexoraPapel"):Connect(function() if mestre(p) then if fichas[p] then salvarFicha(p,fichas[p]) end;fichas[p]=nil else prepararJogador(p) end end)
	prepararJogador(p)
end

--==============================================================
-- LEITURA
--==============================================================
listar.OnServerInvoke=function(p)
 if not mestre(p) then return {} end
 local lista={}
 for _,pl in ipairs(Players:GetPlayers()) do
  if pl:GetAttribute("NexoraPapel")=="Player" then
   prepararJogador(pl)
   table.insert(lista,{id=pl.UserId,nome=(fichas[pl] and fichas[pl].nome~="" and fichas[pl].nome) or pl.Name,usuario=pl.Name})
  end
 end
 table.sort(lista,function(a,b) return a.nome<b.nome end)
 return lista
end
pedirFicha.OnServerInvoke=function(p,id)
 local alvo=p
 if mestre(p) then
  alvo=resolverAlvo(p,id)
  if not alvo or alvo:GetAttribute("NexoraPapel")~="Player" then observando[p]=nil; return nil end
  observando[p]=alvo
 elseif p:GetAttribute("NexoraPapel")~="Player" or (id and id~=p.UserId) then return nil end
 prepararJogador(alvo)
 return dadosCliente(alvo)
end
--==============================================================
-- ESCRITA
--==============================================================
mudarFicha.OnServerEvent:Connect(function(p, campo, valor, id)
 if pasta:GetAttribute("NexoraTeleportando") then return end
 local autor=p
 if mestre(p) then p=resolverAlvo(autor,id) end
 if not p or p:GetAttribute("NexoraPapel")~="Player" then return end
 if not mestre(autor) and id and id~=autor.UserId then return end
	if type(campo) ~= "string" or campo=="combate" or carregandoFichas[p] then return end
	local ok, err = pcall(function()
		if aplicarMudanca(p, campo, valor) then
			enviarPara(p)   -- so o dono da ficha recebe o eco
			agendarSalvar(p)
		end
	end)
	if not ok then
		warn("[OrdemP] erro ao aplicar mudanca: " .. tostring(err))
	end
end)

-- Testes autoritativos: cliente manda apenas o nome e dono da ficha.
-- Resultado nao pode ser editado pelo remote MudarFicha.
do
 local ultima={}
 testePericia.OnServerInvoke=function(autor,nome,id)
 if pasta:GetAttribute("NexoraTeleportando") then return {erro="Teleporte em andamento. Aguarde."} end
  if type(nome)~="string" then return {erro="Perícia inválida."} end
  if nome=="Iniciativa" and turnosCarregando then return {erro="Combates ainda carregando. Tente novamente."} end
  local alvo=autor
  if mestre(autor) then alvo=resolverAlvo(autor,id)
  elseif id and id~=autor.UserId then return {erro="Ficha não autorizada."} end
  if not alvo or alvo:GetAttribute("NexoraPapel")~="Player" then return {erro="Ficha indisponível."} end
  local now=os.clock()
  if ultima[autor] and now-ultima[autor]<.2 then return {erro="Aguarde antes de rolar novamente."} end
  prepararJogador(alvo)
  local f=fichas[alvo]
  if carregandoFichas[alvo] then return {erro="A ficha ainda esta carregando. Tente novamente."} end
  if not f then return {erro="Ficha indisponível."} end
  local resultado,erro=Regras.teste(f,nome,math.random)
  if not resultado then return {erro=erro} end
  ultima[autor]=now
  if nome=="Iniciativa" then registrarIniciativa(alvo,f,resultado) end
  table.insert(f.rolagens,1,resultado)
  while #f.rolagens>10 do table.remove(f.rolagens) end
  enviarPara(alvo);agendarSalvar(alvo)
  return {resultado=resultado,rolagens=f.rolagens,id=alvo.UserId}
 end
 Players.PlayerRemoving:Connect(function(p) ultima[p]=nil end)
end

-- Itens e dados livres: edicao e resultados sempre validados pelo servidor.
do
 local ultima={}
 local function alvoAutorizado(autor,id)
  local alvo=autor
  if mestre(autor) then alvo=resolverAlvo(autor,id)
  elseif id and id~=autor.UserId then return nil end
  if not alvo or alvo:GetAttribute("NexoraPapel")~="Player" then return nil end
  prepararJogador(alvo);return alvo
 end
 combateControl.OnServerInvoke=function(autor,acao,data,id)
 if pasta:GetAttribute("NexoraTeleportando") then return {erro="Teleporte em andamento. Aguarde."} end
  local alvo=alvoAutorizado(autor,id)
  if not alvo or type(data)~="table" then return {erro="Ficha nao autorizada."} end
  local f=fichas[alvo];if carregandoFichas[alvo] then return {erro="A ficha esta carregando."} end;if not f then return {erro="Ficha indisponivel."} end
  if acao=="salvar" or acao=="adicionar" then
   local dano=Regras.limpo(data.dano,30)
   if dano and Regras.formula(dano,function(a) return a end)==nil then return {erro="Dano invalido. Use dados e bonus, como 2d6+3."} end
   for _,k in ipairs({"critico","valorCrit"}) do
    local v=data[k]
    if v~=nil and tostring(v):match("%S") then
     local n=tonumber(v)
     if not n or n~=n or n<1 or n~=math.floor(n) or n>(k=="critico" and 100 or 999) then return {erro="Critico e Valor de Critico devem ser inteiros positivos ou ficar vazios."} end
    end
   end
  end
  if acao=="barraDelta" then
   if type(data.id)~="string" or not ({[-5]=true,[-1]=true,[1]=true,[5]=true})[data.delta] then return {erro="Alteracao invalida."} end
   for _,b in ipairs(f.barras) do if b.id==data.id then
    b.atual=math.clamp(b.atual+data.delta,0,b.maximo)
    enviarPara(alvo);agendarSalvar(alvo);return {barras=Regras.copiar(f.barras)}
   end end
   return {erro="Barra inexistente."}
  end
  if acao=="habilidadeAdicionar" or acao=="habilidadeSalvar" or acao=="habilidadeApagar" then
   local idx;for i,h in ipairs(f.habilidades) do if h.id==data.id then idx=i;break end end
   if acao=="habilidadeApagar" then
    if not idx then return {erro="Habilidade inexistente."} end
    table.remove(f.habilidades,idx)
   else
    local nome=Regras.limpo(data.nome,48)
    if not nome then return {erro="Informe o nome da habilidade."} end
    local id
    if acao=="habilidadeAdicionar" then
     if #f.habilidades>=40 then return {erro="Limite de 40 habilidades."} end
     id="HAB_"..hs25:GenerateGUID(false)
    else
     if not idx then return {erro="Habilidade inexistente."} end
     id=f.habilidades[idx].id
    end
    local item=Regras.sanearHabilidades({{id=id,nome=nome,bio=data.bio}})[1]
    if idx and acao=="habilidadeSalvar" then f.habilidades[idx]=item else table.insert(f.habilidades,item) end
   end
   enviarPara(alvo);agendarSalvar(alvo);return {habilidades=Regras.copiar(f.habilidades)}
  end
  if acao=="ritualAdicionar" or acao=="ritualSalvar" then
   for _,campo in ipairs({"dano","danoDiscente","danoVerdadeiro"}) do
    local txt=data[campo]
    if txt~=nil and tostring(txt):match("%S") then
     local limpo=Regras.limpo(tostring(txt),30)
     if not limpo or Regras.formula(limpo,function(a) return a end)==nil then return {erro="Dano invalido. Use dados e bonus, como 2d6+3."} end
    end
   end
   local ridx
   for i,v in ipairs(f.rituais) do if v.id==data.id then ridx=i;break end end
   if acao=="ritualAdicionar" then
    if #f.rituais>=40 then return {erro="Limite de 40 rituais."} end
    local item=Regras.ritualItem(data);item.id="RIT_"..hs25:GenerateGUID(false);table.insert(f.rituais,item)
   else
    if not ridx then return {erro="Ritual inexistente."} end
    local item=Regras.ritualItem(data);item.id=f.rituais[ridx].id;f.rituais[ridx]=item
   end
   enviarPara(alvo);agendarSalvar(alvo);return {rituais=f.rituais}
  end
  if acao=="ritualApagar" then
   local ridx
   for i,v in ipairs(f.rituais) do if v.id==data.id then ridx=i;break end end
   if not ridx then return {erro="Ritual inexistente."} end
   table.remove(f.rituais,ridx)
   enviarPara(alvo);agendarSalvar(alvo);return {rituais=f.rituais}
  end
  local idx
  for i,v in ipairs(f.combate) do if v.id==data.id then idx=i;break end end
  if acao=="adicionar" then
   if #f.combate>=40 then return {erro="Limite de 40 itens."} end
   local item=Regras.combateItem(data);item.id="ITM_"..hs25:GenerateGUID(false);table.insert(f.combate,item)
  elseif acao=="salvar" then
   if not idx then return {erro="Item inexistente."} end
   local item=Regras.combateItem(data);item.id=f.combate[idx].id;f.combate[idx]=item
  elseif acao=="apagar" then
   if not idx then return {erro="Item inexistente."} end
   table.remove(f.combate,idx)
  else return {erro="Acao invalida."} end
  enviarPara(alvo);agendarSalvar(alvo);return {itens=f.combate}
 end
 rolarCombate.OnServerInvoke=function(autor,acao,data,id)
 if pasta:GetAttribute("NexoraTeleportando") then return {erro="Teleporte em andamento. Aguarde."} end
  local alvo=alvoAutorizado(autor,id)
  if not alvo then return {erro="Ficha nao autorizada."} end
  local now=os.clock()
  if ultima[autor] and now-ultima[autor]<.2 then return {erro="Aguarde antes de rolar novamente."} end
  local f=fichas[alvo];if carregandoFichas[alvo] then return {erro="A ficha esta carregando."} end;if not f then return {erro="Ficha indisponivel."} end;local res
  if acao=="item" then
   if type(data)~="string" then return {erro="Item invalido."} end
   local item
   for _,v in ipairs(f.combate) do if v.id==data then item=v;break end end
   if not item then return {erro="Item inexistente."} end
   res=Regras.rolarAtaque(f,item,math.random)
   if not res then return {erro="Preencha dano valido ou pericia."} end
   res.tipo="arma"
  elseif acao=="ritual" then
   if type(data)~="table" or type(data.id)~="string" then return {erro="Ritual invalido."} end
   local item
   for _,v in ipairs(f.rituais) do if v.id==data.id then item=v;break end end
   if not item then return {erro="Ritual inexistente."} end
   local campo=({dano="dano",discente="danoDiscente",verdadeiro="danoVerdadeiro"})[tostring(data.campo)]
   if not campo then return {erro="Dano invalido."} end
   local formula=item[campo]
   if not formula or formula=="" then return {erro="Preencha esse dano no ritual."} end
   local total,dados=Regras.formula(formula,math.random)
   if total==nil then return {erro="Dano invalido. Use dados e bonus, como 2d6+3."} end
   local rotulo=({dano="Dano",discente="Dano Discente",verdadeiro="Dano Verdadeiro"})[data.campo]
   res={tipo="ritual",nome=item.nome.." • "..rotulo,formula=formula,total=total,danoDados=dados}
  elseif acao=="dados" then
   if type(data)~="string" then return {erro="Dados invalidos."} end
   local txt=data:gsub("%s","")
   if txt:match("^%d+$") then txt="1d"..txt end
   local total,ds=Regras.formula(txt,math.random)
   if total==nil then return {erro="Use faces (ex.: 20) ou formula (ex.: 2d6+3)."} end
   res={tipo="dado",nome="Dados",formula=txt,total=total,dadoDados=ds}
  else return {erro="Acao invalida."} end
  ultima[autor]=now;res.instante=os.time()
  table.insert(f.rolagens,1,res);while #f.rolagens>10 do table.remove(f.rolagens) end
  enviarPara(alvo);agendarSalvar(alvo)
  return {resultado=res,rolagens=f.rolagens,id=alvo.UserId}
 end
 Players.PlayerRemoving:Connect(function(p) ultima[p]=nil end)
end

--==============================================================
-- INTENCAO
--==============================================================
-- O botao so LIGA a intencao. Quem manda o estado e o servidor.
eventoIntencao.OnServerEvent:Connect(function(p, querLigar, id)
 if pasta:GetAttribute("NexoraTeleportando") then return end
 local autor=p
 if mestre(p) then p=resolverAlvo(autor,id) end
 if not p or p:GetAttribute("NexoraPapel")~="Player" or carregandoFichas[p] then return end
 if not mestre(autor) and id and id~=autor.UserId then return end
	if not fichas[p] then fichas[p] = novaFicha() end
	local f = fichas[p]
	local ligar = (querLigar == true)

	if f.intencao == ligar then return end
	Regras.trocarPerfil(f,ligar)

	eventoAviso:FireAllClients(f.nome, f.elemento, ligar)
	enviarPara(p)
	agendarSalvar(p)
end)

task.spawn(function()
 local ok,err=pcall(carregamentoTurnos)
 if not ok then erroLeituraTurnos=true;warn("[Nexora] Falha ao carregar combates: "..tostring(err)) end
 turnosCarregando=false
 turnoAtualizado:FireAllClients(Regras.turnoSnapshot(estadoTurnos))
end)
print("[OrdemP] FichaServer V3.1 pronto (ficha + inimigos + combate + turnos)")

-- Aguarda as gravacoes pendentes no encerramento; os dados nao dependem
-- de task.spawn finalizar depois de o servidor fechar.
game:BindToClose(function()
 for p,f in pairs(fichas) do salvarFicha(p,f) end
 salvarTurnos()
 local limite=os.clock()+25
 while next(gravacoes) and os.clock()<limite do task.wait(0.1) end
 if next(gravacoes) then warn("[Nexora] Encerramento com gravacoes pendentes; confira API Services.") end
end)

-- Interface somente de servidor: nunca envie fichas em TeleportData.
local prepararTeleport=Instance.new("BindableFunction")
prepararTeleport.Name="NexoraPrepararTeleport"
prepararTeleport.OnInvoke=function(grupo)
 if not store then return false,"DataStore indisponivel." end
 local chaves={}
 for _,p in ipairs(grupo) do
  if not p.Parent then return false,"Um jogador saiu. Tente novamente." end
  local papel=p:GetAttribute("NexoraPapel")
  if papel~="Player" and papel~="Mestre" then return false,"Todos precisam escolher seu papel antes do teleporte." end
  if carregandoFichas[p] or erroLeituraFichas[p] then return false,"Ficha ainda carregando ou com erro: "..p.Name end
  if papel=="Player" then
   if not fichas[p] then return false,"Ficha indisponivel: "..p.Name end
   salvarFicha(p,fichas[p]);table.insert(chaves,chave(p))
  end
  local rk="papel_"..p.UserId;gravar(rk,papel);table.insert(chaves,rk)
 end
 salvarTurnos()
 for dono,b in pairs(bancosInimigos) do
  if b.carregando or b.erroLeitura then return false,"Banco de inimigos indisponivel." end
  salvarInimigos(tonumber(dono));table.insert(chaves,"inimigos_"..dono)
 end
 local limite=os.clock()+45
 while next(gravacoes) and os.clock()<limite do task.wait(.1) end
 if next(gravacoes) then return false,"Tempo limite ao salvar. Ninguem foi teleportado." end
 for _,k in ipairs(chaves) do
  if errosGravacao[k] then return false,"Falha ao salvar dados. Tente novamente." end
 end
 for _,p in ipairs(grupo) do p:SetAttribute("NexoraFichaSalvaTeleport",true) end
 return true
end
prepararTeleport.Parent=game:GetService("ServerScriptService")
]=]})
table.insert(pacote,{nome="TokenServer",classe="Script",destino="ServerScriptService",preservar=false,fonte=[=[
-- Nexora V3.1 - pacote completo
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
local LIMITE_TOTAL = 300      -- maximo de pecas no mapa
local LIMITE_JOGADOR = 80     -- maximo de pecas por jogador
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

local RESERVADAS={TODAS=true,Todos=true,["3DModelos"]=true,Modelos=true,Pistas=true}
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
local function podeMexer(p, m)
 if not p:GetAttribute("NexoraPapel") then return false end
 local ocupante = m:GetAttribute("SelecionadorId")
 if ocupante and ocupante ~= p.UserId then return false end
	if m:GetAttribute("Pista") == true then return ehMestre(p) end
	if ehMestre(p) then return true end
	local d = tonumber(m:GetAttribute("Dono"))
	if d == nil or d == 0 then return true end   -- token antigo, sem dono
	return d == p.UserId
end

selecionar.OnServerInvoke = function(p, m)
 if m == nil then liberar(p); return true end
 if typeof(m) ~= "Instance" or not m:IsA("Model") or m.Parent ~= pecasFolder then return false end
 if not podeMexer(p, m) then return false end
 if not ehMestre(p) and not m:GetAttribute("Revelado") and m:GetAttribute("Dono")~=p.UserId then return false end
 liberar(p)
 selecionados[p] = m
 m:SetAttribute("SelecionadorId", p.UserId); m:SetAttribute("SelecionadorNome", p.Name)
 return true
end
--==============================================================
-- CATALOGO DE IMAGENS
--==============================================================
local function normalizar(id)
	if type(id) ~= "string" and type(id) ~= "number" then return nil end
	local s = tostring(id):gsub("^%s+", ""):gsub("%s+$", "")
	-- aceita: 123456789, rbxassetid://123456789, link colado do site,
	-- "rbxassetid://123?x=1" e texto com espacos
	local num = string.match(s, "(%d%d%d%d%d+)")
	if not num then return nil end
	if #num < 5 or #num > 18 then return nil end
	return "rbxassetid://" .. num
end

-- Catalogo V2: definicoes independentes das pecas colocadas no mapa.
local function encontrarToken(p, id)
 if type(id)~="string" then return nil end
 for _,t in ipairs(boardDe(p).tokens) do if t.id==id then return t end end
end
local function validarToken(t)
 if type(t)~="table" then return nil,"Dados invalidos." end
 local nome=type(t.nome)=="string" and t.nome:match("^%s*(.-)%s*$") or ""
 if nome=="" or #nome>80 then return nil,"Informe um nome de ate 80 bytes." end
 local f1,c1=normalizar(t.frente1),normalizar(t.costas1)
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
 for _, v in ipairs(m:GetDescendants()) do
  if v:IsA("LuaSourceContainer") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored = true end
 end
end
local function limparPista(m)
 limparModelo(m)
 for _,o in ipairs(m:GetDescendants()) do
  if o:IsA("BasePart") then o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
  elseif o:IsA("Sound") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") then o:Destroy() end
 end
end
local function importar(p, id)
 local num = tonumber(tostring(id):match("(%d+)"))
 if not num then return false end
 local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
 if not ok then pecaAviso:FireClient(p, {erro="Nao foi possivel consultar o ID."}); return false end
 if info.AssetTypeId ~= Enum.AssetType.Model.Value then
  pecaAviso:FireClient(p,{erro="Para imagens, use Adicionar e cadastre as faces do token."});return false
 end
 local pasta = pastaObjetos()
 local nome = "ID_" .. tostring(num)
 if pasta:FindFirstChild(nome) then return true end
 local certo, pacote = pcall(function() return game:GetService("InsertService"):LoadAsset(num) end)
 if not certo then pecaAviso:FireClient(p, {erro="Model nao autorizado para importacao nesta experiencia."}); return false end
 pacote.Name = nome
 limparModelo(pacote)
 pacote:SetAttribute("AssetId", num)
 pacote.Parent = pasta
 print("[OrdemP] Model importado: " .. nome)
 return true
end
local function listaObjetos()
	local out = {}
	local pasta = pastaObjetos()
	if not pasta then return out end
	for _, c in ipairs(pasta:GetChildren()) do
		if c:IsA("Model") or c:IsA("BasePart") then
			table.insert(out, c.Name)
		end
	end
	table.sort(out)
	return out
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
	base.CanCollide = COLIDE
	base.CanQuery = false
	base.CanTouch = false
	base.Transparency = 1
	-- corpo sempre reto: nada de deitar
	local roll=m:GetAttribute("Invertido")==true and math.pi or 0
 corpo.CFrame = CFrame.new(fx, fy + (m:GetAttribute("Invertido")==true and -1 or 1)*(PE + corpo.Size.Y / 2), fz)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),roll)
 -- Inversao usa apoio no teto: disco colidente acima da imagem.
 -- Corpo e imagem descem a partir da face inferior do teto.
 base:SetAttribute("Invertido",m:GetAttribute("Invertido")==true)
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
	m:SetAttribute("Luz", luz == true)
	m:SetAttribute("Dono", tonumber(dono) or 0)
	m.Parent = pecasFolder

	aplicar(m)
	return m
end

local function criarPeca(p, tipo, valor, pos, w, h)
	if #pecasFolder:GetChildren() >= LIMITE_TOTAL then return nil end
	if contarDo(p) >= LIMITE_JOGADOR then return nil end
	local m = montar(tipo, valor, pos, w, h, false, false, p.UserId)
	mudou = true
	return m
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
pcall(function()
	store = DataStoreService:GetDataStore("OrdemP_Pecas_v2")
	temStore = store ~= nil
end)

local function serializarPecas()
	local lista = {}
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then
			local base = m:FindFirstChild("Base")
			if base then
				table.insert(lista, {
					t = m:GetAttribute("Tipo") or "img",
					v = m:GetAttribute("ImageId") or m:GetAttribute("TokenName") or "",
					x = base.Position.X,
					y = base.Position.Y + (m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2),
					z = base.Position.Z,
					w = tonumber(m:GetAttribute("W")) or PECA_W,
					h = tonumber(m:GetAttribute("H")) or PECA_H,
     profundidade=tonumber(m:GetAttribute("D")),
     token={id=m:GetAttribute("TokenDefId"),nome=m:GetAttribute("NomeToken"),frente1=m:GetAttribute("frente1"),costas1=m:GetAttribute("costas1"),frente2=m:GetAttribute("frente2"),costas2=m:GetAttribute("costas2")},
     aparencia=m:GetAttribute("Aparencia") or 1,invertido=m:GetAttribute("Invertido")==true,
     rotacaoInicial=m:GetAttribute("RotacaoInicial") or m:GetAttribute("RotacaoY") or 0,
     rotacao=tonumber(m:GetAttribute("RotacaoY")) or 0,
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

local ultimoSalve = 0
local function salvar(agora)
	if not temStore then return end
	if not agora and not mudou then return end
	if not agora and os.clock() - ultimoSalve < 3 then return end
	mudou = false
	ultimoSalve = os.clock()

	pcall(function()
		store:SetAsync("tabuleiro", { v = 2, pecas = serializarPecas() })
  local catalogo={};for _,m in ipairs(pastaPistas():GetChildren()) do
   local id=tonumber(m:GetAttribute("AssetId"));if id then table.insert(catalogo,{nome=m.Name,id=id}) end
  end
  store:SetAsync("catalogoPistas",catalogo)
	end)
	pcall(function()
		store:SetAsync("boards", boards)
	end)
	pcall(function()
		store:SetAsync("papeis", papeis)
	end)
end

local function carregar()
	if not temStore then
		print("[OrdemP] TokenServer: DataStore desligado (nao vai salvar)")
		return
	end

	-- Restaura as fontes antes das pecas para os clientes nao perderem a geometria.
 local okcat,cat=pcall(function() return store:GetAsync("catalogoPistas") end)
 if okcat and type(cat)=="table" then
  for i,v in ipairs(cat) do
   if i>300 then break end
   if type(v)=="table" and type(v.nome)=="string" and #v.nome<=48 and tonumber(v.id) and not pastaPistas():FindFirstChild(v.nome) then
    local ok,model=pcall(function() return game:GetService("InsertService"):LoadAsset(tonumber(v.id)) end)
    if ok and model then
     limparPista(model)
     model.Name=v.nome;model:SetAttribute("AssetId",tonumber(v.id));model:SetAttribute("Pista",true);model.Parent=pastaPistas()
    else warn("[Nexora] Pista nao pode ser recarregada: "..v.nome) end
   end
  end
 end
 local ok, dados = pcall(function() return store:GetAsync("tabuleiro") end)
	if ok and type(dados) == "table" and type(dados.pecas) == "table" then
		for _, it in ipairs(dados.pecas) do
			local pos = Vector3.new(tonumber(it.x) or 0, tonumber(it.y) or 0, tonumber(it.z) or 0)
			local tipo = (it.t == "obj") and "obj" or "img"
			local w = tonumber(it.w) or PECA_W
			local h = tonumber(it.h) or PECA_H
			local m=montar(tipo, it.v or "", pos, w, h, it.r == true, it.l == true, tonumber(it.d) or 0)
   if it.profundidade then m:SetAttribute("D",tonumber(it.profundidade)) end
   m:SetAttribute("Invertido",it.invertido==true)
   if it.invertido==true then local base=m:FindFirstChild("Base");base.CFrame=CFrame.new(pos.X,pos.Y-BASE_ALT/2,pos.Z)*CFrame.Angles(0,0,math.pi/2) end
   m:SetAttribute("RotacaoY",(tonumber(it.rotacao) or 0)%360)
   m:SetAttribute("RotacaoInicial",(tonumber(it.rotacaoInicial) or tonumber(it.rotacao) or 0)%360)
   if it.pista==true then m:SetAttribute("Pista",true);m:SetAttribute("PistaId",it.pistaId);m:SetAttribute("Revelado",true) end
   if tipo=="img" then
    local t=type(it.token)=="table" and validarToken(it.token) or nil
    if t then t.id=it.token.id;atributosToken(m,t)
    else atributosToken(m,{nome="Token antigo",frente1=it.v,costas1=it.v}) end
    if it.aparencia==2 and m:GetAttribute("frente2") and m:GetAttribute("costas2") then m:SetAttribute("Aparencia",2) end
   end
   aplicar(m)
		end
	end

	local okp, pp = pcall(function() return store:GetAsync("papeis") end)
	if okp and type(pp) == "table" then
		for k, v in pairs(pp) do
			if type(k) == "string" and (v == "Mestre" or v == "Player") then
				papeis[k] = v
			end
		end
	end

	local ok2, bd = pcall(function() return store:GetAsync("boards") end)
	if ok2 and type(bd) == "table" then
		for k, v in pairs(bd) do
			if type(v) == "table" and type(k) == "string" then
				boards[k] = {
					extras = (type(v.extras) == "table") and v.extras or {},
     tokens = {},
					pastas = (type(v.pastas) == "table") and v.pastas or {},
     cores=type(v.cores)=="table" and v.cores or {},pistas=type(v.pistas)=="table" and v.pistas or {},
					mapa = (type(v.mapa) == "table") and v.mapa or {},
				}
    for _,t in ipairs(type(v.tokens)=="table" and v.tokens or {}) do
     local clean=validarToken(t)
     if clean and type(t.id)=="string" and #boards[k].tokens<400 then clean.id=t.id;table.insert(boards[k].tokens,clean) end
    end
   end
  end
 end

 mudou = false
end

--==============================================================
-- DADOS PARA O CLIENTE
--==============================================================
local function dadosDe(p)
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
	}
end

local function avisar(p)
	if p and p.Parent then
		pcall(function() pecaAviso:FireClient(p, dadosDe(p)) end)
	end
end

-- Grade de superficies: valida destino em sua propria altura/andar.
local function novoGrid(excluir,cliente)
 local grid={celulas={},contador=0,excluir=excluir,passo=0.5,altura=2.5,margem=0.03}
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude
 rp.RespectCanCollide=true;rp.IgnoreWater=true
 local op=OverlapParams.new();op.FilterType=Enum.RaycastFilterType.Exclude;op.RespectCanCollide=true
 local probe=Instance.new("Part")
 probe.Name=cliente and "NexoraGridProbeLocal" or "NexoraGridProbeServer";probe.Anchored=true;probe.CanCollide=false
 probe.CanTouch=false;probe.CanQuery=false;probe.Transparency=1
 probe.Parent=workspace
 grid.probe=probe
 function grid:params()
  local list=self.excluir();table.insert(list,self.probe)
  rp.FilterDescendantsInstances=list;op.FilterDescendantsInstances=list
  return rp,op
 end
 function grid:chave(p)
  return math.floor(p.X/self.passo)..":"..math.floor(p.Z/self.passo)..":"..math.floor(p.Y/0.5)
 end
 function grid:anotar(p,valido)
  self.contador=self.contador+1
  -- Limita memoria; reconsulta os pontos em cada uso para mapas dinamicos.
  if self.contador>2048 then self.celulas={};self.contador=0 end
  self.celulas[self:chave(p)]={p=p,valido=valido,t=os.clock()}
 end
 function grid:piso(x,z,y)
  local params,over=self:params()
  local footprint=Vector3.new(.6,.12,.6)
  -- Nunca inicia a busca dentro do degrau: levanta o volume ate estar livre.
  -- O cast descendente do pe encontra o TOPO, nao o piso sob a escada.
  for i=0,20 do
   local lifted=y+.08+i*(self.altura/20)
   self.probe.Shape=Enum.PartType.Cylinder
   self.probe.Size=Vector3.new(.12,.6,.6)
   self.probe.CFrame=CFrame.new(x,lifted+.06,z)*CFrame.Angles(0,0,math.pi/2)
   local occupied=false
   for _,part in ipairs(workspace:GetPartsInPart(self.probe,over)) do
    if part.CanCollide then occupied=true;break end
   end
   if not occupied then
    local hit=workspace:Blockcast(CFrame.new(x,lifted+.06,z),footprint,Vector3.new(0,-(lifted-y+self.altura+.25),0),params)
    if hit and hit.Normal.Y>=.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then
     local supportY=lifted-hit.Distance
     return Vector3.new(x,supportY,z)
    end
    -- Cast iniciado fora do volume tambem funciona em lajes finas.
    -- Se nao houver apoio, nao troca silenciosamente para outro andar.
    if i==20 then return nil end
   end
  end
  return nil
 end
 -- Busca a face INFERIOR: apoio no teto, nunca a face de cima da laje.
 function grid:teto(x,z,y,alcance)
  local params=self:params()
  local start=Vector3.new(x,y-(alcance and .12 or self.altura+.08),z)
  local distance=alcance or (self.altura*2+.5)
  local hit=workspace:Raycast(start,Vector3.new(0,distance+.12,0),params)
  if hit and hit.Normal.Y<=-.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then return hit.Position end
  return nil
 end
 function grid:livre(m,pe,w,h,d)
  if cliente then return true end
  local _,overlap=self:params()
  local obj=m:GetAttribute("Tipo")=="obj"
  w=w or tonumber(m:GetAttribute("W")) or 2.6
  h=h or tonumber(m:GetAttribute("H")) or 3.8
  d=d or tonumber(m:GetAttribute("D")) or w
  local sinal=m:GetAttribute("Invertido")==true and -1 or 1
  local center=pe+Vector3.new(0,sinal*(obj and h/2 or 0.06),0)
  self.probe.Shape=obj and Enum.PartType.Block or Enum.PartType.Cylinder
  self.probe.Size=obj and Vector3.new(w,math.max(.1,h),d) or Vector3.new(.12,.6,.6)
  self.probe.CFrame=CFrame.new(center)*(obj and CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0) or CFrame.Angles(0,0,math.pi/2))
  for _,part in ipairs(workspace:GetPartsInPart(self.probe,overlap)) do
   if part.CanCollide then return false end
  end
  -- Terrain nao e retornado por GetPartsInPart. Volume de teste em seis direcoes.
  local params=self:params()
  local size=obj and Vector3.new(w,math.max(.1,h),d) or Vector3.new(.6,.12,.6)
  for _,v in ipairs({Vector3.new(size.X/2,0,0),Vector3.new(-size.X/2,0,0),Vector3.new(0,size.Y/2,0),Vector3.new(0,-size.Y/2,0),Vector3.new(0,0,size.Z/2),Vector3.new(0,0,-size.Z/2)}) do
   local hit=workspace:Raycast(center,v,params)
   if hit and hit.Instance==workspace.Terrain then return false end
  end
  return true
 end
 function grid:destino(m,p,camada,w,h,d)
  local invertido=m:GetAttribute("Invertido")==true
  local floor
  if invertido then floor=self:teto(p.X,p.Z,camada or p.Y) else floor=self:piso(p.X,p.Z,camada or p.Y) end
  if not floor then self:anotar(p,false);return nil end
  -- Um unico cast do volume inteiro apoia todas as bordas do disco,
  -- inclusive entre dois degraus. Nao media os raios de pisos diferentes.
  local dest=Vector3.new(p.X,floor.Y+(invertido and -self.margem or self.margem),p.Z)
  local valid=self:livre(m,dest,w,h,d)
  self:anotar(dest,valid)
  if valid then return dest end
  return nil
 end
 function grid:plano(cam,x,y,altura,depthRef)
  local ray=cam:ViewportPointToRay(x,y)
  local den=ray.Direction.Y
  local depth=depthRef or math.max(2,math.abs(cam.CFrame.Position.Y-altura)*2)
  local finite=ray.Origin+ray.Direction*depth
  if math.abs(den)>.08 then
   local t=(altura-ray.Origin.Y)/den
   if t>0 and t<math.huge then
    local ground=ray.Origin+ray.Direction*t
    local blend=math.clamp((math.abs(den)-.08)/.17,0,1)
    return finite*(1-blend)+ground*blend
   end
  end
  -- Horizonte usa profundidade do token, sem teto fixo de 200 studs.
  return finite
 end
 function grid:superficieCursor(cam,x,y,invertido)
  local ray=cam:ViewportPointToRay(x,y)
  local params=self:params()
  local now=os.clock()
  if not self.mapReach or now-(self.boundsTime or 0)>.5 then
   local extent=1024
   for _,part in ipairs(workspace:GetDescendants()) do
    if part:IsA("BasePart") then extent=math.max(extent,part.Position.Magnitude+part.Size.Magnitude) end
   end
   self.mapReach=extent;self.boundsTime=now
  end
  local reach=cam.CFrame.Position.Magnitude+self.mapReach+1024
  local travelled=0;local start=ray.Origin
  -- Extensao dinamica ao tamanho do mapa; trechos <=12000 por limite da API.
  while travelled<reach do
   local length=math.min(12000,reach-travelled)
   local hit=workspace:Raycast(start,ray.Direction*length,params)
   if hit then
    travelled=travelled+(hit.Position-start).Magnitude+.03
    if (invertido and hit.Normal.Y<=-.55 or not invertido and hit.Normal.Y>=.55) and hit.Instance:GetAttribute("NexoraPiso")~=false then return hit.Position end
    start=hit.Position+ray.Direction*.03
   else
    travelled=travelled+length;start=start+ray.Direction*length
   end
  end
  return nil
 end
 function grid:segmento(m,a,b)
  local size=m:GetAttribute("Tipo")=="obj" and Vector3.new(tonumber(m:GetAttribute("W")) or 2.6,tonumber(m:GetAttribute("H")) or 3.8,tonumber(m:GetAttribute("D")) or 2.6) or Vector3.new(.6,.12,.6)
  if math.max(size.X,size.Y,size.Z)>512 then return false end
  local params=self:params()
  local delta=b-a;local length=delta.Magnitude
  if length<.001 then return true end
  local unit=delta.Unit;local walked=0;local checks=0
  while walked<length do
   checks=checks+1
   if checks>16 then return false end -- percurso extenso usa fallback, nao limita destino
   local piece=math.min(512,length-walked)
   local center=a+unit*walked+Vector3.new(0,(m:GetAttribute("Invertido")==true and -1 or 1)*size.Y/2,0)
   local cf=CFrame.new(center)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)
   if workspace:Blockcast(cf,size,unit*piece,params) then return false end
   walked=walked+piece
  end
  return true
 end
 return grid
end


local grid=novoGrid(function()
 local list={pecasFolder,pastaObjetos(),pastaPistas()}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(list,p.Character) end end
 return list
end,false)
local function cabe(m,w,h)
 local base=m:FindFirstChild("Base");if not base then return false end
 local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
 local oldW=tonumber(m:GetAttribute("W")) or 2.6
 local d=(tonumber(m:GetAttribute("D")) or oldW)*((w or oldW)/oldW)
 return grid:livre(m,pe,w,h,d)
end
local function spawnSeguro(p,tipo,valor,pos,w,h,profundidade)
 local m=criarPeca(p,tipo,valor,pos,w,h)
 if not m then return nil end
 if profundidade then m:SetAttribute("D",profundidade) end
 local dest=grid:destino(m,pos,pos.Y)
 if not dest then
  m:Destroy();pecaAviso:FireClient(p,{erro="Sem piso ou espaco valido na grade neste ponto."});return nil
 end
 local base=m:FindFirstChild("Base")
 base.CFrame=CFrame.new(dest.X,dest.Y+BASE_ALT/2,dest.Z)*CFrame.Angles(0,0,math.pi/2)
 aplicar(m);return m
end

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
		if not pasta:FindFirstChild(nome) then return end
  if not pasta:FindFirstChild(nome):IsA("BasePart") and not pasta:FindFirstChild(nome):FindFirstChildWhichIsA("BasePart",true) then return end
		local original=pasta:FindFirstChild(nome)
  local ok,cf,size=pcall(function() if original:IsA("BasePart") then return original.CFrame,original.Size end return original:GetBoundingBox() end)
  local m=spawnSeguro(p,"obj",nome,pos,ok and size.X or PECA_W,ok and size.Y or PECA_H,ok and size.Z or nil)
  if m and ok then m:SetAttribute("D",size.Z) end
		avisar(p)
		return
	end

end
local function solicitar(p,acao,a,pos,yaw)
 if not posicaoOk(pos) then return end
 if ehMestre(p) then colocar(p,acao,a,pos,yaw);return end
 local nome
 if acao=="spawn" then local t=encontrarToken(p,a);if not t then return end;nome=t.nome
 else
  if type(a)~="string" then return end
  local original=pastaObjetos():FindFirstChild(a);if not original then return end;nome=a
 end
 snapshotPedidos()
 local total,meus=0,0
 for _,r in pairs(pedidos) do total=total+1;if r.p==p then meus=meus+1 end end
 if total>=100 or meus>=5 then pecaAviso:FireClient(p,{erro="Aguarde a decisao dos pedidos anteriores."});return end
 local id=HttpService:GenerateGUID(false)
 ordemPedidos=ordemPedidos+1
 pedidos[id]={ordem=ordemPedidos,p=p,acao=acao,a=a,pos=pos,yaw=yaw,nome=nome,instante=os.clock()}
 pecaAviso:FireClient(p,{aviso="Pedido enviado ao Mestre: "..nome})
 atualizarPedidos()
 task.delay(120,function()
  local r=pedidos[id]
  if r then pedidos[id]=nil;if p.Parent then pecaAviso:FireClient(p,{aviso="Pedido expirou: "..nome}) end;atualizarPedidos() end
 end)
end
Players.PlayerRemoving:Connect(function(p)
 for id,r in pairs(pedidos) do if r.p==p then pedidos[id]=nil end end
 atualizarPedidos()
end)
Players.PlayerAdded:Connect(function(p)
 p:GetAttributeChangedSignal("NexoraPapel"):Connect(atualizarPedidos)
end)
--==============================================================
-- ACOES
--==============================================================
pecaControl.OnServerEvent:Connect(function(p, acao, a, b, c)
	if type(acao) ~= "string" then return end

	if acao == "papel" then
  if p:GetAttribute("NexoraPapelCarregando") or remotes:GetAttribute("NexoraTeleportando") then return end
  if p:GetAttribute("NexoraPapel") then avisar(p); return end
  if a~="Player" and a~="Mestre" then return end
		local novo = (a == "Mestre") and "Mestre" or "Player"
		papeis[chave(p)] = novo
  p:SetAttribute("NexoraPapel", novo)
		mudou = true
		-- grava na hora: se o jogador sair logo, o papel nao se perde
		pcall(function()
			if temStore then store:SetAsync("papeis", papeis) end
		end)
		avisar(p)
		print("[OrdemP] papel de " .. p.Name .. ": " .. novo)
		return
	end

	if not p:GetAttribute("NexoraPapel") then return end

 if acao=="addModel" then
  if type(a)~="table" or type(a.nome)~="string" then return end
  local nome=a.nome:match("^%s*(.-)%s*$")
  local num=tonumber(tostring(a.id or ""):match("(%d+)"))
  local function erro(txt) pecaAviso:FireClient(p,{erro=txt,modeloErro=true}) end
  if nome=="" or #nome>80 or not num then erro("Informe nome de ate 80 bytes e ID valido.");return end
  local pasta=pastaObjetos()
  if pasta:FindFirstChild(nome) then erro("Ja existe um modelo com esse nome.");return end
  local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
  if not ok or info.AssetTypeId~=Enum.AssetType.Model.Value then erro("O ID precisa ser de um Model Roblox.");return end
  local certo,pacote=pcall(function() return game:GetService("InsertService"):LoadAsset(num) end)
  if not certo or not pacote then erro("Modelo nao autorizado para importacao nesta experiencia.");return end
  limparModelo(pacote)
  if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();erro("Modelo sem partes 3D.");return end
  if pasta:FindFirstChild(nome) then pacote:Destroy();erro("Nome ja utilizado.");return end
  pacote.Name=nome;pacote:SetAttribute("AssetId",num);pacote.Parent=pasta
  local d=dadosDe(p);d.modeloOk=nome;pecaAviso:FireClient(p,d)
  for _,pl in ipairs(Players:GetPlayers()) do if pl~=p then avisar(pl) end end
  return
 end
 if acao=="addToken" then
  local t,erro=validarToken(a)
  if not t then pecaAviso:FireClient(p,{erro=erro,cadastroErro=true});return end
  local bd=boardDe(p)
  if #bd.tokens>=400 then pecaAviso:FireClient(p,{erro="Limite de 400 tokens no board.",cadastroErro=true});return end
  t.id="TOK_"..HttpService:GenerateGUID(false)
  table.insert(bd.tokens,t);mudou=true
  local d=dadosDe(p);d.cadastroOk=t.id;pecaAviso:FireClient(p,d);return
 end
 if acao=="deleteToken" then
  local bd=boardDe(p)
  local t=encontrarToken(p,a)
  if not t then return end
  -- Apenas o catalogo pessoal: copias colocadas no mapa ficam intactas.
  for i,v in ipairs(bd.tokens) do if v.id==t.id then table.remove(bd.tokens,i);break end end
  bd.mapa[t.id]=nil;mudou=true;avisar(p);return
 end
 if acao=="spawn" or acao=="spawnToken" then solicitar(p,acao,a,b,c);return end
 if acao=="decidirColocacao" then
  if not ehMestre(p) or type(a)~="string" or type(b)~="boolean" then return end
  snapshotPedidos();local r=pedidos[a];if not r then atualizarPedidos();return end
  pedidos[a]=nil;atualizarPedidos()
  if b then colocar(r.p,r.acao,r.a,r.pos,r.yaw)
  elseif r.p.Parent then pecaAviso:FireClient(r.p,{aviso="O Mestre recusou: "..r.nome}) end
  return
 end
 if acao=="limparMapa" then
  if not ehMestre(p) or a~=true then return end
  for pl in pairs(selecionados) do liberar(pl) end
  for _,m in ipairs(pecasFolder:GetChildren()) do if m:IsA("Model") then m:Destroy() end end
  pedidos={};atualizarPedidos();mudou=true;salvar(true)
  for _,pl in ipairs(Players:GetPlayers()) do avisar(pl) end
  return
 end
 if acao=="aparencia" or acao=="inverter" then
  local m=pecaDoCliente(p,a)
  if not m or m:GetAttribute("Tipo")~="img" or not podeMexer(p,m) or selecionados[p]~=m or m:GetAttribute("SelecionadorId")~=p.UserId then return end
  if acao=="aparencia" then
   if b~=1 and b~=2 then return end
   if b==2 and (not m:GetAttribute("frente2") or not m:GetAttribute("costas2")) then pecaAviso:FireClient(p,{erro="Este token nao possui aparencia 2."});return end
   m:SetAttribute("Aparencia",b)
  else
   local base=m:FindFirstChild("Base");if not base then return end
   local anterior=m:GetAttribute("Invertido")==true
   local anchor=base.Position+Vector3.new(0,anterior and BASE_ALT/2 or -BASE_ALT/2,0)
   local surface
   if anterior then
    local params=grid:params();local hit=workspace:Raycast(anchor-Vector3.new(0,.1,0),Vector3.new(0,-150,0),params)
    if hit and hit.Normal.Y>=.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then surface=hit.Position end
   else surface=grid:teto(anchor.X,anchor.Z,anchor.Y+0.1,150) end
   if not surface then pecaAviso:FireClient(p,{erro=anterior and "Nenhum piso abaixo para restaurar o token." or "Nenhum teto valido acima do token (ate 150 studs)."});return end
   local invertido=not anterior
   m:SetAttribute("Invertido",invertido)
   local dest=Vector3.new(surface.X,surface.Y+(invertido and -grid.margem or grid.margem),surface.Z)
   if not grid:livre(m,dest) then m:SetAttribute("Invertido",anterior);pecaAviso:FireClient(p,{erro="Sem espaco livre nesse apoio."});return end
   movimentacoes[p]=nil
   base.CFrame=CFrame.new(dest.X,dest.Y+(invertido and -BASE_ALT/2 or BASE_ALT/2),dest.Z)*CFrame.Angles(0,0,math.pi/2)
   aplicar(m)
  end
  mudou=true;return
 end

	if acao == "move" then
		local m = pecaDoCliente(p, a)
		local pos = posicaoOk(b)
		if not (m and pos) then return end
		if not podeMexer(p, m) then return end
		local base = m:FindFirstChild("Base")
		if not base then return end
		if m:GetAttribute("SelecionadorId") ~= p.UserId then return end
  -- Guarda o destino, nao descarta o percurso por credito/leash de rede.
  local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
  local dest=grid:destino(m,pos,pos.Y)
  if not dest then
   movimentacoes[p]=nil
   if not p:GetAttribute("NexoraGridAviso") or os.clock()-p:GetAttribute("NexoraGridAviso")>1 then
    p:SetAttribute("NexoraGridAviso",os.clock())
    pecaAviso:FireClient(p,{erro="Destino sem piso livre na grade."})
   end
   return
  end
  movimentacoes[p]={m=m,alvo=dest}

		return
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
   h=(tonumber(m:GetAttribute("H")) or h)*(w/old)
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
		m:SetAttribute("Revelado", b == true)
		aplicar(m)
		mudou = true
		return
	end

	if acao == "luz" then
		local m = pecaDoCliente(p, a)
		if not m then return end
		if not podeMexer(p, m) or m:GetAttribute("SelecionadorId")~=p.UserId then return end
		local novo = not (m:GetAttribute("Luz") == true)
		if b ~= nil then novo = (b == true) end
		m:SetAttribute("Luz", novo)
		mudou = true
		return
	end

	if acao == "remove" then
		local m = pecaDoCliente(p, a)
		if not m then return end
		if not podeMexer(p, m) then return end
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
   if not ehMestre(p) then return end
   for i,v in ipairs(bd.pistas) do if v.id==tostring(a or "") then table.remove(bd.pistas,i);break end end
   mudou=true;avisar(p);return
  end

  if acao == "addPista" then
   if not ehMestre(p) then pecaAviso:FireClient(p,{erro="Somente o Mestre adiciona pistas."});return end
   if type(a)~="table" then return end
   local nome=tostring(a.nome or ""):gsub("^%s+",""):gsub("%s+$","")
   local num=tonumber(tostring(a.id or ""):match("(%d+)"))
   local function erro(t) pecaAviso:FireClient(p,{erro=t,pistaErro=true}) end
   if nome=="" or #nome>48 or not num then erro("Informe nome de ate 48 caracteres e ID valido.");return end
   if #bd.pistas>=60 then erro("Limite de 60 pistas.");return end
   for _,v in ipairs(bd.pistas) do if v.nome==nome then erro("Ja existe uma pista com esse nome.");return end end
   local pasta=pastaPistas();if not pasta then erro("Pasta Pistas indisponivel.");return end
   if pasta:FindFirstChild(nome) then erro("Ja existe um modelo com esse nome.");return end
   local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(num) end)
   if not ok or info.AssetTypeId~=Enum.AssetType.Model.Value then erro("O ID precisa ser de um Model Roblox.");return end
   local certo,pacote=pcall(function() return game:GetService("InsertService"):LoadAsset(num) end)
   if not certo or not pacote then erro("Modelo nao autorizado para importacao nesta experiencia.");return end
   limparPista(pacote)
   if not ehMestre(p) or not p.Parent or pasta:FindFirstChild(nome) or #bd.pistas>=60 then pacote:Destroy();erro("Importacao cancelada: papel ou catalogo alterado.");return end
   local partes=0;for _,o in ipairs(pacote:GetDescendants()) do if o:IsA("BasePart") then partes=partes+1 end end
   if partes>1500 then pacote:Destroy();erro("Pista muito complexa: limite de 1500 partes.");return end
   if not pacote:FindFirstChildWhichIsA("BasePart",true) then pacote:Destroy();erro("Modelo sem partes 3D.");return end
   pacote.Name=nome;pacote:SetAttribute("AssetId",num);pacote:SetAttribute("Pista",true);pacote.Parent=pasta
   table.insert(bd.pistas,{id="PST_"..HttpService:GenerateGUID(false),nome=nome,modelo=nome})
   mudou=true
   local d=dadosDe(p);d.pistaOk=nome;pecaAviso:FireClient(p,d)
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
   if not original then return end
   local ok,cf,size=pcall(function() if original:IsA("BasePart") then return original.CFrame,original.Size end return original:GetBoundingBox() end)
   local m=spawnSeguro(p,"obj",pista.modelo,pos,ok and size.X or PECA_W,ok and size.Y or PECA_H,ok and size.Z or nil)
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
		local t = encontrarToken(p,a)
  local id = t and t.id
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
		avisar(p)
		return
	end
end)

getDados.OnServerInvoke = function(p)
	return dadosDe(p)
end

-- Caminho livre: movimento continuo. Caminho bloqueado: reposiciona no
-- destino VALIDADO, conforme solicitado; nunca dentro de uma parede/sem piso.
RunService.Heartbeat:Connect(function(dt)
 for p,estado in pairs(movimentacoes) do
  local m=estado.m
  if not p.Parent or not m or not m.Parent or m:GetAttribute("SelecionadorId")~=p.UserId or not podeMexer(p,m) then
   movimentacoes[p]=nil
  else
   local base=m:FindFirstChild("Base")
   local dest=grid:destino(m,estado.alvo,estado.alvo.Y)
   if not base or not dest then movimentacoes[p]=nil else
    local pe=base.Position+Vector3.new(0,m:GetAttribute("Invertido")==true and BASE_ALT/2 or -BASE_ALT/2,0)
    local delta=dest-pe
    if delta.Magnitude<.005 then movimentacoes[p]=nil else
     local step=delta.Magnitude
     local candidate=pe+delta.Unit*step
     local nextPos=grid:destino(m,candidate,candidate.Y)
     if not nextPos or not grid:segmento(m,pe,nextPos) then
      nextPos=dest -- Fallback intencional: ignora SOMENTE bloqueio do trajeto.
     end
     base.CFrame=CFrame.new(nextPos.X,nextPos.Y+(m:GetAttribute("Invertido")==true and -BASE_ALT/2 or BASE_ALT/2),nextPos.Z)*CFrame.Angles(0,0,math.pi/2)
     aplicar(m);mudou=true
     if (nextPos-dest).Magnitude<.005 then movimentacoes[p]=nil end
    end
   end
  end
 end
end)

--==============================================================
-- JOGADORES / SALVAMENTO AUTOMATICO
--==============================================================
Players.PlayerRemoving:Connect(function(p)
 liberar(p)
	salvar(true)
end)

game:BindToClose(function()
	salvar(true)
end)

task.spawn(function()
	while true do
		task.wait(8)
		salvar(false)
	end
end)

-- Restaura o papel salvo pelo servidor antes de permitir nova escolha.
local papelStore=DataStoreService:GetDataStore("OrdemFichas_v2")
local papeisIniciados={}
local function restaurarPapel(p)
 if papeisIniciados[p] then return end
 papeisIniciados[p]=true;p:SetAttribute("NexoraPapelCarregando",true)
 task.spawn(function()
  local ok,valor=pcall(function()
   local op=DataStoreGetOptions.new();op.UseCache=false
   return papelStore:GetAsync("papel_"..p.UserId,op)
  end)
  if not p.Parent then return end
  if not ok then
   warn("[Nexora] Falha ao restaurar papel: "..p.Name..". Nova escolha bloqueada para preservar a ficha.")
   p:SetAttribute("NexoraPapelErro",true);return
  end
  if valor~="Mestre" and valor~="Player" then valor=papeis[chave(p)] end
  if valor=="Mestre" or valor=="Player" then p:SetAttribute("NexoraPapel",valor) end
  p:SetAttribute("NexoraPapelCarregando",nil)
  avisar(p)
 end)
end
Players.PlayerAdded:Connect(restaurarPapel)
carregar()
for _,p in ipairs(Players:GetPlayers()) do restaurarPapel(p) end
Players.PlayerRemoving:Connect(function(p) papeisIniciados[p]=nil end)

remotes:SetAttribute("NexoraTokenVersao","2.9")
print("[OrdemP] TokenServer pronto (" .. #pecasFolder:GetChildren() .. " pecas no mapa)")
if not temStore then
	print("[OrdemP] TokenServer: ligue Enable Studio Access to API Services pra salvar")
end

local modelos=pastaObjetos()
local agendado=false
local function atualizarCatalogo()
 if agendado then return end
 agendado=true
 task.delay(0.4,function() agendado=false; for _,p in ipairs(Players:GetPlayers()) do avisar(p) end end)
end
modelos.ChildAdded:Connect(atualizarCatalogo)
modelos.ChildRemoved:Connect(atualizarCatalogo)
]=]})
table.insert(pacote,{nome="TeleportServer",classe="Script",destino="ServerScriptService",preservar=false,fonte=[=[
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
 warn("[Nexora] Instale FichaServer atualizado antes de TeleportServer.");return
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
]=]})
table.insert(pacote,{nome="CamGui",classe="LocalScript",destino="StarterPlayer/StarterPlayerScripts",preservar=false,fonte=[=[
-- Nexora V3.1 | LocalScript: CamGui em StarterPlayer > StarterPlayerScripts
-- Barra rapida pequena ao lado de Guide; board CAM com Balancar e Zoom.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local rem=RS:WaitForChild("NexoraCamRemotes",25)
if not rem then warn("[Nexora] CamGui: instale CamServer.");return end
local control=rem:WaitForChild("Control",10)
local stateEvent=rem:WaitForChild("Estado",10)
local frameEvent=rem:WaitForChild("Enquadramento",10)
if not control or not stateEvent or not frameEvent then warn("[Nexora] CamGui: canais de camera indisponiveis.");return end
local old=pg:FindFirstChild("NexoraCamGui");if old then old:Destroy() end
local function make(cl,props,parent)
 local o=Instance.new(cl);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local gui=make("ScreenGui",{Name="NexoraCamGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=470,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local C={bg=Color3.fromRGB(8,11,22),card=Color3.fromRGB(24,34,60),text=Color3.fromRGB(232,240,255),cyan=Color3.fromRGB(0,224,255)}
local function btn(parent,name,text,pos,size,fn,textSize)
 local o=make("TextButton",{Name=name,Text=text,Position=pos,Size=size,BackgroundColor3=C.card,TextColor3=C.text,TextSize=textSize or 13,Font=Enum.Font.GothamBold,BorderSizePixel=0},parent)
 make("UICorner",{CornerRadius=UDim.new(0,8)},o);o.Activated:Connect(fn);return o
end

--==============================================================
-- BOARD CAM (Mestre): Players / Livre / Seguir / Balancar / Zoom
--==============================================================
local board=make("Frame",{Name="BoardCam",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-78,0,210),Size=UDim2.fromOffset(248,312),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false},gui)
make("UICorner",{CornerRadius=UDim.new(0,10)},board)
make("UIStroke",{Color=C.cyan,Thickness=1.5},board)
make("TextLabel",{Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-52,0,24),Text="CAMERA",TextColor3=C.cyan,TextSize=16,Font=Enum.Font.GothamBold,BackgroundTransparency=1},board)
btn(board,"FecharCam","X",UDim2.new(1,-36,0,8),UDim2.fromOffset(26,26),function() board.Visible=false end)
local status=make("TextLabel",{Position=UDim2.fromOffset(12,246),Size=UDim2.new(1,-24,0,60),Text="",TextWrapped=true,TextColor3=C.text,TextSize=11,BackgroundTransparency=1},board)

--==============================================================
-- BARRA RAPIDA: pequena, ao lado do Guide (canto inferior esquerdo)
--==============================================================
local rapida=make("Frame",{Name="CamRapida",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,94,1,-14),Size=UDim2.fromOffset(244,32),BackgroundColor3=C.bg,BackgroundTransparency=0.06,BorderSizePixel=0,Visible=false},gui)
make("UICorner",{CornerRadius=UDim.new(0,10)},rapida)
make("UIStroke",{Color=C.cyan,Thickness=1,Transparency=.35},rapida)
local lblVel=make("TextLabel",{Position=UDim2.fromOffset(4,0),Size=UDim2.fromOffset(58,32),Text="V25 Z70",TextColor3=C.cyan,TextSize=10,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextWrapped=true},rapida)

--==============================================================
-- ESTADO
--==============================================================
local state={players=false,seguir=false,modo="normal"}
local saved=nil
local velocidade=25
local zoom=70
local balanco=0
local pos=Vector3.new()
local yaw,pitch,roll=0,0,0
local mouseLook=false
local keys={}
local touchMove={}
local lookTouch=nil
local touchLast=nil
local targetPose=nil
local targetFov=70
local lastSend=0
local bPlayers,bLivre,bSeguir,bBalanco,lblZoom,barra,barraFill,zMenos,zMais,bSair
local function mobile() return UIS.TouchEnabled==true and UIS.KeyboardEnabled~=true end
local function mestre() return p:GetAttribute("NexoraPapel")=="Mestre" end
local function controlador() return state.modo=="livre" or state.modo=="lider" end
local function velocidadeDelta(v) velocidade=math.clamp(velocidade+v,1,150) end
local function zoomDelta(v) zoom=math.clamp(zoom+v,1,150) end
local function balancoDefinir(v) balanco=math.clamp(math.floor((tonumber(v) or 0)+0.5),0,100) end
local function iniciar()
 local cam=workspace.CurrentCamera;if not cam or saved then return end
 saved={cam=cam,tipo=cam.CameraType,subject=cam.CameraSubject,cf=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView,mouse=UIS.MouseBehavior,icon=UIS.MouseIconEnabled}
 pos=cam.CFrame.Position
 pitch,yaw,roll=cam.CFrame:ToOrientation()
 roll=math.clamp(roll,-math.pi,math.pi)
 zoom=math.clamp(cam.FieldOfView,1,150)
 cam.CameraType=Enum.CameraType.Scriptable
 keys={};touchMove={};mouseLook=false
end
local function terminar()
 if not saved then return end
 local cam=workspace.CurrentCamera
 UIS.MouseBehavior=saved.mouse;UIS.MouseIconEnabled=saved.icon
 if cam then
  cam.CFrame=saved.cf;cam.Focus=saved.focus;cam.FieldOfView=saved.fov
  local subject=saved.subject
  if not subject or not subject.Parent then subject=p.Character and p.Character:FindFirstChildOfClass("Humanoid") end
  cam.CameraSubject=subject;cam.CameraType=saved.tipo
 end
 saved=nil;keys={};touchMove={};mouseLook=false;lookTouch=nil;touchLast=nil;targetPose=nil
end
local function aplicar(d)
 if type(d)~="table" or d.erro then if d and d.erro then status.Text=d.erro end;return end
 local anterior=state.modo
 state=d
 if state.modo=="normal" then terminar() elseif not saved then iniciar() end
 if state.modo=="seguir" then balanco=0 end
 if state.pose then targetPose=state.pose;targetFov=state.fov or 70 end
 if anterior=="seguir" and controlador() and workspace.CurrentCamera then
  pos=workspace.CurrentCamera.CFrame.Position;pitch,yaw,roll=workspace.CurrentCamera.CFrame:ToOrientation()
 end
 bPlayers.Text="Players: "..(state.players and "ON" or "OFF")
 bLivre.Text="Camera Livre: "..(controlador() and "ON" or "OFF")
 bSeguir.Text="Seguir Camera: "..(state.seguir and "ON" or "OFF")
 if not mestre() then board.Visible=false end
 status.Text=""
end
local function invoke(acao,v)
 local ok,d=pcall(function() return control:InvokeServer(acao,v) end)
 if ok then aplicar(d) else status.Text="Servidor de camera indisponivel.";warn("[Nexora] Camera: "..tostring(d)) end
end
bPlayers=btn(board,"CamPlayers","Players: OFF",UDim2.fromOffset(12,40),UDim2.new(1,-24,0,34),function() invoke("players",not state.players) end)
bLivre=btn(board,"CamLivre","Camera Livre: OFF",UDim2.fromOffset(12,80),UDim2.new(1,-24,0,34),function() invoke("livre") end)
bSeguir=btn(board,"CamSeguir","Seguir Camera: OFF",UDim2.fromOffset(12,120),UDim2.new(1,-24,0,34),function() invoke("seguir",not state.seguir) end)

-- Balancar: barra 0% a 100%
bBalanco=make("TextLabel",{Position=UDim2.fromOffset(12,158),Size=UDim2.new(1,-24,0,16),Text="Balancar 0%",TextColor3=C.cyan,TextSize=11,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},board)
barra=make("TextButton",{Name="BarraBalanco",Position=UDim2.fromOffset(12,176),Size=UDim2.new(1,-24,0,16),Text="",AutoButtonColor=false,BackgroundColor3=C.card,BorderSizePixel=0},board)
make("UICorner",{CornerRadius=UDim.new(0,8)},barra)
barraFill=make("Frame",{Name="Preenchimento",Position=UDim2.fromOffset(0,0),Size=UDim2.new(0,0,1,0),BackgroundColor3=C.cyan,BorderSizePixel=0},barra)
make("UICorner",{CornerRadius=UDim.new(0,8)},barraFill)
local arrastandoBarra=false
local function definirBarra(x)
 local largura=barra.AbsoluteSize.X
 if largura<=0 then return end
 balancoDefinir(((x-barra.AbsolutePosition.X)/largura)*100)
end
barra.InputBegan:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
  arrastandoBarra=true;definirBarra(input.Position.X)
 end
end)

-- Zoom (tambem no celular)
lblZoom=make("TextLabel",{Position=UDim2.fromOffset(12,198),Size=UDim2.new(1,-24,0,16),Text="Zoom 70",TextColor3=C.cyan,TextSize=11,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left},board)
zMenos=btn(board,"CamZoomMenos","-",UDim2.fromOffset(12,216),UDim2.fromOffset(34,24),function() zoomDelta(-1) end,15)
zMais=btn(board,"CamZoomMais","+",UDim2.fromOffset(52,216),UDim2.fromOffset(34,24),function() zoomDelta(1) end,15)

_G.Nexora_CamClique=function()
 if mestre() then invoke("dados");board.Visible=not board.Visible
 elseif p:GetAttribute("NexoraPapel")=="Player" and state.players and not state.seguir then invoke("livre") end
end

-- botoes rapidos ao lado do Guide
local bMenos=btn(rapida,"CamVelMenos","-",UDim2.fromOffset(64,0),UDim2.fromOffset(24,32),function() velocidadeDelta(-1) end,15)
local bMais=btn(rapida,"CamVelMais","+",UDim2.fromOffset(90,0),UDim2.fromOffset(24,32),function() velocidadeDelta(1) end,15)
local bQ=btn(rapida,"CamQ","Q",UDim2.fromOffset(118,0),UDim2.fromOffset(24,32),function() roll=math.clamp(roll-math.rad(15),-math.pi,math.pi) end,12)
local bE=btn(rapida,"CamE","E",UDim2.fromOffset(144,0),UDim2.fromOffset(24,32),function() roll=math.clamp(roll+math.rad(15),-math.pi,math.pi) end,12)
local bP=btn(rapida,"CamP","P",UDim2.fromOffset(170,0),UDim2.fromOffset(24,32),function() roll=0 end,12)
bSair=btn(rapida,"SairCamera","Sair",UDim2.fromOffset(198,0),UDim2.fromOffset(40,32),function() if state.modo=="lider" then invoke("seguir",false) elseif state.modo=="livre" then invoke("livre") end end,11)
for _,o in ipairs({bMenos,bMais,bQ,bE,bP,bSair}) do o.Visible=true end

local movePad=make("Frame",{Name="MoverCameraTouch",Position=UDim2.new(0,14,1,-186),Size=UDim2.fromOffset(184,132),BackgroundTransparency=1,Visible=false},gui)
for i,item in ipairs({{"W",60,0},{"A",0,44},{"S",60,44},{"D",120,44},{"Subir",0,88},{"Descer",92,88}}) do
 local o=btn(movePad,"CamMove_"..item[1],item[1],UDim2.fromOffset(item[2],item[3]),UDim2.fromOffset(i>4 and 88 or 56,40),function() end,12)
 o.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then touchMove[item[1]]=true end end)
 o.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then touchMove[item[1]]=nil end end)
end

local function layout()
 local cam=workspace.CurrentCamera;if not cam then return end
 local vp=cam.ViewportSize;local compact=vp.X<900 or vp.Y<620
 local lado=compact and 38 or 54;local marg=compact and 10 or 14;local topo=compact and 12 or 18
 board.Position=UDim2.new(1,-marg-lado-10,0,math.max(8,math.min(topo+3*(lado+10),vp.Y-330)))
 board.Size=UDim2.fromOffset(math.min(248,vp.X-lado-marg-24),312)
 rapida.Position=UDim2.new(0,14+72+8,1,-14)
 rapida.Size=UDim2.fromOffset(math.min(244,vp.X-104),32)
end
layout();if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
UIS.InputBegan:Connect(function(input,processed)
 if _G.Nexora_PistaAberta then return end
 if not controlador() or processed or UIS:GetFocusedTextBox() then return end
 if input.UserInputType==Enum.UserInputType.Keyboard then
  if input.KeyCode==Enum.KeyCode.Escape then if state.modo=="lider" then invoke("seguir",false) else invoke("livre") end;return end
  if input.KeyCode==Enum.KeyCode.P then roll=0;return end
  keys[input.KeyCode]=true
 elseif input.UserInputType==Enum.UserInputType.MouseButton2 then
  mouseLook=true;UIS.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition;UIS.MouseIconEnabled=false
 elseif input.UserInputType==Enum.UserInputType.Touch and mobile() then
  lookTouch=input;touchLast=input.Position
 end
end)
UIS.InputEnded:Connect(function(input)
 if input.KeyCode then keys[input.KeyCode]=nil end
 if input.UserInputType==Enum.UserInputType.MouseButton2 then mouseLook=false;if saved and not _G.Nexora_PistaAberta then UIS.MouseBehavior=saved.mouse;UIS.MouseIconEnabled=saved.icon end end
 if input==lookTouch then lookTouch=nil;touchLast=nil end
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then arrastandoBarra=false end
end)
UIS.InputChanged:Connect(function(input,processed)
 if _G.Nexora_PistaAberta then return end
 if arrastandoBarra and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then definirBarra(input.Position.X) end
 if not controlador() or UIS:GetFocusedTextBox() then return end
 if input.UserInputType==Enum.UserInputType.MouseWheel then
  local ctrl=UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
  if ctrl then zoomDelta(input.Position.Z) else velocidadeDelta(input.Position.Z) end
 elseif input.UserInputType==Enum.UserInputType.MouseMovement and mouseLook then
  yaw=yaw-input.Delta.X*.004;pitch=math.clamp(pitch-input.Delta.Y*.004,-math.rad(89),math.rad(89))
 elseif input==lookTouch and touchLast then
  local d=input.Position-touchLast;touchLast=input.Position
  yaw=yaw-d.X*.005;pitch=math.clamp(pitch-d.Y*.005,-math.rad(89),math.rad(89))
 end
end)
stateEvent.OnClientEvent:Connect(aplicar)
frameEvent.OnClientEvent:Connect(function(cf,fov)
 if state.modo=="seguir" and typeof(cf)=="CFrame" then targetPose=cf;targetFov=fov end
end)
Run:BindToRenderStep("NexoraCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
 local cam=workspace.CurrentCamera;if not cam then return end
 local livre=controlador()
 rapida.Visible=livre
 movePad.Visible=mobile() and livre
 lblVel.Text="V"..velocidade.." Z"..zoom
 bBalanco.Text="Balancar "..balanco.."%"
 lblZoom.Text="Zoom "..zoom
 barraFill.Size=UDim2.new(balanco/100,0,1,0)
 if state.modo=="normal" then return end
 cam.CameraType=Enum.CameraType.Scriptable
 local t=os.clock()
 local amp=balanco/100
 local rot=CFrame.Angles(math.noise(t*2.2,1.7,3.1)*math.rad(1.6)*amp,math.noise(2.9,t*1.9,1.3)*math.rad(1.6)*amp,math.noise(1.1,3.7,t*2.6)*math.rad(2.4)*amp)
 local jit=Vector3.new(math.noise(t*3.1,9.2,4.4),math.noise(4.4,t*2.7,9.1),math.noise(9.1,4.4,t*3.5))*(amp*0.25)
 if state.modo=="seguir" then
  if targetPose then cam.CFrame=targetPose;cam.FieldOfView=targetFov;cam.Focus=targetPose*CFrame.new(0,0,-20) end
  return
 end
 if _G.Nexora_PistaAberta then
  keys={};touchMove={};mouseLook=false;lookTouch=nil;touchLast=nil;arrastandoBarra=false
  return
 end
 local function down(k) return keys[Enum.KeyCode[k]] or touchMove[k] end
 if UIS:GetFocusedTextBox() then keys={} end
 local x=(down("D") and 1 or 0)-(down("A") and 1 or 0)
 local z=(down("S") and 1 or 0)-(down("W") and 1 or 0)
 local y=((down("Space") or touchMove.Subir) and 1 or 0)-((down("LeftShift") or down("RightShift") or touchMove.Descer) and 1 or 0)
 local giro=(down("E") and 1 or 0)-(down("Q") and 1 or 0)
 roll=math.clamp(roll+giro*math.rad(90)*dt,-math.pi,math.pi)
 local orientation=CFrame.fromOrientation(pitch,yaw,roll)
 local v=orientation:VectorToWorldSpace(Vector3.new(x,0,z))+Vector3.new(0,y,0)
 if v.Magnitude>1 then v=v.Unit end
 pos=pos+v*velocidade*math.min(dt,.1)
 local cf=CFrame.new(pos+jit)*orientation*rot
 cam.CFrame=cf;cam.FieldOfView=zoom;cam.Focus=cf*CFrame.new(0,0,-20)
 if state.modo=="lider" and os.clock()-lastSend>=1/25 then lastSend=os.clock();frameEvent:FireServer(cf,zoom) end
end)
p.CharacterAdded:Connect(function() if state.modo=="normal" then terminar() end end)
p:GetAttributeChangedSignal("NexoraPapel"):Connect(function() invoke("dados") end)
invoke("dados")
print("[Nexora] CamGui V3.1 pronto")

script.Destroying:Connect(function() terminar();Run:UnbindFromRenderStep("NexoraCamera");_G.Nexora_CamClique=nil end)
]=]})
table.insert(pacote,{nome="ClimaGui",classe="LocalScript",destino="StarterPlayer/StarterPlayerScripts",preservar=false,fonte=[=[
-- Nexora V3.1 - pacote completo
--[[
TIPO: LocalScript
ONDE: StarterPlayer > StarterPlayerScripts
NOME: ClimaGui
Escolha Player/Mestre, botoes Fic/Clima e entrada do Player.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
print("[ClimaGui] iniciando...")

local playerGui = player:WaitForChild("PlayerGui", 30)
if not playerGui then
	warn("[ClimaGui] PlayerGui nao carregou")
	return
end

-- celular = touch sem mouse OU tela baixa/estreita (varios aparelhos
-- reportam MouseEnabled = true e o layout saia em tamanho de PC)
local isMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
do
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	if (vp.Y > 0 and vp.Y < 620) or (vp.X > 0 and vp.X < 900) then
		isMobile = true
	end
end

--==============================================================
-- TELA DE ENTRADA: ScreenGui proprio, acima de qualquer painel
--==============================================================
local guiEntrada = playerGui:FindFirstChild("OrdemEntradaGui")
if not guiEntrada then
	guiEntrada = Instance.new("ScreenGui")
	guiEntrada.Name = "OrdemEntradaGui"
	guiEntrada.ResetOnSpawn = false
	guiEntrada.IgnoreGuiInset = true
	guiEntrada.DisplayOrder = 5000
	guiEntrada.ZIndexBehavior = Enum.ZIndexBehavior.Global
	guiEntrada.Parent = playerGui
end
guiEntrada.Enabled = true
for _, velho in ipairs(guiEntrada:GetChildren()) do
	if velho.Name == "TelaEntrada" or velho.Name == "Escolha" then
		velho:Destroy()
	end
end

local COR = {
	FUNDO    = Color3.fromRGB(10, 18, 34),
	PAINEL   = Color3.fromRGB(16, 30, 56),
	BRANCO   = Color3.fromRGB(240, 250, 255),
	CIANO    = Color3.fromRGB(130, 225, 255),
	AZUL     = Color3.fromRGB(70, 140, 240),
	VERMELHO = Color3.fromRGB(255, 70, 90),
	VERDE    = Color3.fromRGB(90, 240, 160),
	LARANJA  = Color3.fromRGB(255, 185, 105),
	LAVANDA  = Color3.fromRGB(160, 175, 255),
	CINZA    = Color3.fromRGB(190, 205, 225),
	APAGADO  = Color3.fromRGB(150, 172, 200),
}

local BTN  = isMobile and 38 or 54   -- mesmo tamanho do Fic e do Tkn
local MARG = isMobile and 10 or 14
local TOPO = isMobile and 12 or 18

local function criar(cls, props, pai)
	local obj = Instance.new(cls)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if pai then obj.Parent = pai end
	return obj
end

local function tween(obj, tempo, props)
	TweenService:Create(obj, TweenInfo.new(tempo or 0.2), props):Play()
end

--==============================================================
-- TELA
--==============================================================
local gui = playerGui:FindFirstChild("ClimaInterface")
if not gui then
	gui = criar("ScreenGui", {
		Name = "ClimaInterface",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 60,
		ZIndexBehavior = Enum.ZIndexBehavior.Global,
	}, playerGui)
end
gui.Enabled = true

--==============================================================
-- BOTAO "Clima"
--==============================================================
for _, velho in ipairs(gui:GetChildren()) do
	if velho.Name == "BotaoClima" or velho.Name == "BoardClima" or velho.Name == "Diagnostico"
		or velho.Name == "BotaoFic" or velho.Name == "BoardFic" or velho.Name == "TelaEntrada"
		or velho.Name == "BotaoTkn" then
		velho:Destroy()
	end
end

local btn = criar("TextButton", {
	Name = "BotaoClima",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -MARG, 0, TOPO),
	Size = UDim2.fromOffset(BTN, BTN),
	BackgroundColor3 = COR.PAINEL,
	BackgroundTransparency = 0.05,
	AutoButtonColor = false,
	Text = "Clima",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 11 or 12,
	Font = Enum.Font.GothamBold,
	ZIndex = 10,
	Visible = false, -- so aparece se o jogador escolher "Mestre"
}, gui)
criar("UICorner", { CornerRadius = UDim.new(1, 0) }, btn)
local bordaBtn = criar("UIStroke", { Color = COR.CIANO, Thickness = 2, Transparency = 0.2 }, btn)
TweenService:Create(bordaBtn, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Transparency = 0.6 }):Play()

--==============================================================
-- BOARD
--==============================================================
local largura = isMobile and 190 or 240
local board = criar("Frame", {
	Name = "BoardClima",
	-- celular: encostado no canto inferior direito e crescendo pra cima,
	-- assim nunca sai cortado embaixo nem cobre os botoes Clima/Fic/Tkn.
	AnchorPoint = isMobile and Vector2.new(1, 1) or Vector2.new(1, 0),
	Position = isMobile and UDim2.new(1, -8, 1, -8) or UDim2.new(1, -(MARG + BTN + 10), 0, TOPO),
	Size = UDim2.fromOffset(largura, 0),
	BackgroundColor3 = COR.FUNDO,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 20,
}, gui)
criar("UICorner", { CornerRadius = UDim.new(0, 12) }, board)
local bordaBoard = criar("UIStroke", { Color = COR.AZUL, Thickness = 1.4, Transparency = 0.3 }, board)

local conteudo = criar("Frame", {
	Name = "Conteudo",
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.new(1, -20, 0, 0),
	BackgroundTransparency = 1,
	ZIndex = 21,
}, board)
local layout = criar("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, conteudo)

criar("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 18),
	LayoutOrder = 1,
	Font = Enum.Font.GothamBold,
	Text = "CLIMA - transicao suave",
	TextColor3 = COR.CIANO,
	TextSize = isMobile and 11 or 12,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}, conteudo)

--==============================================================
-- LINHAS
--==============================================================
local linhas = {}

local function novaRow(nome, ordem, altura)
	local row = criar("TextButton", {
		Name = nome,
		Size = UDim2.new(1, 0, 0, altura or (isMobile and 30 or 34)),
		LayoutOrder = ordem,
		BackgroundColor3 = Color3.fromRGB(12, 20, 40),
		BackgroundTransparency = 0.25,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 22,
	}, conteudo)
	criar("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
	return row
end

local function linha(ordem, id, texto, cor)
	local row = novaRow("Item_" .. id, ordem, altura)
	local stroke = criar("UIStroke", { Color = cor, Thickness = 1, Transparency = 0.75 }, row)
	local dot = criar("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(7, 7),
		BackgroundColor3 = cor,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, row)
	criar("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	criar("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -32, 1, 0),
		Font = Enum.Font.Gotham,
		Text = texto,
		TextColor3 = COR.BRANCO,
		TextSize = isMobile and 12 or 14,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	linhas[id] = { row = row, stroke = stroke, dot = dot, cor = cor }
	return linhas[id]
end

linha(2, "Manha", "Manha  -  por do sol", COR.LARANJA)
linha(3, "Dia", "Dia", COR.CIANO)
linha(4, "Tarde", "Tarde", Color3.fromRGB(245, 200, 130))
linha(5, "Noite", "Noite", COR.LAVANDA)

criar("Frame", {
	Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 6,
	BackgroundColor3 = COR.AZUL, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 22,
}, conteudo)

-- nevoa
local nevoaRow = novaRow("Item_Nevoa", 7, isMobile and 30 or 36)
local nevoaStroke = criar("UIStroke", { Color = COR.CINZA, Thickness = 1, Transparency = 0.75 }, nevoaRow)
criar("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -80, 1, 0),
	Font = Enum.Font.Gotham,
	Text = "Nevoa branca",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 12 or 14,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23,
}, nevoaRow)
local nevoaSelo = criar("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(64, 20),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60),
	BackgroundTransparency = 0.2,
	Font = Enum.Font.GothamBold,
	Text = "ON",
	TextColor3 = COR.APAGADO,
	TextSize = 10,
	ZIndex = 24,
}, nevoaRow)
criar("UICorner", { CornerRadius = UDim.new(0, 6) }, nevoaSelo)

criar("Frame", {
	Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 8,
	BackgroundColor3 = COR.AZUL, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 22,
}, conteudo)

criar("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 18),
	LayoutOrder = 9,
	Font = Enum.Font.GothamBold,
	Text = "CENA",
	TextColor3 = COR.VERMELHO,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}, conteudo)

linha(10, "Sangue", "Ceu de Sangue", COR.VERMELHO)

criar("Frame", {
	Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 11,
	BackgroundColor3 = COR.AZUL, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 22,
}, conteudo)

-- Anacronismo: passagem temporal rapida (manha -> noite, sem nevoa).
local anacRow = novaRow("Item_Anacronismo", 12, isMobile and 40 or 46)
local anacStroke = criar("UIStroke", { Color = COR.CIANO, Thickness = 1, Transparency = 0.75 }, anacRow)
local anacDot = criar("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.fromOffset(7, 7),
	BackgroundColor3 = COR.CIANO,
	BackgroundTransparency = 0.7,
	BorderSizePixel = 0,
	ZIndex = 23,
}, anacRow)
criar("UICorner", { CornerRadius = UDim.new(1, 0) }, anacDot)
criar("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(24, 3),
	Size = UDim2.new(1, -100, 0, 15),
	Font = Enum.Font.Gotham,
	Text = "Anacronismo",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 12 or 14,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23,
}, anacRow)
criar("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(24, 17),
	Size = UDim2.new(1, -100, 0, 14),
	Font = Enum.Font.Gotham,
	Text = "passagem temporal rapida",
	TextColor3 = COR.APAGADO,
	TextSize = isMobile and 9 or 10,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23,
}, anacRow)
local anacSelo = criar("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(64, 20),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60),
	BackgroundTransparency = 0.2,
	Font = Enum.Font.GothamBold,
	Text = "OFF",
	TextColor3 = COR.APAGADO,
	TextSize = 10,
	ZIndex = 24,
}, anacRow)
criar("UICorner", { CornerRadius = UDim.new(0, 6) }, anacSelo)


local aberto = false -- estado do board do clima (usado tambem pela tela de entrada)


--==============================================================
-- LOG (so no Output, nao aparece mais na tela)
--==============================================================
local function log(msg)
	print("[ClimaGui] " .. msg)
end

--==============================================================
-- ESTADO
--==============================================================
local selecionado = "Dia"
local nevooLigada = true -- nevoa (Density 0.51) vem ligada em toda cena
local emSangue = false
local anacronismoAtivo = false
local remote = nil

local function destacar(id)
	for chave, l in pairs(linhas) do
		local ativo = (chave == id)
		l.stroke.Transparency = ativo and 0 or 0.75
		l.stroke.Thickness = ativo and 1.8 or 1
		l.row.BackgroundTransparency = ativo and 0 or 0.25
		l.dot.BackgroundTransparency = ativo and 0 or 0.7
		l.dot.Size = UDim2.fromOffset(ativo and 10 or 7, ativo and 10 or 7)
	end
end

local function atualizarNevoa()
	if emSangue then
		nevoaSelo.Text = "NA CENA"
		nevoaSelo.TextColor3 = COR.VERMELHO
		nevoaSelo.BackgroundColor3 = Color3.fromRGB(70, 16, 20)
		nevoaStroke.Color = COR.VERMELHO
		nevoaStroke.Transparency = 0.4
		return
	end
	if nevooLigada then
		nevoaSelo.Text = "ON"
		nevoaSelo.TextColor3 = COR.CIANO
		nevoaSelo.BackgroundColor3 = Color3.fromRGB(20, 60, 80)
		nevoaStroke.Color = COR.CINZA
		nevoaStroke.Transparency = 0.05
		nevoaRow.BackgroundTransparency = 0.05
	else
		nevoaSelo.Text = "OFF"
		nevoaSelo.TextColor3 = COR.APAGADO
		nevoaSelo.BackgroundColor3 = Color3.fromRGB(30, 40, 60)
		nevoaStroke.Color = COR.CINZA
		nevoaStroke.Transparency = 0.75
		nevoaRow.BackgroundTransparency = 0.25
	end
end

local function atualizarAnacronismo()
	if anacronismoAtivo then
		anacSelo.Text = "ON"
		anacSelo.TextColor3 = COR.CIANO
		anacSelo.BackgroundColor3 = Color3.fromRGB(20, 60, 80)
		anacStroke.Color = COR.CIANO
		anacStroke.Transparency = 0.1
		anacDot.BackgroundTransparency = 0
		anacRow.BackgroundTransparency = 0.05
	else
		anacSelo.Text = "OFF"
		anacSelo.TextColor3 = COR.APAGADO
		anacSelo.BackgroundColor3 = Color3.fromRGB(30, 40, 60)
		anacStroke.Color = COR.CIANO
		anacStroke.Transparency = 0.75
		anacDot.BackgroundTransparency = 0.7
		anacRow.BackgroundTransparency = 0.25
	end
end

--==============================================================
-- REMOTE
--==============================================================
local function conectar(r)
	remote = r
	log("remote OK: " .. r:GetFullName())
	r.OnClientEvent:Connect(function(estado)
		if type(estado) ~= "table" then return end
		if estado.clima then
			selecionado = estado.clima
			emSangue = (estado.clima == "Sangue")
			destacar(estado.clima)
		end
		if estado.nevoa ~= nil then nevooLigada = estado.nevoa end
		if estado.anacronismo ~= nil then anacronismoAtivo = (estado.anacronismo == true) end
		atualizarNevoa()
		atualizarAnacronismo()
		log("servidor: " .. tostring(estado.clima) .. " | nevoa=" .. tostring(estado.nevoa))
	end)
	pcall(function() r:FireServer("Estado") end)
end

task.spawn(function()
	for _ = 1, 60 do
		local pasta = ReplicatedStorage:FindFirstChild("ClimaRemotes")
		local r = pasta and pasta:FindFirstChild("MudarClima")
		if r and r:IsA("RemoteEvent") then
			conectar(r)
			return
		end
		task.wait(0.25)
	end
	log("ERRO: remote nao existe. O Script do servidor esta em ServerScriptService?")
end)

local function enviar(acao, valor)
	if not remote then
		log("sem remote: pedido descartado (" .. tostring(acao) .. ")")
		return
	end
	local ok, err = pcall(function() remote:FireServer(acao, valor) end)
	if ok then
		log("enviado: " .. tostring(acao))
	else
		log("falha ao enviar: " .. tostring(err))
	end
end

--==============================================================
-- CLIQUE
--==============================================================
local function escolher(id)
	selecionado = id
	emSangue = (id == "Sangue")
	destacar(id)
	atualizarNevoa()
	enviar(id)
end

for chave, l in pairs(linhas) do
	l.row.Activated:Connect(function() escolher(chave) end)
end

nevoaRow.Activated:Connect(function()
	if emSangue then return end
	nevooLigada = not nevooLigada
	atualizarNevoa()
	enviar("Nevoa", nevooLigada)
end)

anacRow.Activated:Connect(function()
	anacronismoAtivo = not anacronismoAtivo
	atualizarAnacronismo()
	enviar("Anacronismo", anacronismoAtivo)
	log("anacronismo " .. (anacronismoAtivo and "ON" or "OFF"))
end)

--==============================================================
-- ABRIR / FECHAR
--==============================================================
local botaoVisivel = true
local permissaoMestre = false -- so o Mestre pode ver/usar o Clima

local function altura()
	local h = layout.AbsoluteContentSize.Y + 20
	if h < 110 then h = 110 end
	return h
end

local function abrir()
	if _G.InventarioFechar then pcall(_G.InventarioFechar) end
	aberto = true
	board.Visible = true
	board.Size = UDim2.fromOffset(largura, 0)
	tween(board, 0.22, { Size = UDim2.fromOffset(largura, altura()) })
	tween(bordaBoard, 0.2, { Transparency = 0.1 })
	task.delay(0.28, function()
		if aberto then board.Size = UDim2.fromOffset(largura, altura()) end
	end)
end

local function fechar()
	aberto = false
	tween(board, 0.16, { Size = UDim2.fromOffset(largura, 0) })
	tween(bordaBoard, 0.2, { Transparency = 0.35 })
	task.delay(0.18, function() if not aberto then board.Visible = false end end)
end

btn.Activated:Connect(function()
	log("clique no botao Clima")
	if aberto then fechar() else abrir() end
end)

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	if aberto and board.Size.Y.Offset > 10 then
		board.Size = UDim2.fromOffset(largura, altura())
	end
end)

-- C: mostra / esconde o botao (se algum HUD antigo sumiu com ele)
UserInputService.InputBegan:Connect(function(input, processado)
	if processado then return end
	if input.KeyCode == Enum.KeyCode.C and not UserInputService:GetFocusedTextBox() then
		botaoVisivel = not botaoVisivel
		btn.Visible = botaoVisivel and permissaoMestre
		if not botaoVisivel and aberto then fechar() end
		log("botao Clima " .. (botaoVisivel and "visivel" or "escondido") .. " (tecla C)")
	end
end)

UserInputService.InputBegan:Connect(function(input, processado)
	if processado then return end
	if input.KeyCode == Enum.KeyCode.Escape then
		if aberto then fechar() end
		if _G.Ordem_FecharTudo then _G.Ordem_FecharTudo() end
	end
end)

_G.ClimaFechar = fechar

--==============================================================
-- BOTAO "Fic" (abre o card Ordem Paranormal 1)
--==============================================================
local btnFic = criar("TextButton", {
	Name = "BotaoFic",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -MARG, 0, TOPO + BTN + 10),
	Size = UDim2.fromOffset(BTN, BTN),
	BackgroundColor3 = COR.PAINEL,
	BackgroundTransparency = 0.05,
	AutoButtonColor = false,
	Text = "Fic",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 11 or 12,
	Font = Enum.Font.GothamBold,
	ZIndex = 10,
	Visible = false,
}, gui)
criar("UICorner", { CornerRadius = UDim.new(1, 0) }, btnFic)
local bordaFic = criar("UIStroke", { Color = COR.ROXO, Thickness = 2, Transparency = 0.2 }, btnFic)
TweenService:Create(bordaFic, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Transparency = 0.6 }):Play()

--==============================================================
-- TELA DE ENTRADA: Player ou Mestre
--==============================================================
local telaEntrada = criar("Frame", {
	Name = "TelaEntrada",
	Size = UDim2.fromScale(1, 1),
	Position = UDim2.fromScale(0, 0),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 0,
	BorderSizePixel = 0,
	ZIndex = 200,
}, guiEntrada)

local caixa = criar("Frame", {
	Name = "Escolha",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(isMobile and 262 or 420, isMobile and 184 or 210),
	BackgroundTransparency = 1,
	ZIndex = 201,
}, telaEntrada)

criar("TextLabel", {
	Name = "Subtitulo",
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0, 0),
	Size = UDim2.new(1, 0, 0, 34),
	Font = Enum.Font.GothamMedium,
	Text = "Selecione sua participação na mesa",
	TextColor3 = COR.BRANCO,
	TextSize = isMobile and 13 or 18,
	TextWrapped = true,
	ZIndex = 202,
}, caixa)

local function botaoEscolha(nome, texto, desloc, cor)
	local b = criar("TextButton", {
		Name = nome,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, desloc, 0, isMobile and 86 or 100),
		Size = UDim2.fromOffset(isMobile and 104 or 160, isMobile and 42 or 54),
		BackgroundColor3 = Color3.fromRGB(10, 18, 34),
		BackgroundTransparency = 0.05,
		AutoButtonColor = false,
		Text = texto,
		TextColor3 = COR.BRANCO,
		TextSize = isMobile and 14 or 17,
		Font = Enum.Font.GothamBold,
		ZIndex = 202,
	}, caixa)
	criar("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
	local st = criar("UIStroke", { Color = cor, Thickness = 2, Transparency = 0.15 }, b)
	TweenService:Create(st, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.55 }):Play()
	return b
end

local btnPlayer = botaoEscolha("BotaoPlayer", "Player", isMobile and -58 or -92, COR.CIANO)
local btnMestre = botaoEscolha("BotaoMestre", "Mestre", isMobile and 58 or 92, Color3.fromRGB(255, 90, 110))

local participacao = nil

local function esconderTelaEntrada()
	local alvo = telaEntrada
	local info = TweenInfo.new(0.45)
	TweenService:Create(alvo, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(caixa, info, { BackgroundTransparency = 1 }):Play()
	for _, obj in ipairs(caixa:GetDescendants()) do
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			TweenService:Create(obj, info, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		elseif obj:IsA("UIStroke") then
			TweenService:Create(obj, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(0.5, function()
		telaEntrada.Visible = false
  guiEntrada.Enabled = false
	end)
end

local function pedirElemento(cb)
	-- a tela preta continua na tela: quem escolhe o elemento aparece por cima
	if _G.Ordem_PedirElemento then
		_G.Ordem_PedirElemento(cb)
		return true
	end
	task.spawn(function()
		for _ = 1, 40 do
			if _G.Ordem_PedirElemento then
				_G.Ordem_PedirElemento(cb)
				return
			end
			task.wait(0.25)
		end
		log("aviso: FichaGui nao respondeu (tela do elemento nao abriu)")
		if cb then cb() end
	end)
	return true
end

local avisouServidor = false

local function mandarPapel(novo)
	if avisouServidor then return end
	task.spawn(function()
		local pasta = ReplicatedStorage:WaitForChild("OrdemRemotes", 30)
		local ctl = pasta and pasta:WaitForChild("PecaControl",30)
		if not ctl then
			log("aviso: PecaControl nao existe (TokenServer esta ligado?)")
			return
		end
		local ok=pcall(function() ctl:FireServer("papel", novo) end)
  avisouServidor=ok
		log("papel enviado ao servidor: " .. novo)
	end)
end

local function liberarInterface(mestre)
	if participacao then return end -- escolhe uma vez so
	participacao = mestre and "Mestre" or "Player"
	_G.Ordem_Papel = participacao

	btnFic.Visible = true
	permissaoMestre = mestre
	btn.Visible = mestre
	botaoVisivel = mestre

	if not mestre then
		fechar()
		btn.Visible = false
		botaoVisivel = false
	end

	mandarPapel(participacao)
	print("[ClimaGui] participacao escolhida: " .. participacao)

	-- libera os outros paineis (ficha) pra todos
	if _G.Ordem_FichaLiberar then
		task.spawn(_G.Ordem_FichaLiberar, mestre)
	else
		task.spawn(function()
			for _ = 1, 40 do
				if _G.Ordem_FichaLiberar then
					_G.Ordem_FichaLiberar(mestre)
					return
				end
				task.wait(0.25)
			end
			log("aviso: FichaGui nao respondeu (esta em StarterPlayerScripts?)")
		end)
	end

	if mestre then
		esconderTelaEntrada()
	else
  esconderTelaEntrada()
  task.delay(0.55,function() pedirElemento(function() end) end)
	end

	-- fecha apenas apos concluir escolha/elemento, sem temporizador cego
end

-- Escolha visivel em PC/celular a cada entrada. O servidor aplica as permissoes.
guiEntrada.Enabled=true
telaEntrada.Visible=true
btnFic.Activated:Connect(function()
	log("clique no botao Fic")
	-- SEMPRE alterna: abre se estiver fechada, fecha se estiver aberta
	local abrirFicha = function()
		local ok, erro = pcall(function() _G.Ordem_FichaAbrir() end)
		if ok then
			local estado = "?"
			if _G.Ordem_FichaAberta then
				local ok2, v = pcall(_G.Ordem_FichaAberta)
				if ok2 then estado = v and "ABERTA" or "FECHADA" end
			end
			log("ficha agora: " .. estado)
			return true
		end
		log("erro ao abrir a ficha: " .. tostring(erro))
		return false
	end

	if _G.Ordem_FichaAbrir then
		abrirFicha()
		return
	end

	task.spawn(function()
		for _ = 1, 40 do
			if _G.Ordem_FichaAbrir then
				abrirFicha()
				return
			end
			task.wait(0.25)
		end
		log("FichaGui nao respondeu (esta em StarterPlayerScripts?)")
	end)
end)

btnMestre.Activated:Connect(function() liberarInterface(true) end)
btnPlayer.Activated:Connect(function() liberarInterface(false) end)

destacar("Dia")
nevooLigada = true
atualizarNevoa()
atualizarAnacronismo()

log("interface pronta, procurando remote...")
print("[ClimaGui] interface pronta")
]=]})
table.insert(pacote,{nome="FichaGui",classe="LocalScript",destino="StarterPlayer/StarterPlayerScripts",preservar=false,fonte=[=[
-- Nexora V3.1 - pacote completo
--[[
TIPO: LocalScript
ONDE: StarterPlayer > StarterPlayerScripts
NOME: FichaGui
Ficha responsiva PC/mobile e lista de fichas do Mestre.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local mod=ReplicatedStorage:WaitForChild("FichaRegras",10)
if not mod or not mod:IsA("ModuleScript") then warn("[Nexora] Instale FichaRegras como ModuleScript em ReplicatedStorage.");return end
local okRegras,Regras=pcall(require,mod)
if not okRegras or type(Regras)~="table" or type(Regras.novosAtributos)~="function" then warn("[Nexora] FichaRegras invalido: "..tostring(Regras));return end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function log(txt)
	print("[OrdemP] FichaGui: " .. tostring(txt))
end

local COR = {
	fundo = Color3.fromRGB(8, 11, 22),
	painel = Color3.fromRGB(13, 19, 34),
	card = Color3.fromRGB(18, 26, 46),
	card2 = Color3.fromRGB(24, 34, 60),
	borda = Color3.fromRGB(42, 62, 104),
	ciano = Color3.fromRGB(0, 224, 255),
	roxo = Color3.fromRGB(148, 92, 255),
	branco = Color3.fromRGB(232, 240, 255),
	fraco = Color3.fromRGB(140, 160, 196),
	ruim = Color3.fromRGB(255, 84, 112),
	ok = Color3.fromRGB(60, 230, 150),
}

local CLASSES = { "Ocultista", "Combatente", "Especialista" }
local ELEMENTOS = { "Morte", "Sangue", "Conhecimento", "Energia" }
local CORES_ELEMENTO = {
	Morte = Color3.fromRGB(150, 150, 170),
	Sangue = Color3.fromRGB(220, 40, 70),
	Conhecimento = Color3.fromRGB(230, 200, 90),
	Energia = Color3.fromRGB(120, 60, 255),
}

local function criar(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	if pai then o.Parent = pai end
	return o
end

local function canto(raio, pai)
	return criar("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end

--==============================================================
-- ESPERA OS REMOTES
--==============================================================
local remotes = ReplicatedStorage:WaitForChild("OrdemRemotes", 25)
if not remotes then
	log("PAROU: pasta OrdemRemotes nao existe (ligue o FichaServer)")
	return
end

local testePericia=remotes:WaitForChild("TestePericia",15)
local mudarFicha = remotes:WaitForChild("MudarFicha", 15)
local pedirFicha = remotes:WaitForChild("PedirFicha", 15)
local fichaAtualizada = remotes:WaitForChild("FichaAtualizada", 15)
local intencaoRemote = remotes:WaitForChild("Intencao", 15)
local avisoIntencao = remotes:WaitForChild("AvisoIntencao", 15)
-- Canais novos: se o servidor estiver desatualizado a ficha continua
-- funcionando; somente combate/turno avisam que precisam de atualizacao.
local function opcional(nome,classe)
 local r=remotes:FindFirstChild(nome)
 if r and r:IsA(classe) then return r end
 return nil
end

if not (mudarFicha and mudarFicha:IsA("RemoteEvent") and pedirFicha and pedirFicha:IsA("RemoteFunction") and fichaAtualizada and fichaAtualizada:IsA("RemoteEvent")) then
	log("PAROU: MudarFicha / PedirFicha nao existem (FichaServer desligado?)")
	return
end

log("remotes encontrados")

--==============================================================
-- ESTADO
--==============================================================
local ficha = {
	nome = "",
	origem = "",
	classe = "",
	nex = 1,
	nivel = 1,
	elemento = "",
	intencao = false, efeito=true,barras=Regras.sanearBarras(nil),habilidades={},
	pericias = {},
 atributos=Regras.novosAtributos(),treinamento={},defesa={0,0,0},esquiva={0,0,0},resistencias="",deslocamento="",rolagens={},
	itens = {}, foto="",combate={},
	rituais = {},
	atk = 0,
	dano = "",
	inic = 0,
}
local aberto = false
local liberado = false
local souMestre = false
local alvoFicha = player.UserId
local mostrarLista = function() end
local listaVisivel = false
local vendoInimigo=false
local atualizarHistorico=function() end
local atualizarFoto=function() end
local abrirAbaInicial=function() end
local salvando = false
local carregou = false

--==============================================================
-- GUI
--==============================================================
local anterior=playerGui:FindFirstChild("NexoraFichaGui");if anterior then anterior:Destroy() end
local gui = criar("ScreenGui", {
	Name = "NexoraFichaGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 420,
})
gui.Parent = playerGui

local painel = criar("Frame", {
	Name = "Painel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1040, 480),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
canto(12, painel)
local bordaPainel = criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.3 }, painel)
local corPainelBase = COR.ciano
local corFundoBase = COR.fundo
criar("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14),
	PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 12) }, painel)

local escala = criar("UIScale", { Scale = 1 }, painel)

-- celular = tela baixa ou estreita (nao depende de TouchEnabled,
-- que falha em varios aparelhos). No celular o board fica menor e
-- os 5 quadrados vao para a ESQUERDA do board.
local compacto = false
local aplicarLayout = function() end
-- Um unico arranjo para Player/inimigo e para PC/celular.
-- Medidas em coordenadas da interface, descontando o UIPadding do painel.
local function medidasFicha()
 local w=math.max(360,painel.Size.X.Offset-28)
 local h=math.max(220,painel.Size.Y.Offset-24)
 local topo=compacto and 82 or 90
 local gap=compacto and 8 or 12
 local foto=compacto and math.floor(w*.16) or 180
 local hist=compacto and math.floor(w*.28) or 238
 local altura=h-topo-36
 local centro=w-foto-hist-2*gap
 return {w=w,h=h,topo=topo,gap=gap,foto=foto,hist=hist,
  centro=centro,xCentro=foto+gap,xHist=w-hist,altura=altura}
end

task.spawn(function()
	local cam = workspace.CurrentCamera
	while cam == nil do
		task.wait(0.2)
		cam = workspace.CurrentCamera
	end
	local function ajustar()
		local vp = cam.ViewportSize
		local w, h = vp.X, vp.Y
		compacto = (h < 620) or (w < 900)
  if compacto then
   local sc=math.min(1,w/424)
   escala.Scale=sc
   painel.AnchorPoint=Vector2.new(0,0)
   painel.Position=UDim2.fromOffset(0,0)
   painel.Size=UDim2.fromOffset(w/sc,h/sc)
  else
   escala.Scale=math.min(1,(w-120)/1040,(h-40)/480)
   painel.AnchorPoint=Vector2.new(0.5,0.5)
   painel.Position=UDim2.fromScale(0.5,0.5)
   painel.Size=UDim2.fromOffset(1040,480)
  end
		aplicarLayout();atualizarHistorico();atualizarFoto()
	end
	ajustar()
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
end)

-- cabecalho -----------------------------------------------------
criar("TextLabel", {
	Name = "Titulo",
	Size = UDim2.new(1, -30, 0, 22),
	BackgroundTransparency = 1,
	Text = "ORDEM PARANORMAL 1",
	TextColor3 = COR.ciano,
	TextSize = 15,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, painel)

local btnFechar = criar("TextButton", {
	Name = "X",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, -2),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = COR.card,
	Text = "X",
	TextColor3 = COR.branco,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, painel)
canto(6, btnFechar)

local linha = criar("Frame", {
	Name = "Linha",
	Position = UDim2.fromOffset(0, 26),
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = COR.borda,
	BackgroundTransparency = 0.5,
	BorderSizePixel = 0,
}, painel)

-- corpo ---------------------------------------------------------
local corpo = criar("ScrollingFrame", {
 CanvasSize=UDim2.fromOffset(0,300),
 ScrollBarThickness=3,
	Name = "Corpo",
	Position = UDim2.fromOffset(0, compacto and 82 or 34),
	Size = UDim2.new(1, 0, 1, compacto and -118 or -70),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, painel)

local function rotulo(y, texto, x, largura)
	return criar("TextLabel", {
		Position = UDim2.fromOffset(x or 0, y),
		Size = UDim2.new(largura or 1, largura and 0 or 0, 0, 12),
		BackgroundTransparency = 1,
		Text = string.upper(texto),
		TextColor3 = COR.fraco,
		TextSize = 9,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, corpo)
end

local function caixa(y, placeholder, x, largura)
	local t = criar("TextBox", {
		Position = UDim2.fromOffset(x or 0, y),
		Size = UDim2.new(largura or 1, 0, 0, 26),
		BackgroundColor3 = COR.painel,
		Text = "",
		PlaceholderText = placeholder or "",
		PlaceholderColor3 = COR.fraco,
		TextColor3 = COR.branco,
		TextSize = 11,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, corpo)
	canto(6, t)
	criar("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, t)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.25 }, t)
	return t
end

local function botao(pai, props)
	local b = criar("TextButton", props, pai)
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.BackgroundColor3 = props.BackgroundColor3 or COR.card
	b.TextColor3 = props.TextColor3 or COR.branco
	canto(6, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.35 }, b)
	return b
end

-- Foto da ficha: moldura preta 9:16 e campo de ID abaixo.
local fotoPainel=criar("Frame",{Name="FotoFicha",Position=UDim2.fromOffset(0,34),Size=UDim2.fromOffset(180,374),BackgroundTransparency=1,BorderSizePixel=0},painel)
local fotoNome=criar("TextLabel",{Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,0,0,22),Text="",TextWrapped=true,TextSize=12,TextColor3=COR.ciano,BackgroundTransparency=1},fotoPainel)
local fotoImagem=criar("ImageLabel",{Name="Retrato9x16",Position=UDim2.fromOffset(0,26),Size=UDim2.fromOffset(180,320),BackgroundColor3=Color3.new(0,0,0),Image="",ScaleType=Enum.ScaleType.Fit,BorderSizePixel=0},fotoPainel)
local campoFoto=criar("TextBox",{Name="IdFoto",Position=UDim2.fromOffset(0,350),Size=UDim2.new(1,0,0,28),Text="",PlaceholderText="ID da imagem",ClearTextOnFocus=false,TextSize=11,TextColor3=COR.branco,BackgroundColor3=COR.painel,BorderSizePixel=0},fotoPainel);canto(5,campoFoto)
atualizarFoto=function()
 fotoPainel.Visible=not listaVisivel
 local m=medidasFicha()
 local width=math.min(m.foto,math.max(36,(m.altura-64)*9/16))
 fotoPainel.Position=UDim2.fromOffset(0,m.topo)
 fotoPainel.Size=UDim2.fromOffset(m.foto,m.altura)
 fotoNome.Text=ficha.nome or ""
 fotoNome.Size=UDim2.new(1,0,0,26)
 fotoImagem.Position=UDim2.fromOffset(0,30)
 fotoImagem.Size=UDim2.fromOffset(width,width*16/9)
 campoFoto.Position=UDim2.fromOffset(0,34+width*16/9)
 campoFoto.Size=UDim2.new(1,0,0,26)
 fotoImagem.Image=Regras.foto(ficha.foto)
 if UIS:GetFocusedTextBox()~=campoFoto then campoFoto.Text=(ficha.foto or ""):gsub("^rbxassetid://","") end
end
campoFoto.FocusLost:Connect(function()
 ficha.foto=Regras.foto(campoFoto.Text);fotoImagem.Image=ficha.foto
 if alvoFicha then mudarFicha:FireServer("foto",ficha.foto,alvoFicha) end
end)

-- NOME / ORIGEM
rotulo(0, "Nome")
local campoNome = caixa(14, "nome do personagem")

rotulo(46, "Origem")
local campoOrigem = caixa(60, "origem / ocupacao")

-- CLASSE
rotulo(92, "Classe")
-- uma linha com grade: os 3 botoes dividem a largura e SEMPRE sobram
-- 6 pixels de respiro entre eles (antes eram 126 fixos e encostavam)
local linhaClasse = criar("Frame", {
	Name = "LinhaClasse",
	Position = UDim2.fromOffset(0, 104),
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, corpo)
criar("UIGridLayout", {
	CellSize = UDim2.new(1 / 3, -6, 0, 26),
	CellPadding = UDim2.new(0, 6, 0, 0),
	FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, linhaClasse)

local botoesClasse = {}
for i, nome in ipairs(CLASSES) do
	botoesClasse[nome] = botao(linhaClasse, {
		Name = "Classe_" .. nome,
		LayoutOrder = i,
		Size = UDim2.new(1 / 3, -6, 0, 26),
		Text = nome,
		TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = Enum.Font.GothamMedium,
	})
end

-- NEX / NIVEL
rotulo(138, "NEX (1-99)")
local btnNexMenos = botao(corpo, {
	Name = "NexMenos", Position = UDim2.fromOffset(0, 150), Size = UDim2.fromOffset(30, 26),
	Text = "-", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})
local lblNex = criar("TextLabel", {
	Name = "NexValor",
	Position = UDim2.fromOffset(32, 150),
	Size = UDim2.fromOffset(52, 26),
	BackgroundColor3 = COR.painel,
	Text = "1",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
}, corpo)
canto(6, lblNex)
local btnNexMais = botao(corpo, {
	Name = "NexMais", Position = UDim2.fromOffset(86, 150), Size = UDim2.fromOffset(30, 26),
	Text = "+", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})

rotulo(138, "Nivel (1-20)", 137, 0.6)
local btnNivMenos = botao(corpo, {
	Name = "NivMenos", Position = UDim2.fromOffset(137, 150), Size = UDim2.fromOffset(30, 26),
	Text = "-", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})
local lblNivel = criar("TextLabel", {
	Name = "NivValor",
	Position = UDim2.fromOffset(169, 150),
	Size = UDim2.fromOffset(52, 26),
	BackgroundColor3 = COR.painel,
	Text = "1",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	BorderSizePixel = 0,
}, corpo)
canto(6, lblNivel)
local btnNivMais = botao(corpo, {
	Name = "NivMais", Position = UDim2.fromOffset(223, 150), Size = UDim2.fromOffset(30, 26),
	Text = "+", TextSize = 16, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
})

-- ELEMENTO
rotulo(184, "Elemento")
local linhaElem = criar("Frame", {
	Name = "LinhaElemento",
	Position = UDim2.fromOffset(0, 196),
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, corpo)
criar("UIGridLayout", {
	CellSize = UDim2.new(0.25, -6, 0, 26),
	CellPadding = UDim2.new(0, 6, 0, 0),
	FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, linhaElem)

local botoesElemento = {}
for i, nome in ipairs(ELEMENTOS) do
	botoesElemento[nome] = botao(linhaElem, {
		Name = "Elem_" .. nome,
		LayoutOrder = i,
		Size = UDim2.new(0.25, -6, 0, 26),
		Text = nome,
		TextSize = 8,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = Enum.Font.GothamMedium,
	})
end

-- Efeito e independente da transformacao da ficha.
local btnEfeito=botao(corpo,{Name="EfeitoIntencao",Position=UDim2.fromOffset(0,230),Size=UDim2.new(1,0,0,24),Text="Efeito: ON",TextSize=11,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card})
-- INTENCAO
local btnIntencao = botao(corpo, {
	Name = "Intencao",
	Position = UDim2.fromOffset(0, 260),
	Size = UDim2.new(1, 0, 0, 34),
	Text = "INTENCAO: DESLIGADA",
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = COR.card,
})

local status = criar("TextLabel", {
	Name = "Status",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 12),
	BackgroundTransparency = 1,
	Text = "salva sozinho",
	TextColor3 = COR.fraco,
	TextSize = 9,
	Font = Enum.Font.Gotham,
}, painel)

-- aviso no topo da tela ------------------------------------------
local aviso = criar("Frame", {
	Name = "Aviso",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromOffset(320, 34),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 30,
}, gui)
canto(8, aviso)
local bordaAviso = criar("UIStroke", { Color = COR.roxo, Thickness = 1.5, Transparency = 1 }, aviso)
local textoAviso = criar("TextLabel", {
	Size = UDim2.new(1, -16, 1, 0),
	Position = UDim2.fromOffset(8, 0),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = COR.branco,
	TextSize = 11,
	Font = Enum.Font.GothamMedium,
	TextWrapped = true,
}, aviso)

local function mostrarAviso(txt)
	textoAviso.Text = txt
	aviso.Visible = true
	TweenService:Create(aviso, TweenInfo.new(0.2), { BackgroundTransparency = 0.1 }):Play()
	TweenService:Create(bordaAviso, TweenInfo.new(0.2), { Transparency = 0.15 }):Play()
	task.delay(3.5, function()
		TweenService:Create(aviso, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(bordaAviso, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		task.delay(0.45, function() aviso.Visible = false end)
	end)
end

--==============================================================
-- PINTURA
--==============================================================
local function pintarClasse()
	for nome, b in pairs(botoesClasse) do
		local ativo = (ficha.classe == nome)
		b.BackgroundColor3 = ativo and COR.ciano or COR.card
		b.TextColor3 = ativo and COR.fundo or COR.branco
	end
end

local function pintarElemento()
	for nome, b in pairs(botoesElemento) do
		local ativo = (ficha.elemento == nome)
		b.BackgroundColor3 = ativo and (CORES_ELEMENTO[nome] or COR.ciano) or COR.card
		b.TextColor3 = ativo and COR.branco or COR.fraco
	end
end

local function corDoElemento()
	return CORES_ELEMENTO[ficha.elemento] or COR.roxo
end


--==============================================================
-- EFEITOS DE TELA DA INTENCAO (so no seu cliente)
--  Morte ......... preto e branco
--  Sangue ........ vermelho, pulsando e a tela indo pra frente
--  Conhecimento .. dourado + letras/palavras/numeros aleatorios
--  Energia ....... roxo pulsando
--==============================================================
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local guiEfeito = playerGui:FindFirstChild("NexoraIntencaoGui")
if guiEfeito then guiEfeito:Destroy() end
guiEfeito = criar("ScreenGui", {
	Name = "NexoraIntencaoGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 300,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
guiEfeito.Parent = playerGui

local veu = criar("Frame", {
	Name = "Veu",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 1,
}, guiEfeito)

local cc = Lighting:FindFirstChild("NexoraIntencaoCor")
if cc then cc:Destroy() end
cc = criar("ColorCorrectionEffect", {
	Name = "NexoraIntencaoCor",
	Enabled = false,
}, Lighting)

local efeitoLigado = false
local efeitoElem = ""
local geracao = 0
local fovBase = nil
local textos = {}

local function limparTextos()
	for _, t in ipairs(textos) do
		if t and t.Parent then t:Destroy() end
	end
	textos = {}
end

local function pararEfeito()
	geracao = geracao + 1
	efeitoLigado = false
	efeitoElem = ""
	if cc then cc.Enabled = false end
	if veu then veu.BackgroundTransparency = 1 end
	limparTextos()
	local cam = workspace.CurrentCamera
	if cam and fovBase then cam.FieldOfView = fovBase end
	fovBase = nil
end

local function textoAleatorio()
	if math.random() < 0.45 then
		return tostring(math.random(1, 99))
	end
	local alfabeto = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	local n = math.random(1, 3)
	local out = ""
	for _ = 1, n do
		local i = math.random(1, #alfabeto)
		out = out .. alfabeto:sub(i, i)
	end
	return out
end

local function loopConhecimento(ger)
	while efeitoLigado and efeitoElem == "Conhecimento" and geracao == ger do
		for _ = 1, math.random(3, 5) do
			local lbl = criar("TextLabel", {
				Name = "Ruido",
				Size = UDim2.fromOffset(90, 26),
				Position = UDim2.fromScale(math.random(-5, 95) / 100, math.random(-3, 96) / 100),
				BackgroundTransparency = 1,
				Text = textoAleatorio(),
				TextColor3 = Color3.fromRGB(255, 226, 140),
				TextTransparency = 0.1,
				TextSize = math.random(12, 26),
				Font = Enum.Font.Code,
				Rotation = math.random(-25, 25),
				ZIndex = 2,
			}, guiEfeito)
			table.insert(textos, lbl)
			TweenService:Create(lbl, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
			task.delay(1, function()
				if lbl and lbl.Parent then lbl:Destroy() end
			end)
			if #textos > 70 then
				local velho = table.remove(textos, 1)
				if velho and velho.Parent then velho:Destroy() end
			end
		end
		task.wait(1)
	end
end

local function iniciarEfeito(elem)
	pararEfeito()
	efeitoElem = elem
	efeitoLigado = true
	local ger = geracao

	local cam = workspace.CurrentCamera
	fovBase = cam and cam.FieldOfView or 70

	if cc then
		cc.Enabled = true
		cc.TintColor = Color3.fromRGB(255, 255, 255)
		cc.Saturation = 0
		cc.Contrast = 0
		cc.Brightness = 0
	end
	veu.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	veu.BackgroundTransparency = 1

	if elem == "Morte" then
		if cc then
			cc.Saturation = -1
			cc.Contrast = 0.18
			cc.Brightness = -0.03
		end
		veu.BackgroundTransparency = 1
	elseif elem == "Sangue" then
		if cc then
			cc.TintColor = Color3.fromRGB(255, 115, 115)
			cc.Saturation = 0.55
			cc.Contrast = 0.08
		end
		veu.BackgroundColor3 = Color3.fromRGB(150, 0, 12)
		veu.BackgroundTransparency = 0.82
	elseif elem == "Conhecimento" then
		if cc then
			cc.TintColor = Color3.fromRGB(255, 226, 150)
			cc.Saturation = 0.25
		end
		veu.BackgroundColor3 = Color3.fromRGB(120, 90, 20)
		veu.BackgroundTransparency = 0.9
		task.spawn(function() loopConhecimento(ger) end)
	elseif elem == "Energia" then
		if cc then
			cc.TintColor = Color3.fromRGB(148, 84, 255)
			cc.Saturation = 0.95
			cc.Contrast = 0.16
			cc.Brightness = 0.05
		end
		veu.BackgroundColor3 = Color3.fromRGB(92, 26, 198)
		veu.BackgroundTransparency = 0.68
	else
		pararEfeito()
	end
end

local function efeitoAtualizar()
 if souMestre then if efeitoLigado then pararEfeito() end; return end
	if ficha.intencao and ficha.efeito~=false and ficha.elemento ~= nil and ficha.elemento ~= "" then
		if efeitoLigado and efeitoElem == ficha.elemento then return end
		iniciarEfeito(ficha.elemento)
	else
		if efeitoLigado then pararEfeito() end
	end
end

RunService.Heartbeat:Connect(function()
	if not efeitoLigado then return end
	local t = os.clock()
	local cam = workspace.CurrentCamera
	if efeitoElem == "Sangue" then
		local pulso = 0.5 + 0.5 * math.sin(t * 2.4)
		veu.BackgroundTransparency = 0.86 - 0.10 * pulso
		if cam and fovBase then
			cam.FieldOfView = fovBase + 7 * math.sin(t * 2.4)
		end
	elseif efeitoElem == "Energia" then
		local pulso = 0.5 + 0.5 * math.sin(t * 2.8)
		veu.BackgroundTransparency = 0.74 - 0.16 * pulso
		if cc then
			cc.Brightness = 0.04 + 0.16 * pulso
			cc.Contrast = 0.10 + 0.12 * pulso
		end
		if cam and fovBase then
			cam.FieldOfView = fovBase + 4 * math.sin(t * 2.8)
		end
	elseif efeitoElem == "Conhecimento" then
		veu.BackgroundTransparency = 0.90
	elseif efeitoElem == "Morte" then
		veu.BackgroundTransparency = 1
	end
end)

-- intencao ligada -> a ficha inteira pega a cor do elemento
local pintarFichaExtra=function() end
local function pintarIntencao()
 btnEfeito.Text="Efeito: "..(ficha.efeito~=false and "ON" or "OFF")
	local cor = corDoElemento()
	local alvoBorda = ficha.intencao and cor or corPainelBase
	local alvoFundo = ficha.intencao and cor:Lerp(Color3.new(0, 0, 0), 0.86) or corFundoBase

	TweenService:Create(bordaPainel, TweenInfo.new(0.25), { Color = alvoBorda, Thickness = ficha.intencao and 2 or 1.5 }):Play()
	TweenService:Create(painel, TweenInfo.new(0.25), { BackgroundColor3 = alvoFundo }):Play()

	if ficha.intencao then
		btnIntencao.BackgroundColor3 = cor
		btnIntencao.TextColor3 = COR.branco
		btnIntencao.Text = "INTENCAO ATIVA - " .. (ficha.elemento ~= "" and string.upper(ficha.elemento) or "SEM ELEMENTO")
	else
		btnIntencao.BackgroundColor3 = COR.card
		btnIntencao.TextColor3 = COR.fraco
		btnIntencao.Text = "INTENCAO: DESLIGADA"
	end
	pintarElemento()
 pintarFichaExtra(cor,alvoFundo)
	pcall(efeitoAtualizar)
end

local function pintarTudo()
	if UIS:GetFocusedTextBox()~=campoNome then campoNome.Text = ficha.nome or "" end
	if UIS:GetFocusedTextBox()~=campoOrigem then campoOrigem.Text = ficha.origem or "" end
	lblNex.Text = tostring(ficha.nex or 1)
	lblNivel.Text = tostring(ficha.nivel or 1)
	pintarClasse()
	pintarElemento()
	pintarIntencao();atualizarFoto()
end

--==============================================================
-- SALVAR
--==============================================================
local function salvar(campo, valor)
 if ficha._carregando then status.Text="carregando ficha...";return end
	salvando = true
	status.Text = "salvando..."
	status.TextColor3 = COR.fraco

	local ok = pcall(function()
		mudarFicha:FireServer(campo, valor, alvoFicha)
	end)

	task.delay(0.4, function()
		salvando = false
		status.Text = ok and "enviado" or "falhou ao enviar"
		status.TextColor3 = ok and COR.ok or COR.ruim
	end)
end

--==============================================================
-- ABRIR / FECHAR (o coracao do problema)
--==============================================================
local function abrir(mostrar)
 local papel=player:GetAttribute("NexoraPapel");if papel then souMestre=papel=="Mestre" end
	aberto = (mostrar ~= false)
	painel.Visible = aberto

	if aberto then
  if not souMestre then
   local ok,d=pcall(function() return pedirFicha:InvokeServer(player.UserId) end)
   if ok and type(d)=="table" then ficha._carregando=d._carregando==true end
  end
  if souMestre and not vendoInimigo then mostrarLista() else abrirAbaInicial() end
		if not compacto then painel.Size = UDim2.fromOffset(1040, 46)
		TweenService:Create(painel, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(1040, 480) }):Play() end
		pintarTudo()
		log("painel ABERTO")
	else
		if _G.Nexora_FecharAba then pcall(_G.Nexora_FecharAba) end
		corpo.Visible = true
		if not compacto then painel.Size = UDim2.fromOffset(1040, 480) end
		log("painel FECHADO")
	end
end

_G.Ordem_FichaAberta = function()
	return aberto
end

_G.Ordem_FichaAbrir = function()
	abrir(not aberto)
end

_G.Ordem_AlternarQuadro = function(valor)
	if valor == nil then
		abrir(not aberto)
	else
		abrir(valor == true)
	end
end

_G.Ordem_FecharTudo = function()
	abrir(false)
end

_G.Ordem_FichaLiberar = function(mestre)
	souMestre = (mestre == true)
	liberado = true
	log("liberada (papel: " .. (souMestre and "Mestre" or "Player") .. ")")
end

btnFechar.Activated:Connect(function()
	log("clique no X")
	abrir(false)
end)

UIS.InputBegan:Connect(function(input, processado)
	if input.KeyCode == Enum.KeyCode.Escape and aberto then
		abrir(false)
	end
end)

--==============================================================
-- CAMPOS
--==============================================================
local function mudarTexto(campo, caixa)
	local novo = tostring(caixa.Text or "")
	if #novo > 40 then
		novo = string.sub(novo, 1, 40)
		caixa.Text = novo
	end
	if ficha[campo] == novo then return end
	ficha[campo] = novo
	salvar(campo, novo)
	log(campo .. " = " .. novo)
end

campoNome.FocusLost:Connect(function() mudarTexto("nome", campoNome) end)
campoOrigem.FocusLost:Connect(function() mudarTexto("origem", campoOrigem) end)

for nome, b in pairs(botoesClasse) do
	b.Activated:Connect(function()
		ficha.classe = (ficha.classe == nome) and "" or nome
		pintarClasse()
		salvar("classe", ficha.classe)
		log("classe = " .. ficha.classe)
	end)
end

local function mudarNex(delta)
	local n = math.clamp((tonumber(ficha.nex) or 1) + delta, 1, 99)
	ficha.nex = n
	lblNex.Text = tostring(n)
	salvar("nex", n)
end

local function mudarNivel(delta)
	local n = math.clamp((tonumber(ficha.nivel) or 1) + delta, 1, 20)
	ficha.nivel = n
	lblNivel.Text = tostring(n)
	salvar("nivel", n)
end

btnNexMenos.Activated:Connect(function() mudarNex(-1) end)
btnNexMais.Activated:Connect(function() mudarNex(1) end)
btnNivMenos.Activated:Connect(function() mudarNivel(-1) end)
btnNivMais.Activated:Connect(function() mudarNivel(1) end)

for nome, b in pairs(botoesElemento) do
	b.Activated:Connect(function()
		ficha.elemento = (ficha.elemento == nome) and "" or nome
		pintarElemento()
		if ficha.intencao then pcall(efeitoAtualizar) end
		salvar("elemento", ficha.elemento)
		log("elemento = " .. ficha.elemento)
	end)
end

btnEfeito.Activated:Connect(function()
 if ficha._carregando then return end
 ficha.efeito=not ficha.efeito;salvar("efeito",ficha.efeito);pintarIntencao()
end)
btnIntencao.Activated:Connect(function()
 if ficha._carregando then status.Text="carregando ficha...";return end
 -- Nao troca localmente: o servidor devolve o perfil completo.
 pcall(function() intencaoRemote:FireServer(not ficha.intencao,alvoFicha) end)
end)

--==============================================================
-- TELA DE ELEMENTO (chamada pelo ClimaGui)
--==============================================================
local telaElemento = criar("Frame", {
	Name = "TelaElemento",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(340, 224),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 40,
}, gui)
canto(12, telaElemento)
criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.3 }, telaElemento)
criar("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingLeft = UDim.new(0, 16),
	PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16) }, telaElemento)

criar("TextLabel", {
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundTransparency = 1,
	Text = "ESCOLHA SEU ELEMENTO",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
}, telaElemento)

local escolhaPendente = nil

local function fecharElemento()
	telaElemento.Visible = false
end

for i, nome in ipairs(ELEMENTOS) do
	local b = botao(telaElemento, {
		Name = "Esc_" .. nome,
		Position = UDim2.fromOffset(0, 34 + (i - 1) * 40),
		Size = UDim2.new(1, 0, 0, 32),
		Text = nome,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		BackgroundColor3 = COR.card,
		TextColor3 = CORES_ELEMENTO[nome] or COR.branco,
	})
	b.Activated:Connect(function()
		ficha.elemento = nome
		pintarElemento()
		salvar("elemento", nome)
		fecharElemento()
		log("elemento escolhido: " .. nome)
		local cb = escolhaPendente
		escolhaPendente = nil
		if cb then task.spawn(cb) end
	end)
end

_G.Ordem_PedirElemento = function(cb)
 if souMestre then if cb then cb() end; return end
	if not carregou then
		task.spawn(function()
			for _ = 1, 16 do
				if carregou then break end
				task.wait(0.25)
			end
			_G.Ordem_PedirElemento(cb)
		end)
		return
	end
	-- se ja tem elemento salvo, nao pergunta de novo
	if ficha.elemento and ficha.elemento ~= "" then
		log("elemento ja salvo: " .. ficha.elemento)
		if cb then task.spawn(cb) end
		return
	end
	escolhaPendente = cb
	telaElemento.Visible = true
	log("perguntando o elemento")
end

--==============================================================
-- SERVIDOR
--==============================================================
local function aplicar(d)
	if type(d) ~= "table" then return end
	carregou = d._carregando~=true
 ficha._carregando=d._carregando==true;ficha._erroLeitura=d._erroLeitura==true
 status.Text=ficha._carregando and "carregando ficha..." or (ficha._erroLeitura and "falha na leitura: salvamento bloqueado" or "sincronizado")
	ficha.nome = tostring(d.nome or "")
	ficha.origem = tostring(d.origem or "")
	ficha.classe = tostring(d.classe or "")
	ficha.elemento = tostring(d.elemento or "")
	ficha.nex = tonumber(d.nex) or 1
	ficha.nivel = tonumber(d.nivel) or 1
	local mudouPerfil=ficha.intencao~=(d.intencao==true) or ficha._alvo~=alvoFicha
 ficha._alvo=alvoFicha
 ficha.intencao = (d.intencao == true)
 ficha.efeito=d.efeito~=false
 ficha.barras=Regras.sanearBarras(d.barras);ficha.habilidades=Regras.sanearHabilidades(d.habilidades)
 if mudouPerfil and _G.Nexora_ResetEditores then _G.Nexora_ResetEditores() end
	ficha.pericias=Regras.sanearPericias(d.pericias)
 ficha.atributos=Regras.sanearAtributos(d.atributos)
 ficha.treinamento=Regras.sanearTreinamento(d.treinamento,ficha.pericias)
 ficha.defesa=Regras.sanearTripla(d.defesa);ficha.esquiva=Regras.sanearTripla(d.esquiva)
 ficha.resistencias=tostring(d.resistencias or "");ficha.deslocamento=tostring(d.deslocamento or "")
 ficha.rolagens=Regras.sanearHistorico(d.rolagens)
 atualizarHistorico()
	if type(d.itens) == "table" then ficha.itens = d.itens end
	if type(d.rituais) == "table" then ficha.rituais = type(Regras.sanearRituais)=="function" and Regras.sanearRituais(d.rituais) or d.rituais end
	ficha.foto=Regras.foto(d.foto);ficha.combate=Regras.sanearCombate(d.combate);atualizarFoto()
 ficha.atk = tonumber(d.atk) or 0
	ficha.dano = tostring(d.dano or "")
	ficha.inic = tonumber(d.inic) or 0
	pintarTudo()
	if _G.Nexora_AbasAtualizar then pcall(_G.Nexora_AbasAtualizar) end
end

if fichaAtualizada then
	fichaAtualizada.OnClientEvent:Connect(function(d,id)
  if id and id~=alvoFicha then return end
  if not d and souMestre then
   if vendoInimigo then vendoInimigo=false;abrir(false);if _G.Nexora_InimigosAbrir then _G.Nexora_InimigosAbrir(true) end
   else mostrarLista() end
   return
  end
		aplicar(d)
		log("ficha atualizada pelo servidor")
	end)
end

if avisoIntencao then
	avisoIntencao.OnClientEvent:Connect(function(nome, elemento, ativo)
		local quem = tostring(nome or "")
		if quem == "" or quem == "nil" then quem = "Usuario" end
		local elem = tostring(elemento or "")
		if elem == "" or elem == "nil" then elem = "SEM ELEMENTO" end
		if ativo then
			mostrarAviso(quem .. " ativou sua intenção de " .. elem)
		else
			mostrarAviso(quem .. " desativou sua intenção")
		end
	end)
end


--==============================================================
-- ICONES EM QUADRADO AO LADO DIREITO DO BOARD
--   1) Pericias (lista)      2) Mochila (inventario)
--   3) Pentagrama (rituais)  4) Combate (ataque e dano)
--   5) Turno de combate
--==============================================================
local abaExtra = criar("Frame", {
	Name = "AbaExtra",
	Position = UDim2.fromOffset(0, compacto and 82 or 34),
	Size = UDim2.new(1, 0, 1, compacto and -118 or -70),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0, -- 100% opaca: nada do corpo aparece por baixo
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 20,
}, painel)
canto(10, abaExtra)
criar("UIStroke", { Color = COR.ciano, Thickness = 1, Transparency = 0.55 }, abaExtra)

-- bloqueador: um botao invisivel do tamanho da aba. Frame nao consome
-- toque; este TextButton consome. Fica atras do conteudo (ZIndex 19),
-- entao nenhum clique atravessa para a ficha que esta embaixo.
local bloqueio = criar("TextButton", {
	Name = "Bloqueio",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	ZIndex = 19,
}, abaExtra)
bloqueio.Activated:Connect(function() end)

local abaTitulo = criar("TextLabel", {
	Name = "TituloAba",
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.new(1, -70, 0, 18),
	TextTruncate = Enum.TextTruncate.AtEnd,
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = COR.ciano,
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 21,
}, abaExtra)

local btnVoltarAba = botao(abaExtra, {
	Name = "VoltarAba",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 3),
	Size = UDim2.fromOffset(50, 20),
	Text = "VOLTAR",
	TextSize = 8,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = COR.card2,
})
btnVoltarAba.ZIndex = 21

local abaConteudo = criar("ScrollingFrame", {
 CanvasSize=UDim2.fromOffset(0,220),ScrollBarThickness=3,
	Name = "ConteudoAba",
	Position = UDim2.fromOffset(8, 26),
	Size = UDim2.new(1, -16, 1, -32),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 21,
}, abaExtra)

local abaAberta = nil

-- mostra a aba e ESCONDE o corpo da ficha (o "fantasma" era o corpo
-- continuando visivel e clicavel atras da aba)
local function mostrarAba(vis)
 if listaVisivel and vis then return end
	abaExtra.Visible = vis
	corpo.Visible = not vis
	bloqueio.Visible = vis
 if souMestre and listaVisivel then corpo.Visible=false end
	if not vis then
		abaAberta = nil
	end
end

local function limparAba()
	for _, c in ipairs(abaConteudo:GetChildren()) do
		c:Destroy()
	end
end

local function salvarTabela(campo, valor)
 if ficha._carregando then status.Text="carregando ficha...";return end
	if _G.Ordem_SalvarExtra then
		_G.Ordem_SalvarExtra(campo, valor)
	else
		pcall(function() mudarFicha:FireServer(campo, valor, alvoFicha) end)
	end
end

_G.Ordem_SalvarExtra = function(campo, valor)
 if ficha._carregando then status.Text="carregando ficha...";return end
	status.Text = "salvando..."
	pcall(function() mudarFicha:FireServer(campo, valor, alvoFicha) end)
	task.delay(0.4, function()
		status.Text = "enviado"
		status.TextColor3 = COR.ok
	end)
end

-- dados ---------------------------------------------------------
local function rolarDado(lados)
	return math.random(1, math.max(2, lados or 20))
end

local function rolarFormula(txt)
	txt = string.lower(tostring(txt or ""))
	txt = string.gsub(txt, "%s", "")
	local total, achou = 0, false
	for sinal, qtd, lados in string.gmatch(txt, "([%+%-]?)(%d*)d(%d+)") do
		local q = tonumber(qtd)
		if not q or q < 1 then q = 1 end
		if q > 50 then q = 50 end
		local l = tonumber(lados) or 6
		if l < 2 then l = 2 end
		if l > 1000 then l = 1000 end
		local soma = 0
		for _ = 1, q do soma = soma + math.random(1, l) end
		if sinal == "-" then total = total - soma else total = total + soma end
		achou = true
	end
	local mod = string.match(txt, "[%+%-]%d+$")
	if mod then total = total + tonumber(mod) end
	if not achou then total = total + (tonumber(txt) or 0) end
	return total
end

-- Recursos: delta atomico no servidor; edicao A/B em um unico salvamento.
local barrasEditando=false
local construirBarras
local function recursoBtn(parent,name,text,pos,size,fn)
 local b=botao(parent,{Name=name,Text=text,Position=pos,Size=size,TextSize=11,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card2})
 b.ZIndex=24;b.Activated:Connect(fn);return b
end
construirBarras=function()
 ficha.barras=Regras.sanearBarras(ficha.barras)
 local y=0
 recursoBtn(abaConteudo,"EditarBarras",barrasEditando and "Cancelar" or "Editar",UDim2.new(1,-92,0,y),UDim2.fromOffset(88,28),function()
  barrasEditando=not barrasEditando
  limparAba();local h=construirBarras();abaConteudo.CanvasSize=UDim2.fromOffset(0,h)
  if not barrasEditando and _G.Nexora_AbasAtualizar then _G.Nexora_AbasAtualizar() end
 end)
 y=34
 if barrasEditando then
  local copia=Regras.copiar(ficha.barras)
  local campos={}
  local function row(b,i)
   local yy=y+(i-1)*90
   local function field(name,text,x,w,fy)
    local t=criar("TextBox",{Name=name,Position=UDim2.new(x,2,0,fy),Size=UDim2.new(w,-6,0,28),Text=tostring(text),ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=12,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=24},abaConteudo);canto(5,t);return t
   end
   local nome=field("BarraNome_"..b.id,b.nome,0,1,yy)
   criar("TextLabel",{Position=UDim2.fromOffset(2,yy+30),Size=UDim2.new(1,0,0,16),Text="A: atual                       B: máximo",TextSize=10,TextColor3=COR.ciano,BackgroundTransparency=1,ZIndex=24},abaConteudo)
   local atual=field("BarraAtual_"..b.id,b.atual,0,.5,yy+48)
   local maximo=field("BarraMaximo_"..b.id,b.maximo,.5,.5,yy+48)
   campos[i]={nome=nome,atual=atual,maximo=maximo}
  end
  for i,b in ipairs(copia) do row(b,i) end
  y=y+#copia*90
  recursoBtn(abaConteudo,"SalvarBarras","Salvar",UDim2.new(0,0,0,y),UDim2.new(.5,-4,0,30),function()
   for i,v in ipairs(campos) do
    copia[i].nome=v.nome.Text
    copia[i].maximo=Regras.inteiro(v.maximo.Text,0,1000000,copia[i].maximo)
    copia[i].atual=Regras.inteiro(v.atual.Text,0,copia[i].maximo,copia[i].atual)
   end
   barrasEditando=false;ficha.barras=Regras.sanearBarras(copia)
   salvarTabela("barras",ficha.barras)
   if _G.Nexora_AbasAtualizar then _G.Nexora_AbasAtualizar() end
  end)
  recursoBtn(abaConteudo,"AdicionarBarra","+ Barra",UDim2.new(.5,4,0,y),UDim2.new(.5,-4,0,30),function()
   if #copia>=12 then mostrarAviso("Limite de 12 barras.");return end
   -- Conserva os campos digitados enquanto acrescenta outra linha.
   for i,v in ipairs(campos) do copia[i].nome=v.nome.Text;copia[i].atual=tonumber(v.atual.Text) or 0;copia[i].maximo=tonumber(v.maximo.Text) or 0 end
   local id="barra_"..tostring(os.clock()).."_"..tostring(#copia+1)
   table.insert(copia,{id=id,nome="Nova barra",atual=0,maximo=0})
   ficha.barras=copia
   limparAba();construirBarras()
   abaConteudo.CanvasSize=UDim2.fromOffset(0,80+#copia*90)
  end)
  return y+40,true
 end
 for i,b in ipairs(ficha.barras) do
  local id=b.id
  criar("TextLabel",{Name="NomeBarra_"..id,Position=UDim2.fromOffset(2,y),Size=UDim2.new(1,-4,0,20),Text=b.nome,TextSize=12,TextWrapped=true,Font=Enum.Font.GothamBold,TextColor3=COR.ciano,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,ZIndex=23},abaConteudo)
  local line=criar("Frame",{Name="LinhaBarra_"..id,Position=UDim2.fromOffset(0,y+24),Size=UDim2.new(1,0,0,32),BackgroundTransparency=1,ZIndex=23},abaConteudo)
  local track=criar("Frame",{Name="Barra_"..id,Position=UDim2.fromOffset(64,0),Size=UDim2.new(1,-128,0,32),BackgroundColor3=COR.painel,BorderSizePixel=0,ClipsDescendants=true,ZIndex=23},line);canto(6,track)
  local cor=(i==1 and Color3.fromRGB(210,45,65) or (i==2 and Color3.fromRGB(92,70,215) or COR.ciano))
  local fill=criar("Frame",{Name="Preenchimento_"..id,Size=UDim2.new(b.maximo>0 and b.atual/b.maximo or 0,0,1,0),BackgroundColor3=cor,BorderSizePixel=0,ZIndex=24},track);canto(6,fill)
  criar("TextLabel",{Name="Calculo_"..id,Size=UDim2.new(1,0,1,0),Text=tostring(b.atual).."/"..tostring(b.maximo),TextColor3=COR.branco,TextSize=13,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=25},track)
  for _,v in ipairs({{-5,0},{-1,32},{1,-64},{5,-32}}) do
   local delta=v[1]
   recursoBtn(line,"Delta_"..id.."_"..delta,(delta>0 and "+" or "")..delta,UDim2.new(delta>0 and 1 or 0,v[2],0,0),UDim2.fromOffset(30,32),function()
    local ctl=opcional("CombateControl","RemoteFunction")
    if not ctl or ficha._carregando then return end
    local ok,d=pcall(function() return ctl:InvokeServer("barraDelta",{id=id,delta=delta},alvoFicha) end)
    if not ok then mostrarAviso("Falha ao alterar barra.") elseif d and d.erro then mostrarAviso(d.erro) end
   end)
  end
  y=y+64
 end
 return y+12,false
end
-- ATRIBUTOS (primeira aba)
local function construirAtributos()
 abaTitulo.Text="ATRIBUTOS"
 local altura,editando=construirBarras()
 abaConteudo.CanvasSize=UDim2.fromOffset(0,altura+(editando and 0 or 470))
 if editando then return end
 local atributosArea=criar("Frame",{Name="AtributosArea",Position=UDim2.fromOffset(0,altura),Size=UDim2.new(1,0,0,470),BackgroundTransparency=1,ZIndex=22},abaConteudo)
 for i,nome in ipairs(Regras.atributos) do
  local y=(i-1)*48
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,-68,0,36),Text=nome,TextWrapped=true,TextSize=15,TextColor3=COR.branco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},atributosArea)
  local field=criar("TextBox",{Name="Atributo_"..nome,Position=UDim2.new(1,-62,0,y),Size=UDim2.fromOffset(56,36),Text=tostring(ficha.atributos[nome] or 1),ClearTextOnFocus=false,TextColor3=COR.ciano,TextSize=19,Font=Enum.Font.GothamBold,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},atributosArea);canto(7,field)
  field.FocusLost:Connect(function()
   local n=Regras.inteiro(field.Text,1,100,ficha.atributos[nome] or 1)
   ficha.atributos[nome]=n;field.Text=tostring(n);salvarTabela("atributos",ficha.atributos)
  end)
 end
 local function tripla(nome,campo,y)
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,18),Text=nome,TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.branco,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},atributosArea)
  local soma=criar("TextLabel",{Name="Total_"..campo,Position=UDim2.new(1,-54,0,y+22),Size=UDim2.fromOffset(48,30),Text="",TextSize=16,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=22},atributosArea)
  local function total() soma.Text="= "..tostring(ficha[campo][1]+ficha[campo][2]+ficha[campo][3]) end
  for i=1,3 do
   local t=criar("TextBox",{Name=campo..i,Position=UDim2.new((i-1)/3,0,0,y+22),Size=UDim2.new(1/3,-20,0,30),Text=tostring(ficha[campo][i]),TextColor3=COR.branco,TextSize=14,ClearTextOnFocus=false,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},atributosArea)
   -- Reserve fixed right column for the sum; three equal inputs in remaining width.
   t.Position=UDim2.new((i-1)/3,-((i-1)*60/3),0,y+22)
   t.Size=UDim2.new(1/3,-24,0,30);canto(5,t)
   t.FocusLost:Connect(function() ficha[campo][i]=Regras.inteiro(t.Text,-9999,9999,ficha[campo][i]);t.Text=tostring(ficha[campo][i]);total();salvarTabela(campo,ficha[campo]) end)
  end
  total()
 end
 tripla("Defesa","defesa",244)
 tripla("Esquiva","esquiva",310)
 for i,item in ipairs({{"resistencias","Resistências"},{"deslocamento","Deslocamento"}}) do
  local x=(i-1)*.5
  criar("TextLabel",{Position=UDim2.new(x,0,0,378),Size=UDim2.new(.5,-6,0,18),Text=item[2],TextWrapped=true,TextSize=11,Font=Enum.Font.GothamBold,TextColor3=COR.branco,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},atributosArea)
  local t=criar("TextBox",{Name=item[1],Position=UDim2.new(x,0,0,400),Size=UDim2.new(.5,-6,0,56),Text=ficha[item[1]],TextWrapped=true,ClearTextOnFocus=false,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.Gotham,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},atributosArea);canto(6,t)
  t.FocusLost:Connect(function() ficha[item[1]]=t.Text:sub(1,item[1]=="resistencias" and 300 or 80);salvarTabela(item[1],ficha[item[1]]) end)
 end
end

local function construirPericias()
 abaTitulo.Text="PERÍCIAS"
 abaConteudo.CanvasSize=UDim2.fromOffset(0,1370)
 local y=0
 local alturaLinha=medidasFicha().centro<300 and 64 or 40
 for _,g in ipairs(Regras.grupos) do
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,24),Text=g.atributo.." ("..#g.pericias..")",TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.ciano,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22},abaConteudo);y=y+28
  for _,item in ipairs(g.pericias) do
   local nome=item[1];local restrita=item[2]==true
   local row=criar("Frame",{Name="Pericia_"..nome,Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,-5,0,alturaLinha),BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=22},abaConteudo);canto(5,row)
   local click=botao(row,{Name="Rolar",Position=UDim2.fromOffset(3,2),Size=UDim2.new(1,-96,1,-4),Text=nome.." ("..Regras.siglas[g.atributo]..")"..(restrita and "\n(somente treinada)" or ""),TextSize=11,TextWrapped=true,Font=Enum.Font.GothamMedium,BackgroundColor3=COR.painel});click.ZIndex=23
   local bonus=criar("TextBox",{Name="Bonus",Position=UDim2.new(1,-90,0,3),Size=UDim2.fromOffset(36,34),Text=tostring(ficha.pericias[nome] or 0),TextColor3=COR.ciano,TextSize=13,ClearTextOnFocus=false,BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=23},row);canto(5,bonus)
   local treinada=botao(row,{Name="Treinada",Position=UDim2.new(1,-50,0,3),Size=UDim2.fromOffset(46,34),Text=ficha.treinamento[nome] and "T ✓" or "T —",TextSize=11,Font=Enum.Font.GothamBold,TextColor3=ficha.treinamento[nome] and COR.ok or COR.fraco});treinada.ZIndex=23
   bonus.FocusLost:Connect(function() local n=Regras.inteiro(bonus.Text,0,99,ficha.pericias[nome] or 0);ficha.pericias[nome]=n;bonus.Text=tostring(n);salvarTabela("pericias",ficha.pericias) end)
   treinada.Activated:Connect(function() ficha.treinamento[nome]=not ficha.treinamento[nome];treinada.Text=ficha.treinamento[nome] and "T ✓" or "T —";treinada.TextColor3=ficha.treinamento[nome] and COR.ok or COR.fraco;salvarTabela("treinamento",ficha.treinamento) end)
   local busy=false
   click.Activated:Connect(function()
    testePericia=opcional("TestePericia","RemoteFunction")
    if not testePericia then mostrarAviso("TestePericia indisponivel: atualize FichaServer.");return end
    if busy or not alvoFicha then return end
    busy=true
    local id=alvoFicha
    task.spawn(function()
     local ok,d=pcall(function() return testePericia:InvokeServer(nome,id) end)
     busy=false
     if alvoFicha~=id then return end
     if not ok or type(d)~="table" then mostrarAviso("Não foi possível rolar o teste.");return end
     if d.erro then mostrarAviso(d.erro);return end
     ficha.rolagens=Regras.sanearHistorico(d.rolagens);atualizarHistorico()
     local r=d.resultado
     mostrarAviso(nome..": "..r.maior.." + "..r.bonus.." = "..r.total)
    end)
   end)
   y=y+alturaLinha+4
  end
  y=y+8
 end
 abaConteudo.CanvasSize=UDim2.fromOffset(0,y)
end

-- 2) INVENTARIO -------------------------------------------------
local function construirInventario()
	abaTitulo.Text = "INVENTARIO"

	local campo = criar("TextBox", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -76, 0, 24),
		BackgroundColor3 = COR.painel,
		Text = "",
		PlaceholderText = "nome do item",
		PlaceholderColor3 = COR.fraco,
		TextColor3 = COR.branco,
		TextSize = 10,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, abaConteudo)
	canto(6, campo)
	criar("UIPadding", { PaddingLeft = UDim.new(0, 7) }, campo)

	local btn = botao(abaConteudo, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(70, 24),
		Text = "ADICIONAR",
		TextSize = 9,
		Font = Enum.Font.GothamBold,
		BackgroundColor3 = COR.ciano,
		TextColor3 = COR.fundo,
	})
	btn.ZIndex = 22

	local scroll = criar("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -30),
		CanvasSize = UDim2.new(0, 0, 0, #ficha.itens * 26),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COR.ciano,
		ZIndex = 22,
	}, abaConteudo)

	local function redesenhar()
		for _, c in ipairs(scroll:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		scroll.CanvasSize = UDim2.new(0, 0, 0, #ficha.itens * 26)
		for i, it in ipairs(ficha.itens) do
			local y = (i - 1) * 26
			local row = criar("Frame", {
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, -6, 0, 23),
				BackgroundColor3 = COR.painel,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
				ZIndex = 22,
			}, scroll)
			canto(5, row)
			criar("TextLabel", {
				Position = UDim2.fromOffset(7, 0),
				Size = UDim2.new(1, -130, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(it.q or 1) .. "x  " .. tostring(it.n or "?"),
				TextColor3 = COR.branco,
				TextSize = 10,
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 23,
			}, row)

			local function mudar(delta)
				it.q = math.clamp((tonumber(it.q) or 1) + delta, 0, 999)
				if it.q <= 0 then
					table.remove(ficha.itens, i)
				end
				salvarTabela("itens", ficha.itens)
				redesenhar()
			end

			local men = botao(row, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -58, 0, 2),
				Size = UDim2.fromOffset(20, 19), Text = "-", TextSize = 13,
				Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
			})
			men.ZIndex = 23
			local mai = botao(row, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 2),
				Size = UDim2.fromOffset(20, 19), Text = "+", TextSize = 13,
				Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2,
			})
			mai.ZIndex = 23
			local apagar = botao(row, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 2),
				Size = UDim2.fromOffset(22, 19), Text = "x", TextSize = 11,
				Font = Enum.Font.GothamBold, BackgroundColor3 = COR.ruim, TextColor3 = COR.branco,
			})
			apagar.ZIndex = 23

			men.Activated:Connect(function() mudar(-1) end)
			mai.Activated:Connect(function() mudar(1) end)
			apagar.Activated:Connect(function()
				table.remove(ficha.itens, i)
				salvarTabela("itens", ficha.itens)
				redesenhar()
			end)
		end
	end

	btn.Activated:Connect(function()
		local nome = string.gsub(tostring(campo.Text or ""), "^%s*(.-)%s*$", "%1")
		if nome == "" then return end
		if #ficha.itens >= 40 then return end
		table.insert(ficha.itens, { n = string.sub(nome, 1, 24), q = 1 })
		campo.Text = ""
		salvarTabela("itens", ficha.itens)
		redesenhar()
	end)

	redesenhar()
end

-- 3) RITUAIS ----------------------------------------------------
-- Ficha propria de ritual: NAO rola ataque, apenas dano.
-- Cabecalho em neon; somente o que o jogador digita nao e neon.
-- Campos em fileira de 3. Dano normal ao lado do nome; ao expandir,
-- antes da biografia ficam Dano Discente e Dano Verdadeiro com rolagem.
-- helpers de UI (usados por Rituais e Combate)
local function uiLabel(parent,text,y,h)
 return criar("TextLabel",{Position=UDim2.fromOffset(4,y),Size=UDim2.new(1,-8,0,h or 22),Text=text,TextColor3=COR.branco,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.Gotham,BackgroundTransparency=1,ZIndex=23},parent)
end
local function uiButton(parent,text,x,y,w,fn)
 local b=botao(parent,{Position=UDim2.new(x,0,0,y),Size=UDim2.new(w,-4,0,30),Text=text,TextSize=11,TextWrapped=true,Font=Enum.Font.GothamBold});b.ZIndex=24
 b.Activated:Connect(fn);return b
end
local function uiField(parent,name,label,y,text,h)
 uiLabel(parent,label,y,20)
 local t=criar("TextBox",{Name=name,Position=UDim2.fromOffset(4,y+22),Size=UDim2.new(1,-8,0,h or 30),Text=tostring(text or ""),TextColor3=COR.branco,TextSize=12,TextWrapped=true,ClearTextOnFocus=false,BackgroundColor3=COR.painel,BorderSizePixel=0,Font=Enum.Font.Gotham,ZIndex=24},parent);canto(5,t);return t
end
-- Biografia: MultiLine, texto no canto superior esquerdo.
-- Shift+Enter (PC) e a tecla de retorno do teclado (celular) quebram a linha.
local function uiBio(parent,name,label,y,text,h)
 uiLabel(parent,label,y,18)
 local t=criar("TextBox",{Name=name,Position=UDim2.fromOffset(4,y+20),Size=UDim2.new(1,-8,0,h or 90),Text=tostring(text or ""),TextColor3=COR.branco,TextSize=12,TextWrapped=true,MultiLine=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,ClearTextOnFocus=false,BackgroundColor3=COR.painel,BorderSizePixel=0,Font=Enum.Font.Gotham,ZIndex=24},parent)
 canto(5,t)
 criar("UIPadding",{PaddingLeft=UDim.new(0,6),PaddingTop=UDim.new(0,4),PaddingRight=UDim.new(0,6),PaddingBottom=UDim.new(0,4)},t)
 return t
end

local ritualExpandido=nil
local ritualEditando=nil

local function construirRituais()
	abaTitulo.Text = "RITUAIS"
	combateRemote = opcional("CombateControl","RemoteFunction")
	if type(Regras.sanearRituais) == "function" then ficha.rituais = Regras.sanearRituais(ficha.rituais) end
	if type(ficha.rituais) ~= "table" then ficha.rituais = {} end

	local ALT_LINHA = 44
	local ALT_EFEITO = 46
	local ALT_BIO = 96
	local ALT_ACOES = 34
	local GAP = 6
	local ALT_ABERTA = 34 + 8 + 3 * ALT_LINHA + GAP + ALT_EFEITO + GAP + ALT_LINHA + GAP + ALT_BIO + GAP + ALT_ACOES + GAP

	if not combateRemote then
		uiLabel(abaConteudo,"Rituais precisam do FichaServer V3.1. Atualize o servidor e entre de novo.",8,60)
		abaConteudo.CanvasSize = UDim2.fromOffset(0,80)
		return
	end

	local campo = criar("TextBox", {
		Name = "NovoRitual",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -96, 0, 24),
		BackgroundColor3 = COR.painel,
		Text = "",
		PlaceholderText = "nome do ritual",
		PlaceholderColor3 = COR.fraco,
		TextColor3 = COR.branco,
		TextSize = 10,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, abaConteudo)
	canto(6, campo)
	criar("UIPadding", { PaddingLeft = UDim.new(0, 7) }, campo)

	local btn = botao(abaConteudo, {
		Name = "AdicionarRitual",
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(88, 24), Text = "ADICIONAR", TextSize = 9,
		Font = Enum.Font.GothamBold, BackgroundColor3 = COR.ciano, TextColor3 = COR.fundo,
	})
	btn.ZIndex = 22

	local scroll = criar("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -30),
		CanvasSize = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COR.ciano,
		ZIndex = 22,
	}, abaConteudo)

	local function editarRitual(acao,data)
		combateRemote = opcional("CombateControl","RemoteFunction")
		if not combateRemote then mostrarAviso("Rituais precisam do FichaServer V3.1."); return false end
		local ok,d = pcall(function() return combateRemote:InvokeServer(acao,data,alvoFicha) end)
		if not ok or type(d) ~= "table" then mostrarAviso("Falha ao salvar ritual."); return false end
		if d.erro then mostrarAviso(d.erro); return false end
		ficha.rituais = type(Regras.sanearRituais)=="function" and Regras.sanearRituais(d.rituais or {}) or (d.rituais or {})
		return true
	end
	local function rolarDanoRitual(id,campoDano)
		rolagemRemote = opcional("RolarCombate","RemoteFunction")
		if not rolagemRemote then mostrarAviso("Rolagem indisponivel: atualize o FichaServer."); return end
		local ok,d = pcall(function() return rolagemRemote:InvokeServer("ritual",{id=id,campo=campoDano},alvoFicha) end)
		if not ok or type(d) ~= "table" then mostrarAviso("Falha ao rolar."); return end
		if d.erro then mostrarAviso(d.erro); return end
		ficha.rolagens = Regras.sanearHistorico(d.rolagens); atualizarHistorico()
	end

	local function valorOuTraco(v)
		v = tostring(v or "")
		return v ~= "" and v or "—"
	end

	local function celula(parent,col,y,titulo,valor)
		local box = criar("Frame", { Position = UDim2.new((col-1)/3,2,0,y), Size = UDim2.new(1/3,-6,0,ALT_LINHA), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,13), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		criar("TextLabel", { Position = UDim2.fromOffset(0,14), Size = UDim2.new(1,0,0,ALT_LINHA-14), Text = valorOuTraco(valor), TextWrapped = true, TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
	end

	local function linhaCheia(parent,y,titulo,valor,altura)
		local box = criar("Frame", { Position = UDim2.fromOffset(2,y), Size = UDim2.new(1,-4,0,altura), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,13), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, ZIndex = 24 }, box)
		criar("TextLabel", { Position = UDim2.fromOffset(0,14), Size = UDim2.new(1,0,0,altura-14), Text = valorOuTraco(valor), TextWrapped = true, TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
	end

	local function celulaDano(parent,col,y,titulo,valor,campoDano,id)
		local box = criar("Frame", { Position = UDim2.new((col-1)/2,2,0,y), Size = UDim2.new(1/2,-6,0,ALT_LINHA), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,13), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		criar("TextLabel", { Position = UDim2.fromOffset(0,14), Size = UDim2.new(1,-34,0,24), Text = valorOuTraco(valor), TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		if tostring(valor or "") ~= "" then
			local b = criar("TextButton", { Name = "Rolar_"..campoDano, Position = UDim2.new(1,-30,0,14), Size = UDim2.fromOffset(28,26), Text = "⚄", TextSize = 13, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2, TextColor3 = COR.ciano, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 25 }, box)
			canto(5,b)
			b.Activated:Connect(function() rolarDanoRitual(id,campoDano) end)
		end
	end

	-- ---------------- editor ----------------
	local function campoTexto(parent,col,y,titulo,valor,h)
		local w = col and (1/3) or 1
		local x = col and ((col-1)/3) or 0
		local box = criar("Frame", { Position = UDim2.new(x,2,0,y), Size = UDim2.new(w,-6,0,h or 48), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,14), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		local t = criar("TextBox", { Position = UDim2.fromOffset(0,16), Size = UDim2.new(1,0,0,(h or 48)-16), Text = tostring(valor or ""), TextSize = 11, TextColor3 = COR.branco, ClearTextOnFocus = false, BackgroundColor3 = COR.painel, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, ZIndex = 24 }, box)
		canto(5,t)
		criar("UIPadding", { PaddingLeft = UDim.new(0,5), PaddingRight = UDim.new(0,5) }, t)
		return t
	end
	local function campoOpcao(parent,col,y,nome,titulo,opcoes,atual,aoMudar)
		local box = criar("Frame", { Position = UDim2.new((col-1)/3,2,0,y), Size = UDim2.new(1/3,-6,0,48), BackgroundTransparency = 1, ZIndex = 24 }, parent)
		criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,14), Text = titulo, TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, box)
		local b = criar("TextButton", { Name = nome, Position = UDim2.fromOffset(0,16), Size = UDim2.new(1,0,0,30), Text = (atual ~= "" and tostring(atual)) or "—", TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.painel, TextColor3 = COR.branco, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 24 }, box)
		canto(5,b)
		b.Activated:Connect(function()
			local idx = 0
			for i,v in ipairs(opcoes) do if tostring(v) == tostring(atual) then idx = i end end
			idx = idx % #opcoes + 1
			atual = opcoes[idx]
			b.Text = tostring(atual)
			aoMudar(atual)
		end)
		return b
	end

	local function montarEditor(item)
		local y = 0
		local campos = {}
		campos.nome = campoTexto(scroll,nil,y,"Nome",item.nome, 48)
		y = y + 54
		local elemento = item.elemento or ""
		local circulo = tonumber(item.circulo) or 1
		local execucao = item.execucao or "Padrão"
		local alcance = item.alcance or ""
		campoOpcao(scroll,1,y,"OpcaoElemento","Elemento",Regras.ritualElementos or {"Sangue","Conhecimento","Energia","Morte","Medo"},elemento,function(v) elemento = v end)
		campoOpcao(scroll,2,y,"OpcaoCirculo","Círculo",{"1","2","3","4"},tostring(circulo),function(v) circulo = tonumber(v) or 1 end)
		campoOpcao(scroll,3,y,"OpcaoExecucao","Execução",Regras.ritualExecucoes or {"Padrão","Movimento","Completa"},execucao,function(v) execucao = v end)
		y = y + 54
		campoOpcao(scroll,1,y,"OpcaoAlcance","Alcance",Regras.ritualAlcances or {"Pessoal","Toque","Curto","Médio","Longo","Extremo","Ilimitado"},alcance,function(v) alcance = v end)
		do
			local box = criar("Frame", { Position = UDim2.new(1/3,2,0,y), Size = UDim2.new(1/3,-6,0,48), BackgroundTransparency = 1, ZIndex = 24 }, scroll)
			criar("TextLabel", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,14), Text = "Perícia", TextSize = 9, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, ZIndex = 24 }, box)
			criar("TextLabel", { Position = UDim2.fromOffset(0,16), Size = UDim2.new(1,0,0,30), Text = "Ocultismo (INT)", TextSize = 11, Font = Enum.Font.GothamBold, TextColor3 = COR.branco, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = COR.card2, BackgroundTransparency = 0, ZIndex = 24 }, box)
		end
		campos.resistencia = campoTexto(scroll,3,y,"Resistência",item.resistencia)
		y = y + 54
		campos.area = campoTexto(scroll,1,y,"Área",item.area)
		campos.alvo = campoTexto(scroll,2,y,"Alvo",item.alvo)
		campos.duracao = campoTexto(scroll,3,y,"Duração",item.duracao)
		y = y + 54
		campos.efeito = campoTexto(scroll,nil,y,"Efeito",item.efeito, 62)
		y = y + 68
		campos.dano = campoTexto(scroll,1,y,"Dano",item.dano)
		campos.dd = campoTexto(scroll,2,y,"Dano Discente",item.danoDiscente)
		campos.dv = campoTexto(scroll,3,y,"Dano Verdadeiro",item.danoVerdadeiro)
		y = y + 54
		uiLabel(scroll,"Biografia",y,16)
		campos.bio = criar("TextBox", { Name="RitualBiografia", Position = UDim2.fromOffset(2,y+18), Size = UDim2.new(1,-6,0,104), Text = tostring(item.bio or ""), TextSize = 12, TextColor3 = COR.branco, TextWrapped = true, MultiLine = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ClearTextOnFocus = false, BackgroundColor3 = COR.painel, BorderSizePixel = 0, Font = Enum.Font.Gotham, ZIndex = 24 }, scroll)
		canto(6,campos.bio)
		criar("UIPadding", { PaddingLeft = UDim.new(0,6), PaddingRight = UDim.new(0,6), PaddingTop = UDim.new(0,4), PaddingBottom = UDim.new(0,4) }, campos.bio)
		y = y + 128
		local salvar = botao(scroll, { Position = UDim2.fromOffset(2,y), Size = UDim2.new(.5,-6,0,32), Text = "Salvar", TextSize = 12, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.ciano, TextColor3 = COR.fundo })
		salvar.ZIndex = 25
		local cancelar = botao(scroll, { Position = UDim2.new(.5,4,0,y), Size = UDim2.new(.5,-6,0,32), Text = "Cancelar", TextSize = 12, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2 })
		cancelar.ZIndex = 25
		scroll.CanvasSize = UDim2.fromOffset(0,y+42)
		salvar.Activated:Connect(function()
			if elemento == "" then mostrarAviso("Escolha o Elemento do ritual."); return end
			if alcance == "" then mostrarAviso("Escolha o Alcance do ritual."); return end
			local data = {
				id = item.id, nome = campos.nome.Text, dano = campos.dano.Text,
				elemento = elemento, circulo = circulo, execucao = execucao, alcance = alcance,
				area = campos.area.Text, alvo = campos.alvo.Text, duracao = campos.duracao.Text,
				efeito = campos.efeito.Text, resistencia = campos.resistencia.Text,
				pericia = "Ocultismo", danoDiscente = campos.dd.Text, danoVerdadeiro = campos.dv.Text,
				bio = campos.bio.Text,
			}
			if editarRitual("ritualSalvar",data) then
				ritualEditando = nil; ritualExpandido = item.id
				limparAba(); construirRituais()
			end
		end)
		cancelar.Activated:Connect(function()
			ritualEditando = nil; limparAba(); construirRituais()
		end)
	end

	-- ---------------- editor ou lista ----------------
	if ritualEditando then
		local editando
		for _,it in ipairs(ficha.rituais) do if it.id == ritualEditando then editando = it end end
		if editando then
			-- Editor ocupa a aba inteira: a linha de adicionar some.
			if campo then campo:Destroy() end
			if btn then btn:Destroy() end
			scroll.Position = UDim2.fromOffset(0,0)
			scroll.Size = UDim2.new(1,0,1,0)
			montarEditor(editando); return
		end
		ritualEditando = nil
	end
	local yLista = 0
	for i,it in ipairs(ficha.rituais) do
		do
			local id = it.id
			local expanded = ritualExpandido == id
			local dano = tostring(it.dano or "")
			local row = criar("Frame", { Name = "RitualItem_"..id, Position = UDim2.fromOffset(0,(i-1)*0), Size = UDim2.new(1,-6,0,expanded and ALT_ABERTA or 34), BackgroundColor3 = COR.card, BorderSizePixel = 0, ZIndex = 22 }, scroll)
			canto(6,row)
			row.Position = UDim2.fromOffset(0, yLista)
			if expanded then criar("UIStroke",{Color=COR.roxo,Thickness=1.2,Transparency=.35},row) end
			local header = criar("Frame", { Position = UDim2.fromOffset(0,0), Size = UDim2.new(1,0,0,34), BackgroundTransparency = 1, ZIndex = 23 }, row)
			local direita = (dano ~= "" and 116 or 4)
			local nome = botao(header, { Position = UDim2.fromOffset(2,2), Size = UDim2.new(1,-direita,0,30), Text = (expanded and "▾ " or "▸ ")..tostring(it.nome or "?"), TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.painel, TextXAlignment = Enum.TextXAlignment.Left })
			nome.ZIndex = 24
			nome.Activated:Connect(function()
				if expanded then ritualExpandido=nil else ritualExpandido=id end
				limparAba(); construirRituais()
			end)
			if dano ~= "" then
				local dmg = criar("TextLabel", { Position = UDim2.new(1,-114,0,2), Size = UDim2.fromOffset(82,30), Text = dano, TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = COR.ciano, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, ZIndex = 24 }, header)
				dmg.Name = "DanoRitual"
				local rb = criar("TextButton", { Name = "RolarNormal", Position = UDim2.new(1,-30,0,2), Size = UDim2.fromOffset(28,30), Text = "⚄", TextSize = 13, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2, TextColor3 = COR.ciano, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 25 }, header)
				canto(5,rb)
				rb.Activated:Connect(function() rolarDanoRitual(id,"dano") end)
			end
			if expanded then
				local y = 40
				celula(row,1,y,"Elemento",it.elemento)
				celula(row,2,y,"Círculo",it.circulo)
				celula(row,3,y,"Execução",it.execucao)
				y = y + ALT_LINHA
				celula(row,1,y,"Alcance",it.alcance)
				celula(row,2,y,"Perícia","Ocultismo (INT)")
				celula(row,3,y,"Resistência",it.resistencia)
				y = y + ALT_LINHA
				celula(row,1,y,"Área",it.area)
				celula(row,2,y,"Alvo",it.alvo)
				celula(row,3,y,"Duração",it.duracao)
				y = y + ALT_LINHA
				linhaCheia(row,y,"Efeito",it.efeito,ALT_EFEITO)
				y = y + ALT_EFEITO + GAP
				celulaDano(row,1,y,"Dano Discente",it.danoDiscente,"discente",id)
				celulaDano(row,2,y,"Dano Verdadeiro",it.danoVerdadeiro,"verdadeiro",id)
				y = y + ALT_LINHA + GAP
				linhaCheia(row,y,"Biografia",it.bio,ALT_BIO-14)
				y = y + ALT_BIO
				local editar = botao(row, { Position = UDim2.fromOffset(2,y), Size = UDim2.new(.68,-6,0,30), Text = "Editar", TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2 })
				editar.ZIndex = 25
				editar.Activated:Connect(function()
					ritualEditando = id; limparAba(); construirRituais()
				end)
				local apagar = botao(row, { Position = UDim2.new(.68,4,0,y), Size = UDim2.new(.32,-6,0,30), Text = "Apagar", TextSize = 11, Font = Enum.Font.GothamBold, BackgroundColor3 = COR.card2, TextColor3 = COR.ruim })
				apagar.ZIndex = 25
				apagar.Activated:Connect(function()
					if editarRitual("ritualApagar",{id=id}) then
						if ritualExpandido == id then ritualExpandido = nil end
						limparAba(); construirRituais()
					end
				end)
			end
			yLista = yLista + (expanded and (ALT_ABERTA + GAP) or 40)
		end
	end

	local altura = 0
	for _,c in ipairs(scroll:GetChildren()) do
		if c:IsA("GuiObject") then
			altura = math.max(altura, c.Position.Y.Offset + c.Size.Y.Offset)
		end
	end
	scroll.CanvasSize = UDim2.fromOffset(0, altura + 12)
	abaConteudo.CanvasSize = UDim2.fromOffset(0, 0)

	btn.Activated:Connect(function()
		local nome = string.gsub(tostring(campo.Text or ""), "^%s*(.-)%s*$", "%1")
		if nome == "" then return end
		if #ficha.rituais >= 40 then mostrarAviso("Limite de 40 rituais."); return end
		local ok = editarRitual("ritualAdicionar",{nome=nome,circulo=1,execucao="Padrão",pericia="Ocultismo"})
		if ok then
			campo.Text = ""
			local novoId = ficha.rituais[#ficha.rituais] and ficha.rituais[#ficha.rituais].id
			ritualExpandido = nil
			limparAba(); construirRituais()
		end
	end)
end

-- 4) COMBATE: itens expansivos e editor --------------------------------
local combateExpandido=nil
local combateEditando=nil
local combateRemote=opcional("CombateControl","RemoteFunction")
local rolagemRemote=opcional("RolarCombate","RemoteFunction")
local turnoRemote=opcional("TurnoControl","RemoteFunction")
local turnosGet=opcional("TurnoDados","RemoteFunction")
local turnosEvent=opcional("TurnoAtualizado","RemoteEvent")
local turnoEstado={combates={}}
local combateVisto=nil
local turnoSelecionado=nil
local atualizarTurnos=function() end
local construirCombate
local construirTurno
local function pedirRolagem(acao,data)
 rolagemRemote=opcional("RolarCombate","RemoteFunction")
 if not rolagemRemote then mostrarAviso("Rolagem indisponivel: atualize o FichaServer.");return end
 local id=alvoFicha;if not id then return end
 local ok,d=pcall(function() return rolagemRemote:InvokeServer(acao,data,id) end)
 if id~=alvoFicha then return end
 if not ok or type(d)~="table" then mostrarAviso("Falha ao rolar.");return end
 if d.erro then mostrarAviso(d.erro);return end
 ficha.rolagens=Regras.sanearHistorico(d.rolagens);atualizarHistorico()
end
local function editarItem(acao,data)
 combateRemote=opcional("CombateControl","RemoteFunction")
 if not combateRemote then mostrarAviso("Itens indisponiveis: atualize o FichaServer.");return false end
 local id=alvoFicha;if not id then return false end
 local ok,d=pcall(function() return combateRemote:InvokeServer(acao,data,id) end)
 if id~=alvoFicha then return false end
 if not ok or type(d)~="table" then mostrarAviso("Falha ao salvar item.");return false end
 if d.erro then mostrarAviso(d.erro);return false end
 ficha.combate=Regras.sanearCombate(d.itens);return true
end
construirCombate=function()
 abaTitulo.Text="COMBATE"
 combateRemote=opcional("CombateControl","RemoteFunction")
 if not combateRemote then
  uiLabel(abaConteudo,"Itens de combate precisam do FichaServer V3.1. Atualize o servidor e entre de novo.",8,60)
  abaConteudo.CanvasSize=UDim2.fromOffset(0,80)
  return
 end
 if combateEditando then
  local item
  for _,it in ipairs(ficha.combate or {}) do if it.id==combateEditando then item=it end end
  if item then
   abaConteudo.CanvasSize=UDim2.fromOffset(0,720)
   local fields={}
   fields.nome=uiField(abaConteudo,"ItemNome","Nome",0,item.nome)
   fields.dano=uiField(abaConteudo,"ItemDano","Dano",58,item.dano)
   fields.critico=uiField(abaConteudo,"ItemCritico","Crítico",116,(item.critico or 0)>0 and item.critico or "")
   fields.tipo=uiField(abaConteudo,"ItemTipo","Tipo de Dano",174,item.tipo)
   fields.valorCrit=uiField(abaConteudo,"ItemValorCritico","Valor de Crítico",232,(item.valorCrit or 0)>0 and item.valorCrit or "")
   fields.alcance=uiField(abaConteudo,"ItemAlcance","Alcance",290,item.alcance)
   uiLabel(abaConteudo,"Perícia",348,20)
   local selected=item.pericia or ""
   local choices=criar("Frame",{Position=UDim2.fromOffset(4,404),Size=UDim2.new(1,-8,0,96),BackgroundColor3=COR.card2,BorderSizePixel=0,Visible=false,ZIndex=30},abaConteudo)
   local picker=uiButton(abaConteudo,selected=="" and "—" or selected..(selected=="Pontaria" and " (AGI)" or " (FOR)"),0,372,1,function() choices.Visible=not choices.Visible end)
   for i,p in ipairs({"—","Pontaria (AGI)","Luta (FOR)"}) do
    local raw=i==2 and "Pontaria" or (i==3 and "Luta" or "")
    local b=uiButton(choices,p,0,(i-1)*32,1,function() selected=raw;picker.Text=p;choices.Visible=false end);b.ZIndex=31
   end
   fields.bio=uiBio(abaConteudo,"ItemBiografia","Biografia",508,item.bio,100)
   local function redraw() limparAba();construirCombate() end
   uiButton(abaConteudo,"Salvar",0,634,.5,function()
    local data={id=item.id,pericia=selected}
    for k,t in pairs(fields) do data[k]=t.Text end
    if editarItem("salvar",data) then combateEditando=nil;combateExpandido=item.id;redraw() end
   end)
   uiButton(abaConteudo,"Cancelar",.5,634,.5,function() combateEditando=nil;redraw() end)
   return
  end
  combateEditando=nil
 end
 -- Campo superior centralizado para qualquer dado/formula.
 local title=uiLabel(abaConteudo,"Dados",0,20);title.TextXAlignment=Enum.TextXAlignment.Center;title.TextColor3=COR.ciano
 local formula=criar("TextBox",{Name="DadosLivres",Position=UDim2.new(.18,0,0,24),Size=UDim2.new(.48,0,0,30),Text="",ClearTextOnFocus=false,PlaceholderText="",TextColor3=COR.branco,TextSize=13,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=23},abaConteudo);canto(5,formula)
 uiButton(abaConteudo,"⚄",.68,24,.16,function() pedirRolagem("dados",formula.Text) end)
 local nome=criar("TextBox",{Name="NovoItemCombate",Position=UDim2.fromOffset(4,66),Size=UDim2.new(.65,-8,0,30),Text="",PlaceholderText="Nome",ClearTextOnFocus=false,TextSize=12,TextColor3=COR.branco,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=23},abaConteudo);canto(5,nome)
 uiButton(abaConteudo,"Adicionar",.65,66,.35,function()
  if editarItem("adicionar",{nome=nome.Text}) then limparAba();construirCombate() end
 end)
 local list=criar("ScrollingFrame",{Name="ListaItensCombate",Position=UDim2.fromOffset(0,108),Size=UDim2.new(1,0,1,-108),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,ScrollBarThickness=3,BorderSizePixel=0,ZIndex=22},abaConteudo)
 criar("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},list)
 abaConteudo.CanvasSize=UDim2.fromOffset(0,0)
 for i,it in ipairs(ficha.combate or {}) do
  local id=it.id;local expanded=combateExpandido==id
  local row=criar("Frame",{Name="CombateItem_"..id,Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=COR.card,BorderSizePixel=0,ZIndex=22,LayoutOrder=i},list);canto(6,row)
  criar("UIPadding",{PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,4),PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4)},row)
  criar("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},row)
  local header=criar("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1,LayoutOrder=1,ZIndex=23},row)
  local name=uiButton(header,(expanded and "▾ " or "▸ ")..it.nome,0,2,it.dano~="" and .82 or 1,function() if expanded then combateExpandido=nil else combateExpandido=id end;limparAba();construirCombate() end)
  name.TextXAlignment=Enum.TextXAlignment.Left
  if it.dano~="" then uiButton(header,"⚄",.82,2,.18,function() pedirRolagem("item",id) end) end
  if expanded then
   local order=2
   for _,spec in ipairs({{"dano","Dano"},{"critico","Crítico"},{"tipo","Tipo de Dano"},{"valorCrit","Valor de Crítico"},{"alcance","Alcance"},{"pericia","Perícia"},{"bio","Biografia"}}) do
    local value=it[spec[1]]
    if value and value~="" and value~=0 then
     if spec[1]=="pericia" then value=value..(value=="Pontaria" and " (AGI)" or " (FOR)") end
     local label=criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=spec[2]..": "..tostring(value),TextWrapped=true,TextSize=12,TextColor3=COR.branco,TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.Gotham,BackgroundTransparency=1,ZIndex=23,LayoutOrder=order},row)
     order=order+1
    end
   end
   local actions=criar("Frame",{Size=UDim2.new(1,0,0,34),BackgroundTransparency=1,ZIndex=23,LayoutOrder=order},row)
   uiButton(actions,"Editar",0,2,.7,function() combateEditando=id;limparAba();construirCombate() end)
   local del=nil
   uiButton(actions,"...",.7,2,.3,function()
    if del then del:Destroy();del=nil;return end
    del=criar("Frame",{Size=UDim2.new(1,0,0,34),BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=24,LayoutOrder=order+1},row)
    local b=uiButton(del,"Apagar item",0,2,1,function() if editarItem("apagar",{id=id}) then combateExpandido=nil;limparAba();construirCombate() end end);b.TextColor3=COR.ruim
   end)
  end
 end
end

-- 5) TURNOS: unica ordem compartilhada com todos os clientes -----------------
local function comandarTurnos(acao,data)
 turnoRemote=opcional("TurnoControl","RemoteFunction")
 if not turnoRemote then mostrarAviso("Turnos indisponiveis: atualize o FichaServer.");return false end
 local ok,d=pcall(function() return turnoRemote:InvokeServer(acao,data or {}) end)
 if not ok or type(d)~="table" then mostrarAviso("Falha nos turnos.");return false end
 if d.erro then mostrarAviso(d.erro);return false end
 turnoEstado=d;atualizarTurnos();return true
end
local function visto()
 local id=combateVisto or turnoEstado.ativo
 for _,c in ipairs(turnoEstado.combates or {}) do if c.id==id then return c end end
 combateVisto=nil
 for _,c in ipairs(turnoEstado.combates or {}) do if c.id==turnoEstado.ativo then return c end end
 return nil
end
construirTurno=function()
 abaTitulo.Text="TURNOS"
 turnosGet=opcional("TurnoDados","RemoteFunction")
 if not turnosGet then
  uiLabel(abaConteudo,"Turnos precisam do FichaServer V3.1. Atualize o servidor e entre de novo.",8,60)
  abaConteudo.CanvasSize=UDim2.fromOffset(0,80)
  return
 end
 local ok,d=pcall(function() return turnosGet:InvokeServer() end)
 if ok and type(d)=="table" and d.combates then turnoEstado=d end
 local c=visto();local y=0
 if turnoSelecionado then
  local valid=false
  for _,m in ipairs(c and c.membros or {}) do if m.ref==turnoSelecionado then valid=true end end
  if not valid then turnoSelecionado=nil end
 end
 local title=uiButton(abaConteudo,c and c.nome or "Combates",0,0,souMestre and .7 or 1,function() end)
 title.Name="NomeCombate";title.TextColor3=COR.ciano
 local menu=nil
 local function listaCombates()
  if menu then menu:Destroy();menu=nil;return end
  menu=criar("ScrollingFrame",{Name="ListaCombates",Position=UDim2.fromOffset(0,34),Size=UDim2.new(1,-4,0,math.min(192,math.max(38,#(turnoEstado.combates or {})*36))),CanvasSize=UDim2.fromOffset(0,#(turnoEstado.combates or {})*36),BackgroundColor3=COR.card2,ScrollBarThickness=3,BorderSizePixel=0,ZIndex=30},abaConteudo)
  for i,section in ipairs(turnoEstado.combates or {}) do
   local b=uiButton(menu,section.nome,0,(i-1)*36,1,function()
    if souMestre then combateVisto=nil;comandarTurnos("selecionar",{id=section.id})
    else combateVisto=section.id;limparAba();construirTurno() end
   end);b.ZIndex=31
  end
 end
 local ultimo=0
 title.Activated:Connect(function() local now=os.clock();if ultimo>0 and now-ultimo<.45 then ultimo=0;listaCombates() else ultimo=now end end)
 if souMestre then
  uiButton(abaConteudo,"+",.7,0,.15,function()
   local box=criar("Frame",{Name="NovoCombateDialog",Position=UDim2.fromOffset(0,34),Size=UDim2.new(1,-4,0,100),BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=30},abaConteudo)
   local nome=uiField(box,"NovoCombateNome","Nome do combate",0,"");nome.ZIndex=31
   local b=uiButton(box,"Criar",0,62,.7,function() combateVisto=nil;turnoSelecionado=nil;comandarTurnos("criar",{nome=nome.Text}) end);b.ZIndex=31
   local cancel=uiButton(box,"X",.7,62,.3,function() box:Destroy() end);cancel.ZIndex=31
  end).Name="CriarCombate"
  uiButton(abaConteudo,"...",.85,0,.15,function()
   if not c then return end
   local box=criar("Frame",{Position=UDim2.new(.4,0,0,34),Size=UDim2.new(.6,-4,0,36),BackgroundColor3=COR.card2,BorderSizePixel=0,ZIndex=30},abaConteudo)
   local b=uiButton(box,"Apagar combate",0,2,1,function() combateVisto=nil;turnoSelecionado=nil;comandarTurnos("apagar",{id=c.id}) end);b.ZIndex=31;b.TextColor3=COR.ruim
  end).Name="MenuCombate"
 end
 y=42
 if c then
  local current=c.membros[c.atual]
  local label=uiLabel(abaConteudo,current and ("VEZ DE: "..current.nome) or "",y,32);label.TextColor3=COR.ciano;y=y+38
  if souMestre then
   uiButton(abaConteudo,"Retornar",0,y,.33,function() comandarTurnos("retornar",{}) end).Name="RetornarTurno"
   uiButton(abaConteudo,"Avançar",.33,y,.34,function() comandarTurnos("avancar",{}) end).Name="AvancarTurno"
   local remove=uiButton(abaConteudo,"Retirar",.67,y,.33,function() if turnoSelecionado then comandarTurnos("retirar",{ref=turnoSelecionado});turnoSelecionado=nil end end)
   remove.Name="RetirarTurno";remove.Visible=turnoSelecionado~=nil;y=y+40
  end
  for i,it in ipairs(c.membros or {}) do
   local row=uiButton(abaConteudo,tostring(it.inic).."   |   "..it.nome,0,y,1,function() if souMestre then turnoSelecionado=it.ref;limparAba();construirTurno() end end)
   row.Name="Turno_"..it.ref;row.TextXAlignment=Enum.TextXAlignment.Left
   if i==c.atual then row.BackgroundColor3=COR.ciano;row.TextColor3=COR.fundo end
   if turnoSelecionado==it.ref then criar("UIStroke",{Color=COR.roxo,Thickness=2},row) end
   y=y+36
  end
 end
 abaConteudo.CanvasSize=UDim2.fromOffset(0,math.max(220,y+16))
end
atualizarTurnos=function()
 if abaAberta==6 and abaExtra.Visible then limparAba();construirTurno() end
end
if turnosEvent then
 turnosEvent.OnClientEvent:Connect(function(d)
  if type(d)=="table" and type(d.combates)=="table" then if d.ativo~=turnoEstado.ativo then combateVisto=nil;turnoSelecionado=nil end;turnoEstado=d;atualizarTurnos() end
 end)
end
task.spawn(function()
 if not turnosGet then return end
 local ok,d=pcall(function() return turnosGet:InvokeServer() end)
 if ok and type(d)=="table" and d.combates then turnoEstado=d;atualizarTurnos() end
end)

-- Habilidades: somente nome e biografia, sem dados/ataques.
local habilidadeExpandida=nil
local habilidadeEditando=nil
local construirHabilidades
local function habilidadeAcao(acao,data)
 local ctl=opcional("CombateControl","RemoteFunction")
 if not ctl or ficha._carregando then return false end
 local ok,d=pcall(function() return ctl:InvokeServer(acao,data,alvoFicha) end)
 if not ok or not d then mostrarAviso("Falha ao salvar habilidade.");return false end
 if d.erro then mostrarAviso(d.erro);return false end
 ficha.habilidades=Regras.sanearHabilidades(d.habilidades);return true
end
construirHabilidades=function()
 abaTitulo.Text="HABILIDADES"
 if habilidadeEditando then
  local it;for _,v in ipairs(ficha.habilidades) do if v.id==habilidadeEditando then it=v end end
  if it then
   local nome=uiField(abaConteudo,"HabilidadeNome","Nome",0,it.nome)
   local bio=uiBio(abaConteudo,"HabilidadeBiografia","Biografia",60,it.bio,200)
   uiButton(abaConteudo,"Salvar",0,288,.5,function()
    if habilidadeAcao("habilidadeSalvar",{id=it.id,nome=nome.Text,bio=bio.Text}) then
     habilidadeEditando=nil;habilidadeExpandida=it.id;limparAba();construirHabilidades()
    end
   end)
   uiButton(abaConteudo,"Cancelar",.5,288,.5,function() habilidadeEditando=nil;limparAba();construirHabilidades() end)
   abaConteudo.CanvasSize=UDim2.fromOffset(0,328);return
  end
  habilidadeEditando=nil
 end
 local nome=criar("TextBox",{Name="NovaHabilidade",Position=UDim2.fromOffset(2,0),Size=UDim2.new(.65,-6,0,30),Text="",PlaceholderText="Nome da habilidade",ClearTextOnFocus=false,TextSize=12,TextColor3=COR.branco,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=24},abaConteudo)
 uiButton(abaConteudo,"Adicionar",.65,0,.35,function()
  if habilidadeAcao("habilidadeAdicionar",{nome=nome.Text}) then limparAba();construirHabilidades() end
 end)
 local y=40
 for _,it in ipairs(ficha.habilidades) do
  local id=it.id;local expanded=habilidadeExpandida==id
  local h=expanded and 236 or 36
  local card=criar("Frame",{Name="Habilidade_"..id,Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,-4,0,h),BackgroundColor3=COR.card,BorderSizePixel=0,ZIndex=22},abaConteudo);canto(6,card)
  local title=uiButton(card,(expanded and "▾ " or "▸ ")..it.nome,0,0,1,function()
   if expanded then habilidadeExpandida=nil else habilidadeExpandida=id end
   limparAba();construirHabilidades()
  end);title.Name="ExpandirHabilidade_"..id
  if expanded then
   local scroll=criar("ScrollingFrame",{Position=UDim2.fromOffset(4,40),Size=UDim2.new(1,-8,0,150),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=23},card)
   criar("TextLabel",{Size=UDim2.new(1,-8,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=it.bio,TextWrapped=true,TextSize=12,TextColor3=COR.branco,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,BackgroundTransparency=1,ZIndex=24},scroll)
   uiButton(card,"Editar",0,198,.75,function() habilidadeEditando=id;limparAba();construirHabilidades() end)
   uiButton(card,"...",.75,198,.25,function()
    local del=uiButton(card,"Apagar",.5,160,.5,function()
     if habilidadeAcao("habilidadeApagar",{id=id}) then habilidadeExpandida=nil;limparAba();construirHabilidades() end
    end);del.ZIndex=30
   end)
  end
  y=y+h+6
 end
 abaConteudo.CanvasSize=UDim2.fromOffset(0,y+8)
end
_G.Nexora_ResetEditores=function()
 ritualEditando=nil;ritualExpandido=nil;combateEditando=nil;combateExpandido=nil
 habilidadeEditando=nil;habilidadeExpandida=nil;barrasEditando=false
end
-- liga / desliga a aba ------------------------------------------
local CONSTRUTORES = {
 construirAtributos,
	construirPericias,
	construirInventario,
	construirRituais,
	construirCombate,
	construirTurno,
 construirHabilidades,
}

_G.Nexora_FecharAba = function()
	mostrarAba(false)
end

local function abrirAba(indice)
 if souMestre and listaVisivel then return end
	if abaAberta == indice then
		mostrarAba(false)
		return
	end
	limparAba()
	abaAberta = indice
	local ok,err=pcall(CONSTRUTORES[indice])
	if not ok then
		warn("[OrdemP] FichaGui: falha ao montar a aba "..tostring(indice)..": "..tostring(err))
		abaTitulo.Text="ERRO NA ABA"
		criar("TextLabel",{Position=UDim2.fromOffset(4,30),Size=UDim2.new(1,-8,0,80),Text="Nao foi possivel montar esta aba. Envie o Output [OrdemP] ao suporte.",TextWrapped=true,TextSize=12,TextColor3=COR.ruim,BackgroundTransparency=1,ZIndex=30},abaConteudo)
	end
	listaVisivel=false
 mostrarAba(true)
end

_G.Nexora_AbasAtualizar = function()
 if abaAberta==5 and combateEditando then return end
 if abaAberta==4 and ritualEditando then return end
 if abaAberta==7 and habilidadeEditando then return end
 if abaAberta==1 and barrasEditando then return end
 if abaAberta==6 and abaExtra.Visible then limparAba();construirTurno();return end
	if abaAberta and abaExtra.Visible then
		limparAba()
		local ok,err=pcall(CONSTRUTORES[abaAberta])
		if not ok then warn("[OrdemP] FichaGui: falha ao atualizar a aba: "..tostring(err)) end
	end
end

btnVoltarAba.Activated:Connect(function()
	mostrarAba(false)
end)

-- os 5 quadrados, encostados na direita do board
local ICONES = {
 { glifo="◆", rotulo="ATR", nome="Atributos" },
	{ glifo = "=", rotulo = "PER", nome = "Pericias" },
	{ glifo = "[]", rotulo = "INV", nome = "Inventario" },
	{ glifo = "*", rotulo = "RIT", nome = "Rituais" },
	{ glifo = "X", rotulo = "CMB", nome = "Combate" },
	{ glifo = ">", rotulo = "TRN", nome = "Turno" },
 {glifo="+",rotulo="HAB",nome="Habilidades"},
}

local icones = {}

for i, info in ipairs(ICONES) do
	local b = criar("TextButton", {
		Name = "Icone_" .. info.rotulo,
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(1, 8, 0, 10 + (i - 1) * 50),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = COR.card,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 40,
	}, painel)
	canto(8, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.2 }, b)

	criar("TextLabel", {
		Position = UDim2.fromOffset(0, 3),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = info.glifo,
		TextColor3 = COR.ciano,
		TextSize = 16,
		Font = Enum.Font.GothamBold,
		ZIndex = 41,
	}, b)

	criar("TextLabel", {
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 12),
		BackgroundTransparency = 1,
		Text = info.rotulo,
		TextColor3 = COR.fraco,
		TextSize = 8,
		Font = Enum.Font.GothamBold,
		ZIndex = 41,
	}, b)

	b.Activated:Connect(function()
		abrirAba(i)
		log("aba: " .. info.nome)
	end)

	icones[i] = b
end

-- A transformacao colore tambem a aba aberta, e nao apenas o painel atras.
local corAbaBase=abaExtra.BackgroundColor3
pintarFichaExtra=function(cor,fundo)
 abaExtra.BackgroundColor3=ficha.intencao and fundo or corAbaBase
 abaTitulo.TextColor3=ficha.intencao and cor or COR.ciano
 local stroke=abaExtra:FindFirstChildOfClass("UIStroke")
 if stroke then stroke.Color=ficha.intencao and cor or COR.ciano end
 for _,b in ipairs(icones) do
  local st=b:FindFirstChildOfClass("UIStroke")
  if st then st.Color=ficha.intencao and cor or COR.borda end
 end
end
-- Abas acima centralizadas; foto esquerda, lista central, rolagens direita.
-- Nenhuma coluna vai para baixo no celular, inclusive em modo retrato.
aplicarLayout = function()
 local m=medidasFicha()
 corpo.Position=UDim2.fromOffset(m.xCentro,m.topo)
 corpo.Size=UDim2.fromOffset(m.centro,m.altura)
 abaExtra.Position=corpo.Position;abaExtra.Size=corpo.Size
 atualizarFoto()
 local espaco=compacto and 4 or 8
 local lado=compacto and math.min(36,math.max(24,(painel.Size.X.Offset-(#icones-1)*espaco-16)/#icones)) or 44
 local largura=#icones*lado+(#icones-1)*espaco
 for i,b in ipairs(icones) do
  b.Size=UDim2.fromOffset(lado,lado)
  b.Position=UDim2.new(.5,-largura/2+(i-1)*(lado+espaco),0,32)
 end
 atualizarHistorico()
end
abrirAbaInicial=function()
 limparAba();abaAberta=1;local ok,err=pcall(construirAtributos);if not ok then warn("[Nexora] ATR: "..tostring(err)) end;mostrarAba(true)
end
aplicarLayout()

-- Ultimos dez testes da ficha observada: dono e Mestre veem os mesmos dados.
do
 local hist=criar("Frame",{Name="HistoricoRolagens",Position=UDim2.new(1,-238,0,34),Size=UDim2.new(0,238,1,-70),BackgroundColor3=COR.painel,BorderSizePixel=0},painel);canto(8,hist)
 criar("TextLabel",{Position=UDim2.fromOffset(7,4),Size=UDim2.new(1,-14,0,30),Text="ÚLTIMAS 10 ROLAGENS",TextWrapped=true,TextSize=11,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,BackgroundTransparency=1},hist)
 local sc=criar("ScrollingFrame",{Position=UDim2.fromOffset(6,38),Size=UDim2.new(1,-12,1,-44),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0},hist)
 criar("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},sc)
 atualizarHistorico=function()
  hist.Visible=not listaVisivel
  local m=medidasFicha()
  hist.Position=UDim2.fromOffset(m.xHist,m.topo)
  hist.Size=UDim2.fromOffset(m.hist,m.altura)
  for _,o in ipairs(sc:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
  if listaVisivel then return end
  if #ficha.rolagens==0 then criar("TextLabel",{Size=UDim2.new(1,0,0,36),Text="Nenhum teste ainda",TextWrapped=true,TextSize=11,TextColor3=COR.fraco,BackgroundTransparency=1},sc) end
  for i,r in ipairs(ficha.rolagens) do
   local row=criar("Frame",{Size=UDim2.new(1,-4,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=COR.card,BorderSizePixel=0,LayoutOrder=i},sc);canto(6,row)
   criar("UIPadding",{PaddingTop=UDim.new(0,6),PaddingBottom=UDim.new(0,6),PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,6)},row)
   criar("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,4)},row)
   local titulo,grande,detalhe
   if r.tipo=="arma" then
    titulo=r.nome
    grande="Ataque: "..(r.ataque~=nil and tostring(r.ataque) or "—").." | Dano: "..(r.dano~=nil and tostring(r.dano) or "—")
    detalhe=""
    if r.dados then detalhe="d20: "..table.concat(r.dados,", ").." + "..tostring(r.bonus or 0) end
    local ds={};for _,d in ipairs(r.danoDados or {}) do table.insert(ds,"d"..d.l..": "..d.d) end
    if #ds>0 then detalhe=detalhe.."\n"..table.concat(ds,", ") end
    if r.danoBase~=nil then detalhe=detalhe.."\nDano: "..r.danoBase.." × "..tostring(r.mult or 1) end
   elseif r.tipo=="ritual" then
    titulo=r.nome;grande=tostring(r.total)
    local ds={}
    for _,d in ipairs(r.danoDados or {}) do table.insert(ds,"d"..d.l..": "..d.d) end
    detalhe=(r.formula and ("Dano "..r.formula.."\n") or "")..table.concat(ds,", ")
   elseif r.tipo=="dado" then
    titulo="Dados • "..r.formula;grande=tostring(r.total)
    local ds={};for _,d in ipairs(r.dadoDados or {}) do table.insert(ds,tostring(d.d)) end
    detalhe=table.concat(ds,", ")
   else
    titulo=r.pericia;grande=tostring(r.total)
    local ds={}
    for _,d in ipairs(r.dados or {}) do
     if d==20 then table.insert(ds,'<font color="#FF143C"><b>['..d..']</b></font>') else table.insert(ds,tostring(d)) end
    end
    detalhe="d20: "..table.concat(ds,", ").."\n"..r.maior.." + "..r.bonus
   end
   criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=titulo,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextSize=11,TextColor3=COR.fraco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,LayoutOrder=1},row)
   criar("TextLabel",{Name="ResultadoTotal",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=grande,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextSize=r.tipo=="arma" and 18 or 24,TextColor3=r.critico and COR.ruim or COR.branco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,LayoutOrder=2},row)
   criar("TextLabel",{Name="DadosPequenos",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=detalhe,RichText=r.tipo==nil,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextSize=10,TextColor3=COR.fraco,BackgroundTransparency=1,LayoutOrder=3},row)
   if r.critico then
    criar("UIStroke",{Color=Color3.fromRGB(255,0,45),Thickness=1.5,Transparency=.1},row)
    criar("TextLabel",{Size=UDim2.new(1,0,0,16),Text="CRÍTICO",TextSize=10,TextColor3=COR.ruim,Font=Enum.Font.GothamBold,BackgroundTransparency=1,LayoutOrder=4},row)
   end
  end
 end
 atualizarHistorico()
end

local voltarLista=botao(painel,{Name="VoltarLista",Position=UDim2.fromOffset(0,3),Size=UDim2.fromOffset(64,20),Text="VOLTAR",TextSize=9,Font=Enum.Font.GothamBold,Visible=false,ZIndex=45})
local listaGui=criar("ScrollingFrame",{Name="ListaFichas",Position=UDim2.fromOffset(0,34),Size=UDim2.new(1,0,1,-48),CanvasSize=UDim2.fromOffset(0,0),ScrollBarThickness=4,BackgroundColor3=COR.fundo,BorderSizePixel=0,Visible=false,ZIndex=50},painel)
local tituloPrincipal=painel:FindFirstChild("Titulo")
mostrarLista=function()
 if not souMestre then return end
 _G.Nexora_FecharAba()
 vendoInimigo=false;listaVisivel=true; alvoFicha=nil;atualizarHistorico();atualizarFoto()
 corpo.Visible=false; listaGui.Visible=true; voltarLista.Visible=false
 tituloPrincipal.Text="FICHAS DOS PLAYERS"
 tituloPrincipal.Position=UDim2.fromOffset(0,0)
 tituloPrincipal.Size=UDim2.new(1,-30,0,22)
 for _,b in ipairs(icones) do b.Visible=false end
 for _,c in ipairs(listaGui:GetChildren()) do c:Destroy() end
 local r=remotes:WaitForChild("ListarFichas",10)
 local ok,lista=pcall(function() return r:InvokeServer() end)
 if not ok or type(lista)~="table" then log("nao foi possivel listar fichas: "..tostring(lista));criar("TextLabel",{Size=UDim2.new(1,0,0,50),Text="Servidor de fichas indisponivel. Confira o Output.",TextWrapped=true,TextColor3=COR.ruim,BackgroundTransparency=1},listaGui);return end
 listaGui.CanvasSize=UDim2.fromOffset(0,math.max(40,#lista*56))
 if #lista==0 then criar("TextLabel",{Size=UDim2.new(1,0,0,40),Text="Nenhum Player no jogo",TextSize=12,TextColor3=COR.fraco,BackgroundTransparency=1},listaGui) end
 for i,item in ipairs(lista) do
  local b=botao(listaGui,{Position=UDim2.fromOffset(0,(i-1)*56),Size=UDim2.new(1,-6,0,50),Text="",ZIndex=51})
  local foto=criar("ImageLabel",{Position=UDim2.fromOffset(5,5),Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,Image="",ZIndex=52},b)
  criar("TextLabel",{Position=UDim2.fromOffset(54,0),Size=UDim2.new(1,-60,1,0),Text=item.nome,TextTruncate=Enum.TextTruncate.AtEnd,TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.branco,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=52},b)
  task.spawn(function() local ok,url=pcall(function() return Players:GetUserThumbnailAsync(item.id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100) end); if ok and foto.Parent then foto.Image=url end end)
  b.Activated:Connect(function()
   local ok,d=pcall(function() return pedirFicha:InvokeServer(item.id) end)
   if not ok or not d then mostrarLista(); return end
   combateEditando=nil;combateExpandido=nil;alvoFicha=item.id; listaVisivel=false; listaGui.Visible=false; corpo.Visible=true
   voltarLista.Visible=true; tituloPrincipal.Text=item.nome
   tituloPrincipal.Position=UDim2.fromOffset(72,0); tituloPrincipal.Size=UDim2.new(1,-104,0,22)
   for _,icone in ipairs(icones) do icone.Visible=true end
   aplicar(d);abrirAbaInicial()
  end)
 end
end
voltarLista.Activated:Connect(function()
 if vendoInimigo then
  vendoInimigo=false;abrir(false)
  if _G.Nexora_InimigosAbrir then _G.Nexora_InimigosAbrir(true) end
 else mostrarLista() end
end)
_G.Nexora_AbrirInimigo=function(id)
 if not souMestre then return false end
 local ok,d=pcall(function() return pedirFicha:InvokeServer(id) end)
 if not ok or not d then return false end
 combateEditando=nil;combateExpandido=nil;vendoInimigo=true;alvoFicha=id;listaVisivel=false;listaGui.Visible=false
 voltarLista.Visible=true;tituloPrincipal.Text=d.nome or "Inimigo"
 tituloPrincipal.Position=UDim2.fromOffset(72,0);tituloPrincipal.Size=UDim2.new(1,-104,0,22)
 for _,icone in ipairs(icones) do icone.Visible=true end
 aplicar(d);abrir(true)
 return true
end
Players.PlayerAdded:Connect(function() if souMestre and aberto and listaVisivel then task.delay(1,mostrarLista) end end)
Players.PlayerRemoving:Connect(function(p) if souMestre and aberto and (listaVisivel or alvoFicha==p.UserId) then task.delay(0.2,mostrarLista) end end)

task.spawn(function()
	while not player:GetAttribute("NexoraPapel") do task.wait(0.1) end
 if player:GetAttribute("NexoraPapel")=="Mestre" then return end
 local ok, d = pcall(function() return pedirFicha:InvokeServer() end)
	if ok and type(d) == "table" then
		aplicar(d)
		log("ficha carregada: " .. tostring(d.nome))
	else
		log("PedirFicha falhou: " .. tostring(d))
	end
end)

player:GetAttributeChangedSignal("NexoraPapel"):Connect(function()
 local papel=player:GetAttribute("NexoraPapel")
 souMestre=papel=="Mestre";liberado=papel~=nil
 if papel=="Player" then
  alvoFicha=player.UserId;vendoInimigo=false;listaVisivel=false
  local ok,d=pcall(function() return pedirFicha:InvokeServer(player.UserId) end)
  if ok and type(d)=="table" then aplicar(d) end
 end
end)
souMestre=player:GetAttribute("NexoraPapel")=="Mestre"
log("V3.1 pronta - clique em Fic para abrir/fechar")
]=]})
table.insert(pacote,{nome="InimigoGui",classe="LocalScript",destino="StarterPlayer/StarterPlayerScripts",preservar=false,fonte=[=[
-- Nexora Tabletop V3.1
-- TIPO: LocalScript | ONDE: StarterPlayer > StarterPlayerScripts | NOME: InimigoGui
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local mod=RS:WaitForChild("FichaRegras",10)
if not mod or not mod:IsA("ModuleScript") then warn("[Nexora] InimigoGui: instale o ModuleScript FichaRegras.");return end
local okR,R=pcall(require,mod)
if not okR or type(R)~="table" or type(R.coresInimigo)~="table" then warn("[Nexora] InimigoGui: FichaRegras invalido/desatualizado.");return end
local rem=RS:WaitForChild("OrdemRemotes",25)
if not rem then warn("[Nexora] InimigoGui: FichaServer indisponivel.");return end
local get=rem:WaitForChild("InimigosDados",10)
local control=rem:WaitForChild("InimigosControl",10)
if not get or not get:IsA("RemoteFunction") or not control or not control:IsA("RemoteFunction") then warn("[Nexora] InimigoGui: atualize FichaServer para V3.1.");return end
local C={bg=Color3.fromRGB(8,11,22),panel=Color3.fromRGB(13,19,34),card=Color3.fromRGB(23,33,58),cyan=Color3.fromRGB(0,224,255),white=Color3.fromRGB(232,240,255),red=Color3.fromRGB(255,84,112)}
local function make(cl,props,parent)
 local o=Instance.new(cl)
 for k,v in pairs(props or {}) do o[k]=v end
 o.Parent=parent
 return o
end
local function round(o) make("UICorner",{CornerRadius=UDim.new(0,7)},o) end
local function btn(parent,text,pos,size,fn,z)
 local b=make("TextButton",{Text=text,Position=pos,Size=size,BackgroundColor3=C.card,TextColor3=C.white,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,AutoButtonColor=false,ZIndex=z or 2},parent)
 round(b);b.Activated:Connect(fn);return b
end
local old=pg:FindFirstChild("NexoraInimigosGui");if old then old:Destroy() end
local gui=make("ScreenGui",{Name="NexoraInimigosGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=430,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local board=make("Frame",{Name="BoardIni",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(650,430),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false},gui);round(board)
make("UIStroke",{Color=C.cyan,Thickness=1.5},board)
local scale=make("UIScale",{Scale=1},board)
make("TextLabel",{Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-50,0,28),Text="FICHAS DE INIMIGOS",TextColor3=C.cyan,Font=Enum.Font.GothamBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local data={pastas={},inimigos={}}
local selected=nil
local modal=nil
local refresh=function() end
local abrir=function() end
local function fecharModal() if modal then modal:Destroy() end;modal=nil end
local status=make("TextLabel",{Position=UDim2.new(0,12,1,-27),Size=UDim2.new(1,-24,0,20),Text="",TextSize=11,TextColor3=C.red,BackgroundTransparency=1,TextWrapped=true},board)
local list=make("ScrollingFrame",{Name="ListaInimigos",Position=UDim2.fromOffset(164,84),Size=UDim2.new(1,-176,1,-116),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,BackgroundTransparency=1,BorderSizePixel=0},board)
make("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},list)
local folders=make("ScrollingFrame",{Name="PastasInimigos",Position=UDim2.fromOffset(12,84),Size=UDim2.new(0,142,1,-116),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0},board)
make("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},folders)
local function invoke(action,t)
 local ok,d=pcall(function() return control:InvokeServer(action,t) end)
 if not ok or type(d)~="table" then status.Text="Falha de comunicacao com o servidor.";return nil end
 if d.erro then status.Text=d.erro;return nil end
 data=d;status.Text="";refresh();return d
end
local function modalBox(titulo,h)
 fecharModal()
 modal=make("TextButton",{Name="ModalIni",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.35,Text="",AutoButtonColor=false,ZIndex=70},gui)
 local box=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-24),BackgroundColor3=C.bg,BorderSizePixel=0,ZIndex=71},modal);round(box)
 make("UISizeConstraint",{MaxSize=Vector2.new(380,h)},box)
 make("TextLabel",{Position=UDim2.fromOffset(12,7),Size=UDim2.new(1,-55,0,28),Text=titulo,TextSize=15,TextColor3=C.cyan,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=72},box)
 btn(box,"X",UDim2.new(1,-36,0,7),UDim2.fromOffset(28,28),fecharModal,72)
 return box
end
local function textfield(parent,name,y,text)
 make("TextLabel",{Position=UDim2.fromOffset(12,y),Size=UDim2.new(1,-24,0,18),Text=name,TextSize=12,TextColor3=C.white,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=72},parent)
 local t=make("TextBox",{Position=UDim2.fromOffset(12,y+21),Size=UDim2.new(1,-24,0,30),Text=text or "",ClearTextOnFocus=false,BackgroundColor3=C.panel,TextColor3=C.white,TextSize=13,BorderSizePixel=0,ZIndex=72},parent);round(t);return t
end
local function pastaDialog(folder)
 local box=modalBox(folder and "Editar pasta" or "Criar pasta",390)
 local field=textfield(box,"Nome da pasta",42,folder and folder.nome or "")
 local color=folder and folder.cor or "Vermelho"
 local colorList=make("ScrollingFrame",{Position=UDim2.fromOffset(12,100),Size=UDim2.new(1,-24,1,-170),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=72},box)
 make("UIGridLayout",{CellSize=UDim2.new(.5,-5,0,30),CellPadding=UDim2.fromOffset(6,6),SortOrder=Enum.SortOrder.LayoutOrder},colorList)
 local buttons={}
 local function paint()
  for n,b in pairs(buttons) do b.Text=(n==color and "✓ " or "")..n end
 end
 for i,c in ipairs(R.coresInimigo) do
  local b=btn(colorList,c.nome,UDim2.fromOffset(0,0),UDim2.fromOffset(140,30),function() color=c.nome;paint() end,73)
  b.LayoutOrder=i;b.BackgroundColor3=R.corInimigo(c.nome)
  b.TextColor3=(c.nome=="Branca" or c.nome=="Amarelo Dourado" or c.nome=="Cinza") and C.bg or C.white
  b.TextSize=11;buttons[c.nome]=b
 end
 paint()
 btn(box,"Salvar",UDim2.new(0,12,1,-60),UDim2.new(1,-24,0,26),function()
  local d=invoke(folder and "editarPasta" or "pasta",{id=folder and folder.id,nome=field.Text,cor=color})
  if d then fecharModal() end
 end,72)
 if folder then
  local b=btn(box,"Apagar pasta (fichas ficam)",UDim2.new(0,12,1,-30),UDim2.new(1,-24,0,24),function()
   local d=invoke("apagarPasta",{id=folder.id});if d then if selected==folder.id then selected=nil;refresh() end;fecharModal() end
  end,72);b.TextColor3=C.red
 end
end
local function criarInimigo()
 local box=modalBox("Criar inimigo",230)
 local nome=textfield(box,"Nome do inimigo",42,"")
 local foto=textfield(box,"ID da foto",102,"")
 btn(box,"Criar inimigo",UDim2.new(0,12,1,-38),UDim2.new(1,-24,0,30),function()
  local d=invoke("criar",{nome=nome.Text,foto=foto.Text,pasta=selected})
  if d then fecharModal() end
 end,72)
end
local function opcoes(entry)
 local box=modalBox(entry.nome,410)
 local sc=make("ScrollingFrame",{Position=UDim2.fromOffset(12,42),Size=UDim2.new(1,-24,1,-90),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=72},box)
 make("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},sc)
 local i=0
 local function option(label,fn,red)
  i=i+1;local b=btn(sc,label,UDim2.fromOffset(0,0),UDim2.new(1,-5,0,32),fn,73);b.LayoutOrder=i;if red then b.TextColor3=C.red end
 end
 option("Abrir ficha",function() fecharModal();if _G.Nexora_AbrirInimigo and _G.Nexora_AbrirInimigo(entry.id) then board.Visible=false else status.Text="Nao foi possivel abrir a ficha." end end)
 option("Sem pasta",function() if invoke("mover",{id=entry.id}) then fecharModal() end end)
 for _,f in ipairs(data.pastas) do option("Mover: "..f.nome,function() if invoke("mover",{id=entry.id,pasta=f.id}) then fecharModal() end end) end
 option("Apagar ficha de inimigo",function() if invoke("apagar",{id=entry.id}) then fecharModal() end end,true)
end
refresh=function()
 for _,container in ipairs({folders,list}) do for _,o in ipairs(container:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end end
 local all=btn(folders,"TODAS",UDim2.fromOffset(0,0),UDim2.new(1,-5,0,34),function() selected=nil;refresh() end)
 all.LayoutOrder=0;all.TextColor3=selected==nil and C.cyan or C.white
 local valid=selected==nil
 for i,f in ipairs(data.pastas) do
  if f.id==selected then valid=true end
  local row=make("Frame",{Size=UDim2.new(1,-5,0,36),BackgroundColor3=R.corInimigo(f.cor),BorderSizePixel=0,LayoutOrder=i},folders);round(row)
  local b=btn(row,f.nome,UDim2.fromOffset(0,0),UDim2.new(1,-28,1,0),function() selected=f.id;refresh() end)
  b.BackgroundTransparency=1;b.TextTruncate=Enum.TextTruncate.AtEnd;b.TextColor3=(f.cor=="Branca" or f.cor=="Amarelo Dourado" or f.cor=="Cinza") and C.bg or C.white
  btn(row,"...",UDim2.new(1,-26,0,3),UDim2.fromOffset(24,30),function() pastaDialog(f) end,3)
 end
 if not valid then selected=nil end
 local count=0
 for _,entry in ipairs(data.inimigos) do
  if not selected or entry.pasta==selected then
   count=count+1
   local row=make("Frame",{Size=UDim2.new(1,-5,0,56),BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=count},list);round(row)
   local iconColor=C.cyan
   for _,f in ipairs(data.pastas) do if f.id==entry.pasta then iconColor=R.corInimigo(f.cor) end end
   if entry.foto and entry.foto~="" then
    make("ImageLabel",{Position=UDim2.fromOffset(6,7),Size=UDim2.fromOffset(40,40),Image=R.foto(entry.foto),ScaleType=Enum.ScaleType.Fit,BackgroundColor3=iconColor,BorderSizePixel=0},row)
   else make("TextLabel",{Position=UDim2.fromOffset(6,7),Size=UDim2.fromOffset(40,40),Text="INI",TextSize=13,Font=Enum.Font.GothamBold,TextColor3=C.white,BackgroundColor3=iconColor,BorderSizePixel=0},row) end
   local b=btn(row,entry.nome,UDim2.fromOffset(52,5),UDim2.new(1,-88,1,-10),function()
    if _G.Nexora_AbrirInimigo and _G.Nexora_AbrirInimigo(entry.id) then board.Visible=false else status.Text="Nao foi possivel abrir a ficha." end
   end)
   b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;b.BackgroundTransparency=1
   btn(row,"...",UDim2.new(1,-32,0,14),UDim2.fromOffset(26,28),function() opcoes(entry) end,3)
  end
 end
 if count==0 then make("TextLabel",{Size=UDim2.new(1,-4,0,40),Text="Nenhum inimigo nesta pasta",TextWrapped=true,TextSize=12,TextColor3=C.white,BackgroundTransparency=1},list) end
end
btn(board,"X",UDim2.new(1,-36,0,7),UDim2.fromOffset(26,26),function() board.Visible=false;fecharModal() end)
btn(board,"Criar inimigo",UDim2.fromOffset(12,42),UDim2.new(.5,-18,0,32),criarInimigo)
btn(board,"Criar pasta",UDim2.new(.5,6,0,42),UDim2.new(.5,-18,0,32),function() pastaDialog(nil) end)
local ini=btn(gui,"Ini",UDim2.new(1,-14,0,186),UDim2.fromOffset(46,46),function() abrir(not board.Visible) end,10)
ini.Name="BotaoIni";ini.AnchorPoint=Vector2.new(1,0)
local function layout()
 local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
 local compact=vp.X<900 or vp.Y<620
 local lado=compact and 38 or 54;local marg=compact and 10 or 14;local topo=compact and 12 or 18
 ini.Size=UDim2.fromOffset(lado,lado);ini.Position=UDim2.new(1,-marg,0,topo+4*(lado+10))
 scale.Scale=math.min(1,(vp.X-16)/650,(vp.Y-24)/430)
 ini.Visible=p:GetAttribute("NexoraPapel")=="Mestre"
 if not ini.Visible then board.Visible=false;fecharModal() end
end
abrir=function(value)
 if p:GetAttribute("NexoraPapel")~="Mestre" then return end
 if value==false then board.Visible=false;fecharModal();return end
 local ok,d=pcall(function() return get:InvokeServer() end)
 if not ok or type(d)~="table" or d.erro then return end
 data=d;board.Visible=true;refresh()
end
_G.Nexora_InimigosAbrir=abrir
layout()
p:GetAttributeChangedSignal("NexoraPapel"):Connect(layout)
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
UIS.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape and board.Visible then abrir(false) end end)
]=]})
table.insert(pacote,{nome="PistasGui",classe="LocalScript",destino="StarterPlayer/StarterPlayerScripts",preservar=false,fonte=[=[
-- Nexora V3.2 | LocalScript PistasGui em StarterPlayer > StarterPlayerScripts
-- O examinador usa uma copia LOCAL em WorldModel. Nenhuma rotacao e enviada ao servidor.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local CP=game:GetService("ContentProvider")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local old=pg:FindFirstChild("NexoraPistasGui");if old then old:Destroy() end
local function make(c,props,parent)
 local o=Instance.new(c);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local gui=make("ScreenGui",{Name="NexoraPistasGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=900,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
-- A biblioteca e apenas a fonte: nao desenhar copias extras no mapa.
local observed={}
local function observarBiblioteca(f)
 if f.Name~="Pistas" or observed[f] then return end
 observed[f]=true
 local function hide(o) if o:IsA("BasePart") then o.LocalTransparencyModifier=1 end end
 for _,o in ipairs(f:GetDescendants()) do hide(o) end
 f.DescendantAdded:Connect(hide)
end
local lib=workspace:FindFirstChild("Pistas");if lib then observarBiblioteca(lib) end
workspace.ChildAdded:Connect(observarBiblioteca)
local overlay=nil
local model=nil
local camera=nil
local viewport=nil
local drag=nil
local axis="Livre"
local orient=CFrame.new()
local pivotOffset=CFrame.new()
local radius=1
local zoom=1
local generation=0
local restoreMouse=nil
local buttons={}
local cc=Color3.fromRGB(0,224,255)
local function fechar()
 generation=generation+1;drag=nil
 if overlay then overlay:Destroy() end
 overlay=nil;model=nil;viewport=nil;camera=nil;buttons={}
 _G.Nexora_PistaAberta=false
 if restoreMouse then UIS.MouseBehavior=restoreMouse.behavior;UIS.MouseIconEnabled=restoreMouse.icon;restoreMouse=nil end
end
local function render()
 if not model or not viewport or not camera then return end
 -- O centro geometrico e a origem, mesmo quando o pivot original e deslocado.
 model:PivotTo(orient*pivotOffset)
 local size=viewport.AbsoluteSize
 local aspect=math.max(.1,(size.X or 1)/math.max(1,size.Y or 1))
 local half=math.rad(camera.FieldOfView/2)
 local limiting=math.min(half,math.atan(math.tan(half)*aspect))
 local distance=(radius/math.sin(limiting))*1.12*zoom
 camera.CFrame=CFrame.lookAt(Vector3.new(0,0,math.max(.1,distance)),Vector3.new(0,0,0))
 for name,b in pairs(buttons) do b.BackgroundColor3=name==axis and Color3.fromRGB(20,92,116) or Color3.fromRGB(24,34,60) end
end
local function button(parent,name,text,x,w,fn)
 local b=make("TextButton",{Name=name,Position=UDim2.new(x,0,1,-44),Size=UDim2.new(w,-4,0,32),Text=text,TextSize=12,TextColor3=Color3.fromRGB(235,243,255),BackgroundColor3=Color3.fromRGB(24,34,60),Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=905},parent)
 make("UICorner",{CornerRadius=UDim.new(0,7)},b);b.Activated:Connect(fn);return b
end
local function abrir(m)
 if typeof(m)~="Instance" or not m:IsA("Model") or m:GetAttribute("Pista")~=true then return false end
 local placed=workspace:FindFirstChild("OrdemPecas")
 if m.Parent~=placed then return false end
 local library=workspace:FindFirstChild("Pistas")
 local source=library and library:FindFirstChild(tostring(m:GetAttribute("TokenName") or ""))
 if not source then warn("[Nexora] Fonte da pista indisponivel.");return false end
 fechar()
 restoreMouse={behavior=UIS.MouseBehavior,icon=UIS.MouseIconEnabled}
 UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true
 _G.Nexora_PistaAberta=true
 overlay=make("TextButton",{Name="ExaminadorPista",Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(3,6,14),BackgroundTransparency=.12,BorderSizePixel=0,ZIndex=901},gui)
 local box=make("Frame",{Name="PistaPainel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-20,1,-20),BackgroundColor3=Color3.fromRGB(8,11,22),BorderSizePixel=0,ZIndex=902},overlay)
 make("UISizeConstraint",{MaxSize=Vector2.new(1100,820)},box)
 make("UICorner",{CornerRadius=UDim.new(0,12)},box)
 make("UIStroke",{Color=cc,Thickness=1.5},box)
 make("TextLabel",{Name="NomePista",Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-70,0,26),Text=m:GetAttribute("NomeToken") or source.Name,TextTruncate=Enum.TextTruncate.AtEnd,TextSize=17,Font=Enum.Font.GothamBold,TextColor3=cc,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=904},box)
 local close=make("TextButton",{Name="FecharPista",Position=UDim2.new(1,-44,0,8),Size=UDim2.fromOffset(36,36),Text="X",TextSize=20,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(24,34,60),BorderSizePixel=0,ZIndex=907},box)
 close.Activated:Connect(fechar)
 viewport=make("ViewportFrame",{Name="PistaViewport",Position=UDim2.fromOffset(10,46),Size=UDim2.new(1,-20,1,-104),BackgroundColor3=Color3.fromRGB(12,17,28),BorderSizePixel=0,Ambient=Color3.fromRGB(175,185,210),LightColor=Color3.fromRGB(255,244,225),LightDirection=Vector3.new(-1,-1,-.6),Active=true,ZIndex=903},box)
 local world=make("WorldModel",{Name="PistaMundoLocal"},viewport)
 model=source:Clone()
 if model:IsA("BasePart") then local wrap=Instance.new("Model");model.Parent=wrap;wrap.PrimaryPart=model;model=wrap end
 for _,o in ipairs(model:GetDescendants()) do
  if o:IsA("LuaSourceContainer") or o:IsA("ClickDetector") or o:IsA("ProximityPrompt") or o:IsA("Sound") then o:Destroy()
  elseif o:IsA("BasePart") then
   o.LocalTransparencyModifier=0;o.Anchored=true;o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
   if o:IsA("MeshPart") then pcall(function() o.RenderFidelity=Enum.RenderFidelity.Precise end) end
  end
 end
 local ok,cf,size=pcall(function() return model:GetBoundingBox() end)
 if not ok or size.Magnitude<=0 or size.Magnitude~=size.Magnitude then fechar();return false end
 radius=math.max(.05,size.Magnitude/2)
 pivotOffset=cf:ToObjectSpace(model:GetPivot())
 model.Parent=world
 camera=make("Camera",{FieldOfView=40},viewport);viewport.CurrentCamera=camera
 axis="Livre";orient=CFrame.new();zoom=1
 for i,name in ipairs({"Livre","X","Y","Z"}) do
  local selected=name
  buttons[name]=button(box,"EixoPista_"..name,name,(i-1)*.14,.14,function() axis=selected;render() end)
 end
 button(box,"PistaZoomMais","+",.56,.10,function() zoom=math.clamp(zoom-.15,.4,3);render() end)
 button(box,"PistaZoomMenos","−",.66,.10,function() zoom=math.clamp(zoom+.15,.4,3);render() end)
 button(box,"PistaReset","Repor",.76,.24,function() orient=CFrame.new();zoom=1;render() end)
 viewport.InputBegan:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
   drag={input=input,last=input.Position,touch=input.UserInputType==Enum.UserInputType.Touch}
  end
 end)
 viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
 render()
 -- Preload conserva meshes/texturas; usa geracao para nao interferir em outro exame.
 local gen=generation;local clone=model
 task.spawn(function()
  pcall(function() CP:PreloadAsync({clone}) end)
  if gen==generation and clone==model then render() end
 end)
 return true
end
UIS.InputChanged:Connect(function(input)
 if not overlay then return end
 if input.UserInputType==Enum.UserInputType.MouseWheel then zoom=math.clamp(zoom-input.Position.Z*.1,.4,3);render();return end
 if not drag then return end
 if drag.touch and input~=drag.input then return end
 if input.UserInputType~=Enum.UserInputType.MouseMovement and input.UserInputType~=Enum.UserInputType.Touch then return end
 local delta=input.Position-drag.last;drag.last=input.Position
 local dx,dy=delta.X*.009,delta.Y*.009
 local rotation
 if axis=="X" then rotation=CFrame.Angles(dy,0,0)
 elseif axis=="Y" then rotation=CFrame.Angles(0,dx,0)
 elseif axis=="Z" then rotation=CFrame.Angles(0,0,dx+dy)
 else rotation=CFrame.Angles(dy,dx,0) end
 orient=rotation*orient;render()
end)
UIS.InputEnded:Connect(function(input)
 if drag and (input==drag.input or (not drag.touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then drag=nil end
end)
UIS.InputBegan:Connect(function(input)
 if overlay and input.KeyCode==Enum.KeyCode.Escape then fechar() end
end)
_G.Nexora_VerPista=abrir
_G.Nexora_FecharPista=fechar
script.Destroying:Connect(function() fechar();_G.Nexora_VerPista=nil;_G.Nexora_FecharPista=nil end)
print("[Nexora] PistasGui V3.2 pronto")
]=]})
table.insert(pacote,{nome="TokenGui",classe="LocalScript",destino="StarterPlayer/StarterPlayerScripts",preservar=false,fonte=[=[
-- Nexora V3.1 - pacote completo
--[[
TIPO: LocalScript
ONDE: StarterPlayer > StarterPlayerScripts
NOME: TokenGui
Board, selecao, imagem/Model, arrasto mouse/camera e redimensionamento. Grade interna: nao depende do UI_Kit.
Substitua o conteudo inteiro; nao mantenha copias de versoes anteriores.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function log(txt)
	print("[OrdemP] TokenGui: " .. tostring(txt))
end

--==============================================================
-- CORES
--==============================================================
local COR = {
	fundo = Color3.fromRGB(8, 11, 22),
	painel = Color3.fromRGB(13, 19, 34),
	card = Color3.fromRGB(18, 26, 46),
	card2 = Color3.fromRGB(23, 33, 58),
	borda = Color3.fromRGB(42, 62, 104),
	ciano = Color3.fromRGB(0, 224, 255),
	roxo = Color3.fromRGB(148, 92, 255),
	branco = Color3.fromRGB(232, 240, 255),
	fraco = Color3.fromRGB(140, 160, 196),
	ok = Color3.fromRGB(60, 230, 150),
	ruim = Color3.fromRGB(255, 84, 112),
	bolinha = Color3.fromRGB(14, 112, 56),   -- preta/verde do token revelado
	luz = Color3.fromRGB(205, 235, 255),     -- cone de luz
}

local function criar(classe,props,pai)
 local obj=Instance.new(classe)
 if obj:IsA("BasePart") and props and props.CanCollide~=nil then obj.CanCollide=props.CanCollide end
 for k,v in pairs(props or {}) do if k~="CanCollide" then obj[k]=v end end
 if pai then obj.Parent=pai end
 return obj
end

local function canto(raio, pai)
	return criar("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end

--==============================================================
-- TEXTURA DAS IMAGENS
-- No jogo publicado, ID de ADESIVO nao carrega em ImageLabel
-- com "rbxassetid". Entao o cartao usa o thumbnail do asset,
-- que sempre aparece. A imagem no mapa usa rbxassetid (recorte
-- limpo); se nao carregar, cai no thumbnail.
--==============================================================
local cacheTextura = {}

local function thumbDe(num)
	return "rbxthumb://type=Asset&id=" .. tostring(num) .. "&w=420&h=420"
end

local function texturaDe(idOuNome, aplicar)
	local num = tostring(idOuNome or ""):match("(%d+)")
	if not num then
		aplicar("")
		return
	end
	local cache = cacheTextura[num]
	if cache ~= nil then
		aplicar(cache)
		return
	end
	local url = "rbxassetid://" .. num
	task.spawn(function()
		local boa = url
		local okPreload = pcall(function()
			local probe = Instance.new("ImageLabel")
			probe.Name = "NexoraProbe"
			probe.Size = UDim2.fromOffset(8, 8)
			probe.BackgroundTransparency = 1
			probe.Visible = false
			probe.Image = url
			probe.Parent = playerGui
			local carregou = false
			ContentProvider:PreloadAsync({ probe }, function(_, status)
				if status == Enum.AssetFetchStatus.Success then
					carregou = true
				end
			end)
			probe:Destroy()
			if not carregou then
				boa = thumbDe(num)
			end
		end)
		if not okPreload then
			boa = thumbDe(num)
		end
		cacheTextura[num] = boa
		pcall(function()
			aplicar(boa)
		end)
	end)
end

--==============================================================
-- ESPERA O SERVIDOR
--==============================================================
local remotes = ReplicatedStorage:WaitForChild("OrdemRemotes", 25)
if not remotes then
	log("PAROU: pasta OrdemRemotes nao existe (ligue o TokenServer)")
	return
end

local pecaControl = remotes:WaitForChild("PecaControl", 15)
local getDados = remotes:WaitForChild("GetPecaDados", 15)
local pecaAviso = remotes:WaitForChild("PecaAviso", 15)

if not (pecaControl and getDados and pecaAviso) then
	log("PAROU: PecaControl / GetPecaDados nao existem (TokenServer desligado?)")
	return
end

local pecasFolder = workspace:WaitForChild("OrdemPecas", 20)
if not pecasFolder then
	log("PAROU: Workspace.OrdemPecas nao existe")
	return
end

log("remotes e OrdemPecas encontrados")

--==============================================================
-- ESTADO
--==============================================================
local dados = {
	papel = "Player",
	id = "",
	imagens = {},
 tokens = {},
	pastas = {},
	mapa = {},
	objetos = {},
}
local CORES_PASTAS={
 {"Vermelho",220,45,65},{"Roxo",148,92,255},{"Amarelo Dourado",224,178,42},
 {"Cinza",140,150,165},{"Branca",238,244,255},{"Laranja",240,130,45},
 {"Verde",52,196,120},{"Azul",45,140,240},{"Rosa",236,110,170},
 {"Marrom",150,96,62},{"Turquesa",40,200,200},{"Preta",26,30,42}}
local function corPasta(nome)
 for _,v in ipairs(CORES_PASTAS) do if v[1]==nome then return Color3.fromRGB(v[2],v[3],v[4]) end end
 return COR.card
end
local abrirSeletorCor=function() end
local souMestre = false
local minhaId = ""
local pastaAtual = "TODAS"
local cliquePista=nil
local modo = nil            -- nil | "revelar" | "apagar" | "redim" | "luz"
local selecionarRemote = remotes:WaitForChild("SelecionarToken",25)
if not selecionarRemote then warn("[OrdemP] TokenGui: falta SelecionarToken. Atualize TokenServer.");return end
local selecionada = nil
local function selecionarToken(m)
 local ok,livre=pcall(function() return selecionarRemote:InvokeServer(m) end)
 if ok and livre then selecionada=m; return true end
 log(ok and "token ocupado ou sem permissao" or ("erro ao selecionar: "..tostring(livre)))
 return false
end
local visuais = {}          -- [Model] = visual
local donoDoVisual = {}     -- [BasePart] = Model
local arrastando = nil
local alcaArrasto = nil

local pastaVisual = criar("Folder", { Name = "NexoraVisualTokens" })
pastaVisual.Parent = workspace

--==============================================================
-- PARTICULAS DE TELA / BOARD
--==============================================================
local anterior=playerGui:FindFirstChild("NexoraTokenGui")
if anterior then anterior:Destroy() end
local gui = criar("ScreenGui", {
	Name = "NexoraTokenGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 215,
})
gui.Parent = playerGui

local guideOverlay=nil
local painel = criar("Frame", {
	Name = "Board",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.fromOffset(600, 300),
	BackgroundColor3 = COR.fundo,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
canto(12, painel)
criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.35 }, painel)
criar("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8),
	PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, painel)

local escala = criar("UIScale", { Scale = 1 }, painel)

-- cabecalho -----------------------------------------------------
criar("TextLabel", {
	Name = "Titulo",
	Position = UDim2.fromOffset(2, 0),
	Size = UDim2.fromOffset(80, 20),
	BackgroundTransparency = 1,
	Text = "TOKENS",
	TextColor3 = COR.ciano,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, painel)

local contador = criar("TextLabel", {
	Name = "Contador",
	Position = UDim2.fromOffset(70, 1),
	Size = UDim2.fromOffset(150, 18),
	BackgroundTransparency = 1,
	Text = "0 no mapa",
	TextColor3 = COR.fraco,
	TextSize = 10,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
}, painel)

local btnFechar = criar("TextButton", {
	Name = "X",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, -1),
	Size = UDim2.fromOffset(22, 22),
	BackgroundColor3 = COR.card,
	Text = "X",
	TextColor3 = COR.branco,
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, painel)
canto(6, btnFechar)

-- abas ----------------------------------------------------------
local abas = criar("ScrollingFrame", {
	Name = "Abas",
	Position = UDim2.fromOffset(0, 28),
	Size = UDim2.new(0, 120, 1, -62),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 0,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ClipsDescendants = true,
}, painel)
criar("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, abas)

-- grade ---------------------------------------------------------
local grade = criar("ScrollingFrame", {
	Name = "Grade",
	Position = UDim2.fromOffset(128, 28),
	Size = UDim2.new(1, -274, 1, -62),
	BackgroundColor3 = COR.painel,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = COR.borda,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ClipsDescendants = true,
}, painel)
canto(8, grade)
criar("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4),
	PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, grade)
criar("UIGridLayout", { CellSize = UDim2.fromOffset(50, 50), CellPadding = UDim2.fromOffset(4, 4),
	SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 4 }, grade)

-- coluna de acoes ------------------------------------------------
local btnAcao = {}
local acoes = {
	{ chave = "revelar", texto = "Revelar", cor = COR.ciano },
	{ chave = "apagar", texto = "Apagar", cor = COR.ruim },
	{ chave = "redim", texto = "Redimensionar", cor = COR.roxo },
}

for i, a in ipairs(acoes) do
	local b = criar("TextButton", {
		Name = "B_" .. a.chave,
		Position = UDim2.new(1, -138, 0, 50 + (i - 1) * 26),
		Size = UDim2.fromOffset(138, 22),
		BackgroundColor3 = COR.card,
		Text = a.texto,
		TextColor3 = COR.branco,
		TextSize = 11,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, painel)
	canto(6, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.3 }, b)
	btnAcao[a.chave] = b
end

-- rodape ---------------------------------------------------------
local btnCriar = criar("TextButton", {
	Name = "Criar",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundColor3 = COR.ciano,
	Text = "Adicionar",
	TextColor3 = COR.fundo,
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, painel)
canto(6, btnCriar)

-- botao Tkn ------------------------------------------------------
local btnTkn = criar("TextButton", {
	Name = "BotaoTkn",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 138),
	Size = UDim2.fromOffset(50, 50),
	BackgroundColor3 = COR.painel,
	BackgroundTransparency = 0.05,
	Text = "Tkn",
	TextColor3 = COR.branco,
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
}, gui)
canto(25, btnTkn)
criar("UIStroke", { Color = COR.ciano, Thickness = 2, Transparency = 0.25 }, btnTkn)

local btnCam=criar("TextButton",{Name="BotaoCam",AnchorPoint=Vector2.new(1,0),Text="Cam",Size=UDim2.fromOffset(54,54),BackgroundColor3=COR.painel,TextColor3=COR.branco,TextSize=13,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=10,Visible=false},gui)
canto(27,btnCam);criar("UIStroke",{Color=COR.ciano,Thickness=2,Transparency=.25},btnCam)
btnCam.Activated:Connect(function()
 if _G.Nexora_CamClique then _G.Nexora_CamClique() else warn("[Nexora] Instale CamGui e CamServer da V3.1.") end
end)
local function ajustarTamanhos()
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local largura = vp.X
	-- celular = tela baixa ou estreita (nao depende so do TouchEnabled)
	local celular = (vp.X < 900) or (vp.Y < 620)
	if celular then
		local s = math.min(vp.Y / 600, vp.X / 900)
		escala.Scale = math.min(0.86,math.max(0.3,(vp.X-16)/600),math.max(0.3,(vp.Y-90)/300))
	else
		escala.Scale = 1
	end
	-- mesmas medidas do Clima e do Fic (38 no celular, 46 no PC)
	local lado = celular and 38 or 54
	local marg = celular and 10 or 14
	local topo = celular and 12 or 18
	btnCam.Size=UDim2.fromOffset(lado,lado)
 btnCam.Position=UDim2.new(1,-marg,0,topo+3*(lado+10))
 btnCam.TextSize=celular and 11 or 13
 btnTkn.TextSize=celular and 11 or 13
 btnTkn.Size = UDim2.fromOffset(lado, lado)
	btnTkn.Position = UDim2.new(1, -marg, 0, topo + 2 * (lado + 10))
	local c = btnTkn:FindFirstChildOfClass("UICorner")
	if c then c.CornerRadius = UDim.new(1, 0) end
end

task.spawn(function()
	local cam = workspace.CurrentCamera
	while cam == nil do
		task.wait(0.2)
		cam = workspace.CurrentCamera
	end
	ajustarTamanhos()
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarTamanhos)
end)


local btnLimpar=criar("TextButton",{Name="LimparMapa",Text="Limpar",Position=UDim2.new(1,-138,0,138),Size=UDim2.fromOffset(138,26),BackgroundColor3=COR.card,TextColor3=COR.ruim,TextSize=12,Font=Enum.Font.GothamBold,BorderSizePixel=0,Visible=false},painel);canto(6,btnLimpar)
btnLimpar.Activated:Connect(function()
 if not souMestre then return end
 if gui:FindFirstChild("ConfirmarLimparMapa") then return end
 local overlay=criar("TextButton",{Name="ConfirmarLimparMapa",Size=UDim2.fromScale(1,1),Text="",BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.35,AutoButtonColor=false,ZIndex=120},gui)
 local box=criar("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,0,174),BackgroundColor3=COR.painel,ZIndex=121},overlay);canto(10,box)
 criar("UISizeConstraint",{MaxSize=Vector2.new(430,174)},box)
 criar("TextLabel",{Position=UDim2.fromOffset(14,14),Size=UDim2.new(1,-28,0,86),Text="Apagar todos os tokens e modelos colocados no mapa?\nEsta acao nao pode ser desfeita.",TextWrapped=true,TextSize=16,TextColor3=COR.branco,BackgroundTransparency=1,ZIndex=122},box)
 for i,label in ipairs({"Cancelar","Confirmar"}) do
  local btn=criar("TextButton",{Name="Limpar_"..label,Text=label,Position=UDim2.new((i-1)*.5,12,1,-56),Size=UDim2.new(.5,-24,0,40),BackgroundColor3=COR.card,TextColor3=i==2 and COR.ruim or COR.branco,TextSize=14,ZIndex=122},box);canto(6,btn)
  btn.Activated:Connect(function() if i==2 then pecaControl:FireServer("limparMapa",true) end;overlay:Destroy() end)
 end
end)
RunService.RenderStepped:Connect(function() btnLimpar.Visible=souMestre end)

-- borda de selecao + alcas ----------------------------------------
local selBorda = criar("Frame", {
	Name = "Selecao",
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 5,
}, gui)
criar("UIStroke", { Color = COR.ciano, Thickness = 2, Transparency = 0.1 }, selBorda)

-- Quatro bolinhas: topo, base, direita e esquerda. Sem setas nem cantos.
local SINAIS_ALCA={{0,-1},{0,1},{1,0},{-1,0}}
local alcas={}
for i=1,4 do
 local al=criar("TextButton",{
  Name="BolinhaRedim"..i,Size=UDim2.fromOffset(28,28),
  BackgroundTransparency=1,Text="",AutoButtonColor=false,
  BorderSizePixel=0,Visible=false,ZIndex=8,
 },gui)
 local disco=criar("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(16,16),BackgroundColor3=COR.ciano,BorderSizePixel=0,ZIndex=9},al)
 criar("UICorner",{CornerRadius=UDim.new(1,0)},disco)
 criar("UIStroke",{Color=COR.fundo,Thickness=2},disco)
 alcas[i]=al
end

--==============================================================
-- DADOS
--==============================================================
local atualizarGrade
local atualizarAbas
local atualizarContador
local pontoNaFrente
local abrirMenuPasta
local abrirNovaPasta
local abrirMini
local fecharMini
local atualizarMini
local arrasteBoard          -- arrastar imagem do board pro mapa
local pontoSolta            -- onde o mouse soltou (chao)
local formulario
local mini, miniAlvo, miniDrag
local miniFiltro = "TODAS"
local miniAba, miniAbas, miniGrade

local function limparId(t)
	local s = tostring(t or "")
	local melhor = nil
	for num in string.gmatch(s, "%d+") do
		if #num >= 5 and #num <= 18 then
			if not melhor or #num > #melhor then melhor = num end
		end
	end
	return melhor
end

local avisoMapa=criar("TextLabel",{Name="AvisoMapa",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-18),Size=UDim2.new(1,-120,0,54),Text="",TextWrapped=true,TextSize=14,Font=Enum.Font.GothamBold,TextColor3=COR.branco,BackgroundColor3=COR.painel,Visible=false,ZIndex=88},gui);canto(8,avisoMapa)
local versaoAviso=0
local function mostrarAvisoMapa(texto)
 versaoAviso=versaoAviso+1;local v=versaoAviso
 avisoMapa.Text=texto;avisoMapa.Visible=true
 task.delay(5,function() if versaoAviso==v then avisoMapa.Visible=false end end)
end

local function aplicarDados(d)
	if type(d) ~= "table" then return end
 if d.erro then mostrarAvisoMapa(d.erro);warn("[OrdemP] "..d.erro);return end
 if d.aviso then mostrarAvisoMapa(d.aviso);return end
 if d.imagens==nil and d.objetos==nil and d.papel==nil then return end
	dados = d
	souMestre = (d.papel == "Mestre")
	minhaId = tostring(d.id or "")
	if d.imagens == nil then d.imagens = {} end
 if d.tokens == nil then d.tokens = {} end
	if d.pastas == nil then d.pastas = {} end
	if d.mapa == nil then d.mapa = {} end
	if d.objetos == nil then d.objetos = {} end
	btnTkn.Visible = (d.papel == "Mestre" or d.papel == "Player")
 btnCam.Visible=btnTkn.Visible
	btnAcao.revelar.Visible = souMestre
	atualizarAbas()
	atualizarGrade()
	atualizarContador()
end

local function pedirDados()
	task.spawn(function()
		local ok, d = pcall(function() return getDados:InvokeServer() end)
		if ok and type(d) == "table" then
			aplicarDados(d)
		else
			log("GetPecaDados falhou: " .. tostring(d))
		end
	end)
end

atualizarContador = function()
	local n = 0
	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then n = n + 1 end
	end
	contador.Text = n .. " no mapa"
end

atualizarAbas = function()
	for _, c in ipairs(abas:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end

	local lista = { "TODAS", "3DModelos", "Pistas" }
	for _, n in ipairs(dados.pastas) do
		table.insert(lista, n)
	end

	for i, nome in ipairs(lista) do
		local ativo = (pastaAtual == nome)
		local b = criar("TextButton", {
			Name = "Aba_" .. i,
			Size = UDim2.fromOffset(116, 26),
			BackgroundColor3 = (nome=="TODAS" or nome=="3DModelos" or nome=="Pistas") and Color3.fromRGB(0,0,0) or corPasta((dados.cores or {})[nome]),
			Text = nome=="TODAS" and "Todos" or (nome=="3DModelos" and "Modelos" or nome),
			TextColor3 = (dados.cores or {})[nome]=="Branca" and COR.fundo or COR.branco,
			TextSize = 10,
			Font = ativo and Enum.Font.GothamBold or Enum.Font.GothamMedium,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			LayoutOrder = i,
		}, abas)
		canto(5, b)
		criar("UIStroke", { Color = ativo and COR.ciano or COR.borda, Thickness = ativo and 2 or 1, Transparency = ativo and 0 or 0.4 }, b)

  if nome~="TODAS" and nome~="3DModelos" and nome~="Pistas" then
   b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd
   criar("UIPadding",{PaddingLeft=UDim.new(0,5),PaddingRight=UDim.new(0,24)},b)
   local dots=criar("TextButton",{Name="OpcoesPasta",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(24,26),Text="...",BackgroundColor3=COR.card2,TextColor3=COR.ciano,TextSize=13,BorderSizePixel=0,ZIndex=3},b)
   dots.Activated:Connect(function() abrirMenuPasta(nome) end)
  end

		b.Activated:Connect(function()
			pastaAtual = nome
			atualizarAbas()
			atualizarGrade()
		end)
	end

	local mais = criar("TextButton", {
		Name = "Nova",
		Size = UDim2.fromOffset(116, 26),
		BackgroundColor3 = COR.card2,
		Text = "+",
		TextColor3 = COR.ciano,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = 100,
	}, abas)
	canto(5, mais)
	mais.Activated:Connect(function() abrirNovaPasta() end)
end

atualizarGrade = function()
	for _, c in ipairs(grade:GetChildren()) do
		if c:IsA("TextButton") or c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
	end

	local mostrando = {}
 if pastaAtual=="3DModelos" or pastaAtual=="TODAS" then
  for _,nome in ipairs(dados.objetos or {}) do table.insert(mostrando,{id=nome,ref=nome,obj=true}) end
 end
 if pastaAtual=="Pistas" or pastaAtual=="TODAS" then
  for _,pista in ipairs(dados.pistas or {}) do
   table.insert(mostrando,{id=pista.id,ref=pista.id,nome=pista.nome,modelo=pista.modelo,obj=true,pista=true})
  end
 end
 for _,t in ipairs(dados.tokens or {}) do
  local pasta=dados.mapa[t.id]
  if pastaAtual=="TODAS" or pasta==pastaAtual then
   table.insert(mostrando,{id=t.frente1:match("(%d+)"),ref=t.id,nome=t.nome})
  end
 end

	if #mostrando == 0 then
		local vazio = criar("TextLabel", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			Text = (pastaAtual == "TODAS") and "sem tokens - clique em Adicionar" or "pasta vazia",
			TextColor3 = COR.fraco,
			TextSize = 10,
			Font = Enum.Font.Gotham,
		}, grade)
		return
	end

	for i, item in ipairs(mostrando) do
		local card = criar("Frame", {
			Name = "Card_" .. item.id,
			Size = UDim2.fromOffset(50, 50),
			BackgroundColor3 = COR.card,
			BorderSizePixel = 0,
			LayoutOrder = i,
			ClipsDescendants = true,
		}, grade)
		canto(6, card)
		criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.4 }, card)

		local foto = criar("ImageLabel", {
			Size = UDim2.new(1, -4, 1, -4),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			Image = item.obj and "" or thumbDe(item.id),
			ScaleType = Enum.ScaleType.Fit,
			Visible = true,
		}, card)
		-- se o thumbnail falhar, tenta o ID cru uma vez
		if item.obj then
   foto.Visible=false
   local vp=criar("ViewportFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1},card)
   local origem=workspace:FindFirstChild(item.pista and "Pistas" or "3DModelos")
   local original=origem and origem:FindFirstChild(item.modelo or item.ref)
   if original then
    local clone=original:Clone()
    if clone:IsA("BasePart") then local wrap=Instance.new("Model");clone.Parent=wrap;wrap.PrimaryPart=clone;clone=wrap end
    for _,o in ipairs(clone:GetDescendants()) do
     if o:IsA("LuaSourceContainer") then o:Destroy()
     elseif o:IsA("BasePart") then o.LocalTransparencyModifier=0 end
    end
    clone.Parent=vp
    local ok,cf,size=pcall(function() return clone:GetBoundingBox() end)
    if ok then
     local cam=criar("Camera",{},vp)
     cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(1,0.6,1).Unit*size.Magnitude*1.1,cf.Position)
     vp.CurrentCamera=cam
    end
   end
   criar("TextLabel",{Position=UDim2.new(0,0,1,-12),Size=UDim2.new(1,0,0,12),Text=item.nome or item.ref,TextSize=8,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=COR.branco,BackgroundColor3=COR.fundo,BackgroundTransparency=0.3},card)
  else
   foto.Image = thumbDe(item.id)
   foto.Size=UDim2.new(1,-4,1,-16)
   criar("TextLabel",{Position=UDim2.new(0,0,1,-13),Size=UDim2.new(1,0,0,13),Text=item.nome or "Token",TextSize=8,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=COR.branco,BackgroundColor3=COR.fundo,BackgroundTransparency=0.15},card)
  end

		local clicar = criar("TextButton", {
			Name = "Clicar",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, card)
		-- clicar NAO cria mais token: tem que ARRASTAR a imagem
		-- para o mapa e soltar onde quer o token
		clicar.InputBegan:Connect(function(inp)
   if item.pista and not souMestre then return end
			if inp.UserInputType ~= Enum.UserInputType.MouseButton1
				and inp.UserInputType ~= Enum.UserInputType.Touch then return end
			arrasteBoard = {
				ref = item.ref,
    obj = item.obj,pista=item.pista,
				id = item.id,
				x = inp.Position.X,
				y = inp.Position.Y,
				ativo = false,
			}
		end)

		local bPasta = criar("TextButton", {
			Name = "Pasta",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -1, 0, 1),
			Size = UDim2.fromOffset(15, 15),
			BackgroundColor3 = COR.fundo,
			BackgroundTransparency = 0.15,
			Text = "...",
			TextColor3 = COR.ciano,
			TextSize = 9,
			Font = Enum.Font.GothamBold,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, card)
		canto(4, bPasta)
		bPasta.Activated:Connect(function() abrirMenuPasta(item.ref) end)
	end
end

--==============================================================
-- MENUS DE PASTA
--==============================================================
local menu = nil
local function fecharMenu()
	if menu then menu:Destroy(); menu = nil end
end

local function painelMenu(titulo)
	fecharMenu()
	menu = criar("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(240, 176),
		BackgroundColor3 = COR.fundo,
		BorderSizePixel = 0,
		ZIndex = 50,
	}, gui)
	canto(10, menu)
	criar("UIStroke", { Color = COR.ciano, Thickness = 1.5, Transparency = 0.3 }, menu)
	criar("TextLabel", {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 20),
		BackgroundTransparency = 1,
		Text = titulo,
		TextColor3 = COR.ciano,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, menu)
	return menu
end

local function botaoMenu(pai, y, texto, cor, funcao)
	local b = criar("TextButton", {
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.new(1, -24, 0, 26),
		BackgroundColor3 = COR.card,
		Text = texto,
		TextColor3 = cor or COR.branco,
		TextSize = 11,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, pai)
	canto(6, b)
	criar("UIStroke", { Color = COR.borda, Thickness = 1, Transparency = 0.35 }, b)
	b.Activated:Connect(funcao)
	return b
end

abrirMenuPasta = function(id)
	-- id pode ser o ID de uma imagem ou o nome de uma pasta
	local ehPasta = false
	for _, n in ipairs(dados.pastas) do
		if n == id then ehPasta = true end
	end

	if ehPasta then
		local p = painelMenu("PASTA: " .. id)
		local campo = criar("TextBox", {
			Position = UDim2.fromOffset(12, 34),
			Size = UDim2.new(1, -24, 0, 26),
			BackgroundColor3 = COR.painel,
			Text = id,
			TextColor3 = COR.branco,
			TextSize = 11,
			Font = Enum.Font.Gotham,
			ClearTextOnFocus = false,
			BorderSizePixel = 0,
		}, p)
		canto(6, campo)
		criar("UIPadding", { PaddingLeft = UDim.new(0, 6) }, campo)

		botaoMenu(p, 66, "Renomear para o nome acima", COR.ciano, function()
			local novo = campo.Text
			pecaControl:FireServer("renomearPasta", id, novo)
			pastaAtual = novo
			fecharMenu()
		end)
		botaoMenu(p, 98, "Apagar pasta (os tokens ficam)", COR.ruim, function()
			pecaControl:FireServer("delFolder", id)
			if pastaAtual == id then pastaAtual = "TODAS" end
			fecharMenu()
		end)
		botaoMenu(p, 136, "Fechar", COR.fraco, fecharMenu)
		return
	end

	local p = painelMenu("OPCOES DO TOKEN")
 p.Size=UDim2.fromOffset(270,330)
 local content=criar("ScrollingFrame",{Position=UDim2.fromOffset(0,30),Size=UDim2.new(1,0,1,-64),CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=51},p)
 local isToken=false
 for _,t in ipairs(dados.tokens or {}) do if t.id==id then isToken=true end end
 local offset=0
 if isToken then
  botaoMenu(content,0,"Apagar token do board",COR.ruim,function() pecaControl:FireServer("deleteToken",id);fecharMenu() end)
  offset=32
 end
 botaoMenu(p,294,"Fechar",COR.fraco,fecharMenu)
	local y = offset
	local opcoes = { { "Sem pasta (Todas)", nil } }
	for _, n in ipairs(dados.pastas) do table.insert(opcoes, { n, n }) end

	for _, op in ipairs(opcoes) do
		botaoMenu(content, y, op[1], op[2] and COR.branco or COR.fraco, function()
			pecaControl:FireServer("assign", id, op[2])
			fecharMenu()
		end)
		y = y + 30
	end
	botaoMenu(content, y, "Nova pasta...", COR.ciano, function()
		abrirNovaPasta()
	end)
end

abrirSeletorCor=function(p,y,selected,onChange)
 for i,v in ipairs(CORES_PASTAS) do
  local nome=v[1]
  local b=criar("TextButton",{Name="CorPasta_"..nome,Position=UDim2.new(((i-1)%4)/4,12,0,y+math.floor((i-1)/4)*32),Size=UDim2.new(.25,-18,0,26),Text=selected==nome and "✓" or "",TextColor3=nome=="Branca" and COR.fundo or COR.branco,TextSize=13,BackgroundColor3=Color3.fromRGB(v[2],v[3],v[4]),BorderSizePixel=0,ZIndex=85},p);canto(4,b)
  b.Activated:Connect(function()
   onChange(nome)
   for _,c in ipairs(p:GetChildren()) do if c:IsA("TextButton") and c.Name:sub(1,9)=="CorPasta_" then c.Text=c==b and "✓" or "" end end
  end)
 end
end
abrirNovaPasta = function()
 local p=painelMenu("NOVA PASTA")
 p.Size=UDim2.fromOffset(280,240)
 local campo=criar("TextBox",{Name="NomeNovaPasta",Position=UDim2.fromOffset(12,38),Size=UDim2.new(1,-24,0,28),BackgroundColor3=COR.painel,Text="",PlaceholderText="nome da pasta",TextColor3=COR.branco,TextSize=11,ClearTextOnFocus=false,BorderSizePixel=0},p);canto(6,campo)
 local cor="Azul"
 abrirSeletorCor(p,76,cor,function(v) cor=v end)
 botaoMenu(p,176,"Criar",COR.ciano,function()
  local nome=campo.Text
  if nome and nome~="" then pecaControl:FireServer("newFolder",nome,cor);pastaAtual=nome end
  fecharMenu()
 end)
 botaoMenu(p,208,"Cancelar",COR.fraco,fecharMenu)
end

--==============================================================
-- VISUAL NO MAPA
--==============================================================
local function souDono(m)
 if m:GetAttribute("Pista")==true and not souMestre then return false end
 local donoLock=m:GetAttribute("SelecionadorId")
 if donoLock and donoLock~=player.UserId then return false end
	if souMestre then return true end
	local d = tonumber(m:GetAttribute("Dono"))
	if d == nil or d == 0 then return true end   -- token antigo, sem dono
	return d == player.UserId
end

local function visivel(m)
 if m:GetAttribute("Pista")==true then return true end
	if m:GetAttribute("Revelado") == true then return true end
	if m:GetAttribute("Dono") == player.UserId then return true end
	return souMestre
end

local function removerVisual(m)
	local v = visuais[m]
	if not v then return end
	for _, p in ipairs(v.partes) do
		donoDoVisual[p] = nil
	end
	if v.hit then v.hit:Destroy() end
 if v.raiz then v.raiz:Destroy() end
	if v.bola then v.bola:Destroy() end
	if v.luzPart then v.luzPart:Destroy() end
 if v.disco then v.disco:Destroy() end
	visuais[m] = nil
end

-- Estado visivel ao dono/Mestre: vermelho oculto, verde revelado, azul ocupado.
local function criarBolinha(m)
	local b = criar("Part", {
		Name = "Bolinha_" .. m.Name,
		Size = Vector3.new(0.42, 0.42, 0.42),
		Shape = Enum.PartType.Ball,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = COR.bolinha,
		Transparency = 1,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
	b.Parent = pastaVisual
	return b
end

-- SpotLight nativo: cone real de iluminacao, sem cilindros/PointLight.
local function anexarLuz(v)
 local foco=criar("Part",{Name="FocoSpot",Size=Vector3.new(0.1,0.1,0.1),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Transparency=1},pastaVisual)
 v.luzPart=foco
 v.luz=criar("SpotLight",{Name="ConeLighting",Face=Enum.NormalId.Front,Angle=180,Range=35,Brightness=2.5,Shadows=true,Color=COR.luz,Enabled=false},foco)
 if not v.pista then v.disco=criar("Part",{Name="PeCircular",Shape=Enum.PartType.Cylinder,Size=Vector3.new(0.12,0.6,0.6),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Material=Enum.Material.SmoothPlastic,Color=Color3.fromRGB(20,65,75),Transparency=0.2},pastaVisual) end
end

-- area de PEGAR do token = a imagem inteira (nao 90%).
-- o pe (disco circular de colisao) fica embaixo e NAO faz parte daqui:
-- clicar nele nao arrasta nada.
local function tamanhoHit(w, h)
	return Vector3.new(math.max(0.05, w + 0.06), math.max(0.05, h + 0.06), 0.25)
end

local function cloneComoModel(original)
 local clone=original:Clone()
 if clone:IsA("BasePart") then
  local wrapper=Instance.new("Model");wrapper.Name=clone.Name
  clone.Parent=wrapper;wrapper.PrimaryPart=clone
  return wrapper
 end
 return clone
end
local function acharModelo(nome,pista)
 local pasta = workspace:FindFirstChild(pista and "Pistas" or "3DModelos")
 return pasta and pasta:FindFirstChild(tostring(nome))
end
local function criarVisual(m)
	local tipo = m:GetAttribute("Tipo")
	local v = { tipo = tipo, pista = m:GetAttribute("Pista")==true, partes = {}, raiz = nil, base = nil, img = nil, modelo = nil, luz = nil }

	if tipo == "obj" then
		local original = acharModelo(m:GetAttribute("TokenName"),m:GetAttribute("Pista")==true)
		if not original then
			v.raiz = criar("Model", { Name = "FaltaModelo" })
			v.raiz.Parent = pastaVisual
			visuais[m] = v
			return v
		end

		local clone = cloneComoModel(original)
		clone.Name = "Vis_" .. m.Name
		v.modelo = clone
		v.raiz = clone

		for _, p in ipairs(clone:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = true
    p.LocalTransparencyModifier=0
				p.CanCollide = false
				p.CanTouch = false
				p.CastShadow = false
				p.CanQuery = m:GetAttribute("Pista")~=true
    if p:IsA("MeshPart") then pcall(function() p.RenderFidelity=Enum.RenderFidelity.Precise end) end
				donoDoVisual[p] = m
				table.insert(v.partes, p)
			elseif p:IsA("LuaSourceContainer") or p:IsA("ClickDetector") then
				p:Destroy()
			end
		end

		local ok, cf, size = pcall(function() return clone:GetBoundingBox() end)
		if ok and size.X > 0 then
			v.tam0 = size
   v.escalaOriginal=clone:GetScale()
   v.offsetPivot=cf:ToObjectSpace(clone:GetPivot())
   v.rot0=cf.Rotation
		end
		clone.Parent = pastaVisual
  -- Area clicavel propria: Models sem geometria opaca tambem podem ser pegos.
  v.hit=criar("Part",{Name="HitModel_"..m.Name,Size=ok and size or Vector3.new(2,2,2),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=true,Transparency=1},pastaVisual)
  donoDoVisual[v.hit]=m; table.insert(v.partes,v.hit)
		v.nome = m.Name
		if m:GetAttribute("Pista")~=true then v.bola = criarBolinha(m) end
		anexarLuz(v)
		visuais[m] = v
		return v
	end

	-- imagem: parte transparente + decal, e uma hitbox 10% menor
	local w = tonumber(m:GetAttribute("W")) or 2.6
	local h = tonumber(m:GetAttribute("H")) or 3.8
	local id = tostring(m:GetAttribute("ImageId") or ""):match("(%d+)") or ""

	local img = criar("Part", {
		Name = "Img_" .. m.Name,
		Size = Vector3.new(w, h, 0.06),
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Transparency = 1,
		Material = Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
 local d1 = criar("Decal", { Face = Enum.NormalId.Front, Texture = "" }, img)
 local d2 = criar("Decal", { Face = Enum.NormalId.Back, Texture = "" }, img)
 v.frenteDecal=d1;v.costasDecal=d2

	local hit = criar("Part", {
		Name = "Hit_" .. m.Name,
		Size = tamanhoHit(w, h),
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = true,
		CastShadow = false,
		Transparency = 1,
		Material = Enum.Material.SmoothPlastic,
	})

	v.img = img
	v.hit = hit
	v.raiz = img
	v.nome = m.Name
	v.imgId = tostring(m:GetAttribute("ImageId") or "")
	v.bola = criarBolinha(m)
	anexarLuz(v)

	donoDoVisual[hit] = m
	table.insert(v.partes, hit)
	table.insert(v.partes, img)

	img.Parent = pastaVisual
	hit.Parent = pastaVisual
	visuais[m] = v
	return v
end

--==============================================================
-- POSICAO / RAIOS
--==============================================================
-- altura do chao/piso NAQUELE ponto.
-- Antes o raio comecava 60 studs ACIMA da referencia: dentro de uma casa
-- ele acertava o TELHADO primeiro e o token ia parar no teto. Agora o raio
-- comeca logo acima da altura do token (dentro do comodo) e, se ainda
-- pegar uma laje acima da referencia, procura o piso por baixo dela.
local function raioChao(x, z, yInicio)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { pastaVisual, pecasFolder }
	params.IgnoreWater = true
	local r = workspace:Raycast(Vector3.new(x, yInicio, z), Vector3.new(0, -900, 0), params)
	if r then return r.Position.Y end
	return nil
end

local function chaoDe(x, z, yRef)
	-- comeca praticamente na altura do token: assim o raio nasce DENTRO do
	-- comodo e acha o piso, em vez de bater no telhado por cima
	local y0 = yRef + 0.2
	local y = raioChao(x, z, y0)
	if y and y > yRef + 2.5 then
		-- bateu em teto/laje acima de onde o token esta: desce a partir
		-- da propria altura dele pra achar o piso do comodo
		local y2 = raioChao(x, z, yRef - 0.3)
		if y2 then y = y2 end
	end
	return y
end

local function peDaPeca(m)
	local base = m:FindFirstChild("Base")
	local corpo = m:FindFirstChild("Corpo")
	if base then
		return Vector3.new(base.Position.X, base.Position.Y + (m:GetAttribute("Invertido")==true and 1 or -1)*(tonumber(m:GetAttribute("BaseAlt")) or 0.12)/2, base.Position.Z)
	elseif corpo then
		return Vector3.new(corpo.Position.X, corpo.Position.Y - corpo.Size.Y / 2, corpo.Position.Z)
	end
	return Vector3.new(0, 0, 0)
end

pontoNaFrente = function()
	local cam = workspace.CurrentCamera
	local olhar = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	if olhar.Magnitude < 0.01 then olhar = Vector3.new(0, 0, -1) end
	local alvo = cam.CFrame.Position + olhar.Unit * 14
	local y = chaoDe(alvo.X, alvo.Z, cam.CFrame.Position.Y)
	return Vector3.new(alvo.X, y or cam.CFrame.Position.Y, alvo.Z)
end

local function tokenNoPonto(x,y)
 local cam=workspace.CurrentCamera;if not cam then return nil end
 local ray=cam:ViewportPointToRay(x,y)
  -- Precise projected quadrilateral of hitbox is handled by ray/OBB slabs.
 local best,bestPoint,bestT=nil,nil,math.huge
 for m,v in pairs(visuais) do
  local hit=v.hit
  if hit and hit.Parent and visivel(m) then
   local localO=hit.CFrame:PointToObjectSpace(ray.Origin)
   local localD=hit.CFrame:VectorToObjectSpace(ray.Direction)
   local enter,leave=0,math.huge
   for _,k in ipairs({"X","Y","Z"}) do
    local half=hit.Size[k]/2;local o,d=localO[k],localD[k]
    if math.abs(d)<1e-7 then if math.abs(o)>half then enter=math.huge;leave=-math.huge;break end
    else
     local t0,t1=(-half-o)/d,(half-o)/d
     if t0>t1 then t0,t1=t1,t0 end
     enter=math.max(enter,t0);leave=math.min(leave,t1)
    end
   end
   if enter<=leave and enter<bestT then best,bestT=m,enter;bestPoint=ray.Origin+ray.Direction*enter end
  end
 end
 return best,bestPoint
end

local function pontoNoPlano(x, y, plano)
	local cam = workspace.CurrentCamera
	local raio = cam:ViewportPointToRay(x, y)
	local den = raio.Direction:Dot(plano.n)
	if math.abs(den) < 1e-5 then return nil end
	local t = (plano.p - raio.Origin):Dot(plano.n) / den
	if t <= 0 then return nil end
	return raio.Origin + raio.Direction * t
end

local function novoGrid(excluir,cliente)
 local grid={celulas={},contador=0,excluir=excluir,passo=0.5,altura=2.5,margem=0.03}
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude
 rp.RespectCanCollide=true;rp.IgnoreWater=true
 local op=OverlapParams.new();op.FilterType=Enum.RaycastFilterType.Exclude;op.RespectCanCollide=true
 local probe=Instance.new("Part")
 probe.Name=cliente and "NexoraGridProbeLocal" or "NexoraGridProbeServer";probe.Anchored=true;probe.CanCollide=false
 probe.CanTouch=false;probe.CanQuery=false;probe.Transparency=1
 probe.Parent=workspace
 grid.probe=probe
 function grid:params()
  local list=self.excluir();table.insert(list,self.probe)
  rp.FilterDescendantsInstances=list;op.FilterDescendantsInstances=list
  return rp,op
 end
 function grid:chave(p)
  return math.floor(p.X/self.passo)..":"..math.floor(p.Z/self.passo)..":"..math.floor(p.Y/0.5)
 end
 function grid:anotar(p,valido)
  self.contador=self.contador+1
  -- Limita memoria; reconsulta os pontos em cada uso para mapas dinamicos.
  if self.contador>2048 then self.celulas={};self.contador=0 end
  self.celulas[self:chave(p)]={p=p,valido=valido,t=os.clock()}
 end
 function grid:piso(x,z,y)
  local params,over=self:params()
  local footprint=Vector3.new(.6,.12,.6)
  -- Nunca inicia a busca dentro do degrau: levanta o volume ate estar livre.
  -- O cast descendente do pe encontra o TOPO, nao o piso sob a escada.
  for i=0,20 do
   local lifted=y+.08+i*(self.altura/20)
   self.probe.Shape=Enum.PartType.Cylinder
   self.probe.Size=Vector3.new(.12,.6,.6)
   self.probe.CFrame=CFrame.new(x,lifted+.06,z)*CFrame.Angles(0,0,math.pi/2)
   local occupied=false
   for _,part in ipairs(workspace:GetPartsInPart(self.probe,over)) do
    if part.CanCollide then occupied=true;break end
   end
   if not occupied then
    local hit=workspace:Blockcast(CFrame.new(x,lifted+.06,z),footprint,Vector3.new(0,-(lifted-y+self.altura+.25),0),params)
    if hit and hit.Normal.Y>=.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then
     local supportY=lifted-hit.Distance
     return Vector3.new(x,supportY,z)
    end
    -- Cast iniciado fora do volume tambem funciona em lajes finas.
    -- Se nao houver apoio, nao troca silenciosamente para outro andar.
    if i==20 then return nil end
   end
  end
  return nil
 end
 -- Busca a face INFERIOR: apoio no teto, nunca a face de cima da laje.
 function grid:teto(x,z,y,alcance)
  local params=self:params()
  local start=Vector3.new(x,y-(alcance and .12 or self.altura+.08),z)
  local distance=alcance or (self.altura*2+.5)
  local hit=workspace:Raycast(start,Vector3.new(0,distance+.12,0),params)
  if hit and hit.Normal.Y<=-.55 and hit.Instance:GetAttribute("NexoraPiso")~=false then return hit.Position end
  return nil
 end
 function grid:livre(m,pe,w,h,d)
  if cliente then return true end
  local _,overlap=self:params()
  local obj=m:GetAttribute("Tipo")=="obj"
  w=w or tonumber(m:GetAttribute("W")) or 2.6
  h=h or tonumber(m:GetAttribute("H")) or 3.8
  d=d or tonumber(m:GetAttribute("D")) or w
  local sinal=m:GetAttribute("Invertido")==true and -1 or 1
  local center=pe+Vector3.new(0,sinal*(obj and h/2 or 0.06),0)
  self.probe.Shape=obj and Enum.PartType.Block or Enum.PartType.Cylinder
  self.probe.Size=obj and Vector3.new(w,math.max(.1,h),d) or Vector3.new(.12,.6,.6)
  self.probe.CFrame=CFrame.new(center)*(obj and CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0) or CFrame.Angles(0,0,math.pi/2))
  for _,part in ipairs(workspace:GetPartsInPart(self.probe,overlap)) do
   if part.CanCollide then return false end
  end
  -- Terrain nao e retornado por GetPartsInPart. Volume de teste em seis direcoes.
  local params=self:params()
  local size=obj and Vector3.new(w,math.max(.1,h),d) or Vector3.new(.6,.12,.6)
  for _,v in ipairs({Vector3.new(size.X/2,0,0),Vector3.new(-size.X/2,0,0),Vector3.new(0,size.Y/2,0),Vector3.new(0,-size.Y/2,0),Vector3.new(0,0,size.Z/2),Vector3.new(0,0,-size.Z/2)}) do
   local hit=workspace:Raycast(center,v,params)
   if hit and hit.Instance==workspace.Terrain then return false end
  end
  return true
 end
 function grid:destino(m,p,camada,w,h,d)
  local invertido=m:GetAttribute("Invertido")==true
  local floor
  if invertido then floor=self:teto(p.X,p.Z,camada or p.Y) else floor=self:piso(p.X,p.Z,camada or p.Y) end
  if not floor then self:anotar(p,false);return nil end
  -- Um unico cast do volume inteiro apoia todas as bordas do disco,
  -- inclusive entre dois degraus. Nao media os raios de pisos diferentes.
  local dest=Vector3.new(p.X,floor.Y+(invertido and -self.margem or self.margem),p.Z)
  local valid=self:livre(m,dest,w,h,d)
  self:anotar(dest,valid)
  if valid then return dest end
  return nil
 end
 function grid:plano(cam,x,y,altura,depthRef)
  local ray=cam:ViewportPointToRay(x,y)
  local den=ray.Direction.Y
  local depth=depthRef or math.max(2,math.abs(cam.CFrame.Position.Y-altura)*2)
  local finite=ray.Origin+ray.Direction*depth
  if math.abs(den)>.08 then
   local t=(altura-ray.Origin.Y)/den
   if t>0 and t<math.huge then
    local ground=ray.Origin+ray.Direction*t
    local blend=math.clamp((math.abs(den)-.08)/.17,0,1)
    return finite*(1-blend)+ground*blend
   end
  end
  -- Horizonte usa profundidade do token, sem teto fixo de 200 studs.
  return finite
 end
 function grid:superficieCursor(cam,x,y,invertido)
  local ray=cam:ViewportPointToRay(x,y)
  local params=self:params()
  local now=os.clock()
  if not self.mapReach or now-(self.boundsTime or 0)>.5 then
   local extent=1024
   for _,part in ipairs(workspace:GetDescendants()) do
    if part:IsA("BasePart") then extent=math.max(extent,part.Position.Magnitude+part.Size.Magnitude) end
   end
   self.mapReach=extent;self.boundsTime=now
  end
  local reach=cam.CFrame.Position.Magnitude+self.mapReach+1024
  local travelled=0;local start=ray.Origin
  -- Extensao dinamica ao tamanho do mapa; trechos <=12000 por limite da API.
  while travelled<reach do
   local length=math.min(12000,reach-travelled)
   local hit=workspace:Raycast(start,ray.Direction*length,params)
   if hit then
    travelled=travelled+(hit.Position-start).Magnitude+.03
    if (invertido and hit.Normal.Y<=-.55 or not invertido and hit.Normal.Y>=.55) and hit.Instance:GetAttribute("NexoraPiso")~=false then return hit.Position end
    start=hit.Position+ray.Direction*.03
   else
    travelled=travelled+length;start=start+ray.Direction*length
   end
  end
  return nil
 end
 function grid:segmento(m,a,b)
  local size=m:GetAttribute("Tipo")=="obj" and Vector3.new(tonumber(m:GetAttribute("W")) or 2.6,tonumber(m:GetAttribute("H")) or 3.8,tonumber(m:GetAttribute("D")) or 2.6) or Vector3.new(.6,.12,.6)
  if math.max(size.X,size.Y,size.Z)>512 then return false end
  local params=self:params()
  local delta=b-a;local length=delta.Magnitude
  if length<.001 then return true end
  local unit=delta.Unit;local walked=0;local checks=0
  while walked<length do
   checks=checks+1
   if checks>16 then return false end -- percurso extenso usa fallback, nao limita destino
   local piece=math.min(512,length-walked)
   local center=a+unit*walked+Vector3.new(0,(m:GetAttribute("Invertido")==true and -1 or 1)*size.Y/2,0)
   local cf=CFrame.new(center)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)
   if workspace:Blockcast(cf,size,unit*piece,params) then return false end
   walked=walked+piece
  end
  return true
 end
 return grid
end


local grid=novoGrid(function()
 local list={pastaVisual,pecasFolder}
 local catalogo=workspace:FindFirstChild("3DModelos");if catalogo then table.insert(list,catalogo) end
 local pistas=workspace:FindFirstChild("Pistas");if pistas then table.insert(list,pistas) end
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(list,p.Character) end end
 return list
end,true)
-- Criacao usa a superficie efetivamente apontada, preservando segundo andar.
pontoSolta=function(x,y)
 local cam=workspace.CurrentCamera;if not cam then return nil end
 return grid:superficieCursor(cam,x,y)
end

local function sobreInterface(x,y)
 local ok,lista=pcall(function() return playerGui:GetGuiObjectsAtPosition(x,y) end)
 if not ok then return false end
 for _,o in ipairs(lista) do
  if o.Visible and (o:IsA("GuiButton") or o:IsA("TextBox")) then return true end
  if o.Visible and o:IsDescendantOf(painel) and painel.Visible then return true end
  if o.Visible and mini and o:IsDescendantOf(mini) then return true end
 end
 return false
end

--==============================================================
-- MODO / SELECAO
--==============================================================
local function pintarAcoes()
	for chave, b in pairs(btnAcao) do
		local ativo = (modo == chave)
		b.BackgroundColor3 = ativo and COR.ciano or COR.card
		b.TextColor3 = ativo and COR.fundo or COR.branco
	end
	if modo == "apagar" then
		btnAcao.apagar.BackgroundColor3 = COR.ruim
		btnAcao.apagar.TextColor3 = COR.branco
	elseif modo == "revelar" then
		btnAcao.revelar.BackgroundColor3 = COR.ciano
		btnAcao.revelar.TextColor3 = COR.fundo
	end
end

-- token mais perto da camera (pra abrir as bolinhas na hora)
local function tokenMaisPerto()
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local melhor, dist = nil, 1e9
	for m, v in pairs(visuais) do
		if m.Parent and v.raiz and v.raiz.Parent and souDono(m) then
			local d = (peDaPeca(m) - cam.CFrame.Position).Magnitude
			if d < dist then melhor, dist = m, d end
		end
	end
	if dist > 220 then return nil end
	return melhor
end

local function setModo(novo)
	modo = novo
	pintarAcoes()
	if novo == "redim" then
		-- ja seleciona o token mais proximo: as setas aparecem na hora
		if not selecionada then selecionarToken(tokenMaisPerto()) end
		if selecionada then
			log("modo: redim - setas no token mais perto (clique em outro pra trocar)")
			return
		end
	end
	if novo == nil then
		-- mantem selecionado ate clicar fora
		log("modo: normal (arrastar)")
	else
		log("modo: " .. novo .. " - clique num token")
	end
end

--==============================================================
-- ARRASTO LIMITADO EM COORDENADAS DE TELA
--==============================================================
local function terminarArrasto(enviar)
	local a = arrastando
	if not a then return end
	arrastando = nil
	if enviar and a.m and a.m.Parent then
		log(string.format("soltei o token em %.1f, %.1f, %.1f", a.alvo.X, a.alvo.Y, a.alvo.Z))
		pecaControl:FireServer("move", a.m, a.alvo)
	end
end

-- Arrasto absoluto: recalcula o cursor tambem quando apenas a camera muda.
local function iniciarArrasto(m,x,y,pontoPego)
 local cam=workspace.CurrentCamera
 if not cam or not selecionarToken(m) then return end
 local pe=peDaPeca(m)
 local altura=pontoPego and (pontoPego.Y-pe.Y) or 0
 local depth=(pontoPego or pe)-cam.CFrame.Position
 local anchor=grid:plano(cam,x,y,pe.Y+altura,depth.Magnitude)
 arrastando={m=m,invertido=m:GetAttribute("Invertido")==true,input=nil,alvo=pe,ultimo=0,px=x,py=y,alturaPega=altura,camada=pe.Y,depth=depth.Magnitude,offset=Vector3.new(pe.X-anchor.X,0,pe.Z-anchor.Z)}
 log("peguei token na grade; Alt permite apontar outro andar")
end
local function atualizarDestinoArrasto()
 local a=arrastando;local cam=workspace.CurrentCamera
 if not a or not cam or not a.m.Parent then return end
 local trocar=UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt)
 local invertido=a.m:GetAttribute("Invertido")==true
 local surface=grid:superficieCursor(cam,a.px,a.py,invertido)
 if a.invertido~=invertido then a.invertido=invertido;a.camada=peDaPeca(a.m).Y;a.alturaPega=0 end
 local point
 -- Mantem camada atual em casas: telhado sobre a camera nao toma o piso.
 -- Alt deixa selecionar explicitamente uma superficie em outro andar.
 if trocar and surface then
  point=surface
 else
  local plane=grid:plano(cam,a.px,a.py,a.camada+a.alturaPega,a.depth)
  point=plane+a.offset
 end
 local ref=trocar and surface and surface.Y or a.camada
 if not trocar and surface then
  local horizontal=Vector3.new(surface.X-point.X,0,surface.Z-point.Z).Magnitude
  local delta=surface.Y-a.camada
  if math.abs(delta)<=grid.altura and horizontal<=.75 then ref=surface.Y end
 end
 local dest=grid:destino(a.m,point,ref)
 if dest then a.alvo=dest;a.camada=dest.Y
 else a.alvo=Vector3.new(point.X,ref,point.Z) end
end
local function moverArrasto(x,y)
 local a=arrastando;if not a or x~=x or y~=y then return end
 a.px,a.py=x,y
 atualizarDestinoArrasto()
end
RunService.RenderStepped:Connect(function()
 local a=arrastando
 if a then
  atualizarDestinoArrasto()
  if a.m.Parent and os.clock()-a.ultimo>=1/30 then
   a.ultimo=os.clock();pecaControl:FireServer("move",a.m,a.alvo)
  end
 end
end)

-- Controles de toque: nunca aparecem num PC apenas por sua janela ser pequena.
local touchBar=criar("Frame",{Name="ControlesTokenMobile",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,12),Size=UDim2.fromOffset(210,44),BackgroundColor3=COR.painel,BorderSizePixel=0,Visible=false,ZIndex=80},gui)
canto(9,touchBar)
local touchBtns={}
for i,item in ipairs({{"1","aparencia",1,42},{"2","aparencia",2,42},{"luz","luz",nil,64},{"T","inverter",nil,42}}) do
 local x=({4,50,96,164})[i]
 local btn=criar("TextButton",{Name="Mobile_"..item[1],Text=item[1],Position=UDim2.fromOffset(x,4),Size=UDim2.fromOffset(item[4],36),BackgroundColor3=COR.card,TextColor3=COR.branco,TextSize=15,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=81},touchBar);canto(6,btn)
 btn.Activated:Connect(function()
  local m=selecionada
  if m and m.Parent and souDono(m) and m:GetAttribute("SelecionadorId")==player.UserId then pecaControl:FireServer(item[2],m,item[3]) end
 end)
 touchBtns[item[1]]=btn
end
RunService.RenderStepped:Connect(function()
 local m=selecionada
 local mobile=UIS.TouchEnabled==true and UIS.KeyboardEnabled~=true
 local selected=m and m.Parent and m:GetAttribute("SelecionadorId")==player.UserId and souDono(m)
 touchBar.Visible=mobile and selected and not guideOverlay and not formulario or false
 if selected then
  local image=m:GetAttribute("Tipo")=="img"
  for _,n in ipairs({"1","2","T"}) do touchBtns[n].Visible=image end
  touchBtns["1"].BackgroundColor3=m:GetAttribute("Aparencia")==1 and COR.roxo or COR.card
  touchBtns["2"].BackgroundColor3=m:GetAttribute("Aparencia")==2 and COR.roxo or COR.card
  touchBtns["luz"].BackgroundColor3=m:GetAttribute("Luz")==true and COR.roxo or COR.card
  touchBtns["T"].BackgroundColor3=m:GetAttribute("Invertido")==true and COR.roxo or COR.card
 end
end)

--==============================================================
-- CLIQUE NO MAPA
--==============================================================
UIS.InputBegan:Connect(function(input, processado)
 if _G.Nexora_PistaAberta then return end
	local tipo = input.UserInputType
 if tipo==Enum.UserInputType.Keyboard then
  if processado or guideOverlay or formulario or UIS:GetFocusedTextBox() then return end
  if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift) then return end
  local m=selecionada
  if m and m.Parent and souDono(m) then
   if input.KeyCode==Enum.KeyCode.One or input.KeyCode==Enum.KeyCode.KeypadOne then
    pecaControl:FireServer("aparencia",m,1)
   elseif input.KeyCode==Enum.KeyCode.Two or input.KeyCode==Enum.KeyCode.KeypadTwo then
    pecaControl:FireServer("aparencia",m,2)
   elseif input.KeyCode==Enum.KeyCode.T then pecaControl:FireServer("inverter",m)
   elseif input.KeyCode==Enum.KeyCode.R and m:GetAttribute("Tipo")=="obj" then pecaControl:FireServer("rotate",m)
   elseif input.KeyCode==Enum.KeyCode.Z then pecaControl:FireServer("turn",m)
   elseif input.KeyCode==Enum.KeyCode.F then pecaControl:FireServer("luz",m) end
  end
  return
 end

	if tipo ~= Enum.UserInputType.MouseButton1 and tipo ~= Enum.UserInputType.Touch then return end

	if arrastando or alcaArrasto then return end
	local x, y = input.Position.X, input.Position.Y

	if guideOverlay or formulario or sobreInterface(x, y) then return end

	local m, pontoPego = tokenNoPonto(x, y)
 if m and m:GetAttribute("Pista")==true then
  if not souMestre then
   if _G.Nexora_VerPista then _G.Nexora_VerPista(m) else warn("[Nexora] Instale PistasGui.") end
   return
  end
  if modo==nil then cliquePista={m=m,input=input,x=x,y=y} end
 end

	-- sem modo: arrastar
	if modo == nil then
		if not m then selecionarToken(nil); return end
		if not souDono(m) then
			log("token de outro jogador")
			return
		end
		iniciarArrasto(m, x, y, pontoPego)
		if arrastando then
			arrastando.input = input
			arrastando.mouse = (input.UserInputType == Enum.UserInputType.MouseButton1)
			if input.UserInputType == Enum.UserInputType.Touch then
				arrastando.toque0 = os.clock()
				arrastando.x0 = x
				arrastando.y0 = y
				arrastando.px = x
				arrastando.py = y
			end
		end
		return
	end

	-- modos: precisa acertar um token
	if not m then
		selecionarToken(nil)
		return
	end

	if not souDono(m) then
		log("esse token nao e seu")
		return
	end

	if modo == "revelar" then
		local novo = not (m:GetAttribute("Revelado") == true)
		pecaControl:FireServer("reveal", m, novo)
		log("revelar: " .. tostring(novo))
		setModo(nil)
	elseif modo == "apagar" then
		pecaControl:FireServer("remove", m)
		log("token apagado")
		setModo(nil)
	elseif modo == "luz" then
  if not selecionarToken(m) then return end
		pecaControl:FireServer("luz", m)
		log("luz do token alternada")
		setModo(nil)
	elseif modo == "redim" then
		selecionarToken(m)
		log("token selecionado - arraste as alcas")
	end
end)

UIS.InputChanged:Connect(function(input)
 if cliquePista and (input.UserInputType==Enum.UserInputType.MouseMovement or input==cliquePista.input) then
  if math.abs(input.Position.X-cliquePista.x)+math.abs(input.Position.Y-cliquePista.y)>8 then cliquePista.mexeu=true end
 end
	if not arrastando then return end
 if input.UserInputType==Enum.UserInputType.Touch and arrastando.input~=input then return end
	local tipo = input.UserInputType
	if tipo == Enum.UserInputType.MouseMovement or tipo == Enum.UserInputType.Touch then
		local a = arrastando
		if a.x0 then
			a.px, a.py = input.Position.X, input.Position.Y
			if math.abs(a.px - a.x0) + math.abs(a.py - a.y0) > 18 then
				a.mexeu = true
			end
		end
		moverArrasto(input.Position.X, input.Position.Y)
	end
end)

UIS.InputEnded:Connect(function(input)
	local tipo = input.UserInputType
	if tipo ~= Enum.UserInputType.MouseButton1 and tipo ~= Enum.UserInputType.Touch then return end
	if arrastando and arrastando.input and arrastando.input ~= input then return end
	terminarArrasto(true)
end)


UIS.InputEnded:Connect(function(input)
 local c=cliquePista
 if c and (input==c.input or (c.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then
  cliquePista=nil
  if not c.mexeu and c.m.Parent and _G.Nexora_VerPista then
   task.defer(function() _G.Nexora_VerPista(c.m) end)
  end
 end
end)
-- rede de seguranca: se o "soltar" se perder, encerra o arrasto
task.spawn(function()
	while true do
		task.wait(0.12)
		if arrastando and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			if arrastando and arrastando.mouse then
				terminarArrasto(true)
			end
		end
	end
end)

-- V3.1: 1/2 escolhem aparencia, T inverte, Z gira 180 e F alterna luz.

--==============================================================
-- BOTOES DO BOARD
--==============================================================
local function alternarBoard(forcar)
	local abrir
	if forcar == nil then
		abrir = not painel.Visible
	else
		abrir = forcar and true or false
	end
	painel.Visible = abrir
	selBorda.Visible = false
	for _, al in ipairs(alcas) do al.Visible = false end
	if not abrir then
		setModo(nil)
		-- mantem o token selecionado ate clicar fora
		fecharMenu()
		fecharMini()
		terminarArrasto(true)
	end
	log("board " .. (abrir and "aberto" or "fechado"))
end

btnTkn.Activated:Connect(function() alternarBoard(nil) end)
btnFechar.Activated:Connect(function() alternarBoard(false) end)

_G.Nexora_TokenBoard = alternarBoard

for chave, b in pairs(btnAcao) do
	b.Activated:Connect(function()
		if modo == chave then
			setModo(nil)
		else
			setModo(chave)
		end
	end)
end

-- Cadastro centralizado; confirmacao so fecha depois de aceito pelo servidor.
fecharMini=function() end
abrirMini=function() end
formulario=nil
local camposCadastro={}
local avisoCadastro=nil
local cadastroPendente=false
local function fecharCadastro()
 if formulario then formulario:Destroy() end
 formulario=nil;camposCadastro={};avisoCadastro=nil;cadastroPendente=false
end
local function abrirCadastro()
 if formulario then return end
 formulario=criar("TextButton",{Name="CadastroToken",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.4,Text="",AutoButtonColor=false,ZIndex=100},gui)
 local box=criar("Frame",{Name="BoardCentral",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-24),BackgroundColor3=COR.fundo,BorderSizePixel=0,ZIndex=101},formulario)
 criar("UISizeConstraint",{MaxSize=Vector2.new(440,400)},box);canto(12,box)
 criar("UIStroke",{Color=COR.ciano,Thickness=1.5},box)
 criar("TextLabel",{Size=UDim2.new(1,-60,0,36),Position=UDim2.fromOffset(16,0),Text="Adicionar token",TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,TextSize=17,ZIndex=102},box)
 local x=criar("TextButton",{Position=UDim2.new(1,-36,0,7),Size=UDim2.fromOffset(28,28),Text="X",BackgroundColor3=COR.card,TextColor3=COR.branco,ZIndex=102},box)
 x.Activated:Connect(fecharCadastro)
 local sc=criar("ScrollingFrame",{Position=UDim2.fromOffset(12,42),Size=UDim2.new(1,-24,1,-108),CanvasSize=UDim2.fromOffset(0,270),ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=102},box)
 for i,item in ipairs({{"nome","Nome :","Nome do token"},{"frente1","Frente 1","Colar ID da imagem"},{"costas1","Costas 1","Colar ID da imagem"},{"frente2","Frente 2","Colar ID da imagem (opcional)"},{"costas2","Costas 2","Colar ID da imagem (opcional)"}}) do
  local y=(i-1)*54
  criar("TextLabel",{Position=UDim2.fromOffset(0,y),Size=UDim2.new(1,0,0,18),Text=item[2],TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.branco,TextSize=12,Font=Enum.Font.GothamMedium,ZIndex=103},sc)
  local field=criar("TextBox",{Position=UDim2.fromOffset(0,y+20),Size=UDim2.new(1,-5,0,28),Text="",PlaceholderText=item[3],ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,BackgroundColor3=COR.painel,TextColor3=COR.branco,PlaceholderColor3=COR.fraco,TextSize=12,Font=Enum.Font.Gotham,BorderSizePixel=0,ZIndex=103},sc)
  canto(6,field);criar("UIPadding",{PaddingLeft=UDim.new(0,8)},field);camposCadastro[item[1]]=field
 end
 avisoCadastro=criar("TextLabel",{Position=UDim2.new(0,12,1,-64),Size=UDim2.new(1,-24,0,24),Text="",TextWrapped=true,BackgroundTransparency=1,TextColor3=COR.ruim,TextSize=11,ZIndex=102},box)
 local salvarBtn=criar("TextButton",{Position=UDim2.new(0,12,1,-36),Size=UDim2.new(1,-24,0,28),Text="Adicionar",BackgroundColor3=COR.ciano,TextColor3=COR.fundo,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,ZIndex=102},box);canto(6,salvarBtn)
 salvarBtn.Activated:Connect(function()
  if cadastroPendente then return end
  local t={};for k,v in pairs(camposCadastro) do t[k]=v.Text:match("^%s*(.-)%s*$") end
  if t.nome=="" then avisoCadastro.Text="Informe o nome.";return end
  if not limparId(t.frente1) or not limparId(t.costas1) then avisoCadastro.Text="Informe IDs validos em Frente 1 e Costas 1.";return end
  if (t.frente2~="" or t.costas2~="") and (not limparId(t.frente2) or not limparId(t.costas2)) then avisoCadastro.Text="Preencha as duas faces da aparencia 2, ou deixe ambas vazias.";return end
  cadastroPendente=true;avisoCadastro.Text="Adicionando...";pecaControl:FireServer("addToken",t)
  task.delay(8,function() if formulario and cadastroPendente then cadastroPendente=false;avisoCadastro.Text="Sem confirmacao. Tente novamente." end end)
 end)
end
-- Adicionar: escolha entre Tokens e Modelos.
do
 local function modal(titulo,w,h)
  fecharCadastro()
  formulario=criar("TextButton",{Name="EscolhaAdicionar",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.4,Text="",AutoButtonColor=false,ZIndex=100},gui)
  local box=criar("Frame",{Name="AdicionarTipo",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-24),BackgroundColor3=COR.fundo,BorderSizePixel=0,ZIndex=101},formulario)
  criar("UISizeConstraint",{MaxSize=Vector2.new(w,h)},box);canto(12,box);criar("UIStroke",{Color=COR.ciano,Thickness=1.5},box)
  criar("TextLabel",{Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-60,0,30),Text=titulo,TextColor3=COR.ciano,TextSize=16,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=102},box)
  local x=criar("TextButton",{Position=UDim2.new(1,-36,0,8),Size=UDim2.fromOffset(28,28),Text="X",BackgroundColor3=COR.card,TextColor3=COR.branco,ZIndex=102},box);x.Activated:Connect(fecharCadastro)
  return box
 end
 local function modelo(pista)
  local box=modal(pista and "Adicionar pista 3D" or "Adicionar modelo",400,236)
  local campos={}
  for i,item in ipairs({{"nome","Nome do modelo"},{"id","ID"}}) do
   criar("TextLabel",{Position=UDim2.fromOffset(14,44+(i-1)*58),Size=UDim2.new(1,-28,0,18),Text=item[2],TextSize=12,TextColor3=COR.branco,Font=Enum.Font.GothamBold,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=102},box)
   local t=criar("TextBox",{Name=item[1],Position=UDim2.fromOffset(14,64+(i-1)*58),Size=UDim2.new(1,-28,0,30),Text="",ClearTextOnFocus=false,TextSize=12,TextColor3=COR.branco,BackgroundColor3=COR.painel,BorderSizePixel=0,ZIndex=102},box);canto(6,t);campos[item[1]]=t
  end
  avisoCadastro=criar("TextLabel",{Position=UDim2.new(0,14,1,-62),Size=UDim2.new(1,-28,0,26),Text="",TextWrapped=true,TextSize=11,TextColor3=COR.ruim,BackgroundTransparency=1,ZIndex=102},box)
  local b=criar("TextButton",{Position=UDim2.new(0,14,1,-32),Size=UDim2.new(1,-28,0,26),Text="Adicionar",TextSize=13,Font=Enum.Font.GothamBold,TextColor3=COR.fundo,BackgroundColor3=COR.ciano,BorderSizePixel=0,ZIndex=102},box);canto(6,b)
  b.Activated:Connect(function()
   if cadastroPendente then return end
   local nome=campos.nome.Text:match("^%s*(.-)%s*$")
   local id=limparId(campos.id.Text)
   if nome=="" or not id then avisoCadastro.Text="Informe nome e ID validos.";return end
   cadastroPendente=true;avisoCadastro.Text="Importando modelo..."
   pecaControl:FireServer(pista and "addPista" or "addModel",{nome=nome,id=id})
  end)
 end
 btnCriar.Activated:Connect(function()
  local box=modal("Adicionar",360,souMestre and 236 or 180)
  local opcoes={{"Tokens",function() fecharCadastro();abrirCadastro() end},{"Modelos",function() modelo(false) end}}
  if souMestre then table.insert(opcoes,{"Pistas",function() modelo(true) end}) end
  for i,item in ipairs(opcoes) do
   local b=criar("TextButton",{Name=item[1],Position=UDim2.fromOffset(14,48+(i-1)*54),Size=UDim2.new(1,-28,0,42),Text=item[1],TextSize=15,TextColor3=COR.branco,Font=Enum.Font.GothamBold,BackgroundColor3=COR.card,BorderSizePixel=0,ZIndex=102},box);canto(7,b);b.Activated:Connect(item[2])
  end
 end)
end

--==============================================================
-- ARRASTAR IMAGEM DO BOARD PARA O MAPA
-- segura a imagem, arrasta ate o lugar e solta -> token nasce ali
--==============================================================
UIS.InputChanged:Connect(function(input)
	if not arrasteBoard then return end
	local tipo = input.UserInputType
	if tipo ~= Enum.UserInputType.MouseMovement and tipo ~= Enum.UserInputType.Touch then return end
	local d = arrasteBoard
	if math.abs(input.Position.X - d.x) + math.abs(input.Position.Y - d.y) > 7 then
		d.ativo = true
	end
	if d.ativo then
		if not d.fantasma then
			d.fantasma = criar("ImageLabel", {
				Name = "FantasmaBoard",
				Size = UDim2.fromOffset(54, 54),
				BackgroundTransparency = 1,
				Image = thumbDe(d.id),
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 95,
			}, gui)
		end
		d.fantasma.Position = UDim2.fromOffset(input.Position.X - 27, input.Position.Y - 27)
	end
end)

UIS.InputEnded:Connect(function(input)
	if not arrasteBoard then return end
	local tipo = input.UserInputType
	if tipo ~= Enum.UserInputType.MouseButton1 and tipo ~= Enum.UserInputType.Touch then return end
	local d = arrasteBoard
	arrasteBoard = nil
	if d.fantasma then d.fantasma:Destroy() end
	if not d.ativo then return end   -- clique curto nao cria nada

	local px, py = input.Position.X, input.Position.Y
	if guideOverlay or formulario or sobreInterface(px, py) then
		log("soltei em cima do board - token nao criado")
		return
	end
	local pos = pontoSolta(px, py)
	if not pos then
		log("nao achei o chao onde soltei")
		return
	end
	local yaw=0
 local cam=workspace.CurrentCamera
 if cam then
  local look=Vector3.new(cam.CFrame.Position.X-pos.X,0,cam.CFrame.Position.Z-pos.Z)
  if look.Magnitude>.001 then local cf=CFrame.lookAt(pos,pos+look);local _,y,_=cf:ToOrientation();yaw=math.deg(y) end
 end
 pecaControl:FireServer(d.pista and "spawnPista" or (d.obj and "spawnToken" or "spawn"), d.ref, pos,yaw)
	log(string.format("token criado onde soltei (%.1f, %.1f, %.1f)", pos.X, pos.Y, pos.Z))
end)

--==============================================================
-- ALCAS DE REDIMENSIONAMENTO
--==============================================================
local function projetar(p3)
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	-- WorldToViewportPoint devolve um Vector3 (x,y,z) na API atual,
	-- mas em versoes antigas devolvia 3 numeros. Aceita os dois.
	local ok, a1, a2, a3 = pcall(function() return cam:WorldToViewportPoint(p3) end)
	if not ok or a1 == nil then return nil end
	local px, py, pz
	if type(a1) == "number" then
		px, py, pz = a1, a2, a3
	else
		px, py, pz = a1.X, a1.Y, a1.Z
	end
	if type(px) ~= "number" or type(py) ~= "number" then return nil end
	if type(pz) == "number" and pz <= 0 then return nil end
	return Vector2.new(px, py)
end

local function dadosTela(m)
	local v = visuais[m]
	if not v then return nil end
	local cam = workspace.CurrentCamera
	if not cam then return nil end

	local centro
	local w, h
	if v.tipo == "obj" then
		if not v.modelo then return nil end
		local ok, cf, size = pcall(function() return v.modelo:GetBoundingBox() end)
		if not ok then return nil end
		centro = cf.Position
		w, h = size.X, size.Y
	else
		if not v.img then return nil end
		centro = v.img.Position
		w = v.img.Size.X
		h = v.img.Size.Y
	end

	local p = projetar(centro)
	if not p then return nil end
	local pa = projetar(centro + cam.CFrame.RightVector * (w / 2))
	local pb = projetar(centro + cam.CFrame.UpVector * (h / 2))
	if not (pa and pb) then return nil end

	local pw = math.abs(pa.X - p.X) * 2
	local ph = math.abs(pb.Y - p.Y) * 2
	if pw < 2 or ph < 2 then return nil end
	return p, pw, ph
end

local sinais=SINAIS_ALCA

local function calcularRedim(a,x,y)
 local dx,dy=x-a.x0,y-a.y0
 local w,h=a.w0,a.h0
 local ganho=0.65
 if a.sx~=0 then w=math.max(0.05,a.w0+2*dx*a.escW*a.sx*ganho) end
 if a.sy~=0 then h=math.max(0.05,a.h0+dy*a.escH*a.sy*ganho) end
 if a.m:GetAttribute("Tipo")=="obj" then
  local ratio=a.sx~=0 and w/a.w0 or h/a.h0
  ratio=math.clamp(ratio,0.05,20)
  w,h=a.w0*ratio,a.h0*ratio
 end
 return math.clamp(w,0.05,50000),math.clamp(h,0.05,50000)
end
local function aplicarAlca(a,x,y)
 if not a or a.recusado then return end
 if x~=x or y~=y then return end
 a.w,a.h=calcularRedim(a,x,y)
 local agora=os.clock()
 if agora-(a.ultimo or 0)>0.06 then
  a.ultimo=agora;pecaControl:FireServer("resize",a.m,a.w,a.h)
 end
end

for i, al in ipairs(alcas) do
	al.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if alcaArrasto then return end
		local m = selecionada
		if not m then return end
		local _, pw, ph = dadosTela(m)
		if not pw then return end
		local v = visuais[m]
		if not v then return end

  -- Os atributos sao medidas canonicas, nao o bounding box ja rotacionado.
  local w0=tonumber(m:GetAttribute("W")) or 2.6
  local h0=tonumber(m:GetAttribute("H")) or 3.8

		alcaArrasto = {
			i = i,
			m = m,
			w0 = w0,
			h0 = h0,
			escW = math.min(0.12,w0 / math.max(60, pw)),
			escH = math.min(0.12,h0 / math.max(60, ph)),
			sx = sinais[i][1],
			sy = sinais[i][2],
			x0 = input.Position.X,
			y0 = input.Position.Y,
			ultimo = 0,
   input=input,
		}
		log("alca " .. i .. ": arraste para redimensionar")
	end)

	al.InputChanged:Connect(function(input)
		local a = alcaArrasto
		if not a or a.i ~= i then return end
		if input.UserInputType == Enum.UserInputType.Touch and input ~= a.input then return end
		local tipo = input.UserInputType
		if tipo ~= Enum.UserInputType.MouseMovement and tipo ~= Enum.UserInputType.Touch then return end
		aplicarAlca(a, input.Position.X, input.Position.Y)
	end)

	al.InputEnded:Connect(function(input)
		local a = alcaArrasto
		if not a or a.i ~= i then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if input.UserInputType == Enum.UserInputType.Touch and input ~= a.input then return end
		alcaArrasto = nil
		if a.w and a.h then
			pecaControl:FireServer("resize", a.m, a.w, a.h)
			log(string.format("tamanho enviado: %.2f x %.2f", a.w, a.h))
		end
	end)
end

UIS.InputChanged:Connect(function(input)
 local a=alcaArrasto
 if not a then return end
 if input.UserInputType==Enum.UserInputType.Touch and input~=a.input then return end
 if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then
  aplicarAlca(a,input.Position.X,input.Position.Y)
 end
end)
UIS.InputEnded:Connect(function(input)
 if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
 local a=alcaArrasto; if not a then return end
 if input.UserInputType==Enum.UserInputType.Touch and input~=a.input then return end
 alcaArrasto=nil
 if a.w and a.h then pecaControl:FireServer("resize",a.m,a.w,a.h) end
end)
--==============================================================
-- DESENHO
--==============================================================
local function desenhar(m, v)
	local cam = workspace.CurrentCamera
	if not cam then return end

	-- Usa posicoes aceitas pelo servidor, suavizadas no cliente.
	local base = peDaPeca(m)
	local alvo = base
 -- Todos usam posicao aceita: fallback de teleporte nao interpola pela parede.
 if selecionada==m and m:GetAttribute("SelecionadorId") and m:GetAttribute("SelecionadorId")~=player.UserId then
  selecionada=nil; arrastando=nil; alcaArrasto=nil
 end

	-- durante o redimensionamento vale o tamanho da alca
	local cresce = (alcaArrasto and alcaArrasto.m == m and alcaArrasto.w) and alcaArrasto or nil

	local topoY = alvo.Y + 3

	if v.tipo == "obj" then
		if not v.modelo then return end

		local w = tonumber(m:GetAttribute("W")) or 2.6
		if cresce then w = cresce.w end
		if v.tam0 and v.tam0.X > 0.01 then
			local alvoEscala = (v.escalaOriginal or 1)*w / v.tam0.X
			if math.abs((v.escalaAtual or v.escalaOriginal or 1) - alvoEscala) > math.max(0.00001,alvoEscala*0.0001) then
				local ok=pcall(function() v.modelo:ScaleTo(alvoEscala) end)
    if ok then v.escalaAtual=alvoEscala end
			end
		end

  if v.tam0 and v.offsetPivot then
   local factor=w/v.tam0.X
   local size=v.tam0*factor
   local pos=Vector3.new(alvo.X,alvo.Y+size.Y/2,alvo.Z)
   local yaw=math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0)
   local box=CFrame.new(pos)*CFrame.Angles(0,yaw,0)*(v.rot0 or CFrame.new())
   local pivotOffset=CFrame.new(v.offsetPivot.Position*factor)*v.offsetPivot.Rotation
   v.modelo:PivotTo(box*pivotOffset)
   if v.hit then v.hit.Size=size;v.hit.CFrame=box end
   topoY=alvo.Y+size.Y
  end
	else
		if not v.img then return end

		local w = tonumber(m:GetAttribute("W")) or 2.6
		local h = tonumber(m:GetAttribute("H")) or 3.8
		if cresce then w, h = cresce.w, cresce.h end

		if math.abs(v.img.Size.X - w) > 0.01 or math.abs(v.img.Size.Y - h) > 0.01 then
			v.img.Size = Vector3.new(w, h, 0.06)
			v.hit.Size = tamanhoHit(w, h)
		end

		local centro = Vector3.new(alvo.X, alvo.Y + (m:GetAttribute("Invertido")==true and -1 or 1)*h / 2, alvo.Z)
  -- Setor frontal de 270 graus centrado no rumo (norte) do token.
  -- Os 90 graus restantes, atras (sul), mostram as costas.
  local olhar=Vector3.new(cam.CFrame.Position.X-centro.X,0,cam.CFrame.Position.Z-centro.Z)
  if olhar.Magnitude<.001 then olhar=Vector3.new(0,0,-1) end
  local cf=CFrame.lookAt(centro,centro+olhar.Unit)
  local _,cameraYaw,_=cf:ToOrientation()
  local yaw=math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0)
  local delta=(cameraYaw-yaw+math.pi)%(2*math.pi)-math.pi
  local costasAtiva=math.abs(delta)>math.rad(135)+1e-6
  v.setorFrontal=not costasAtiva
  local aparencia=m:GetAttribute("Aparencia")==2 and "2" or "1"
  local frente=m:GetAttribute("frente"..aparencia) or m:GetAttribute("ImageId") or ""
  local costas=m:GetAttribute("costas"..aparencia) or frente
  local chosen=costasAtiva and costas or frente
  if v.faces~=chosen then
   v.faces=chosen
   texturaDe(chosen,function(url)
    if v.faces==chosen then
     if v.frenteDecal.Parent then v.frenteDecal.Texture=url end
     if v.costasDecal.Parent then v.costasDecal.Texture=url end
    end
   end)
  end
		local orientado=cf*CFrame.Angles(0,0,m:GetAttribute("Invertido")==true and math.pi or 0)
		v.img.CFrame = orientado
		v.hit.CFrame = orientado
		topoY = m:GetAttribute("Invertido")==true and alvo.Y or alvo.Y+h
	end

 -- bolinha e nome sao desenhados em todos os clientes a partir do lock do servidor
 if v.bola then
  local podeVer=visivel(m)
  local nome=m:GetAttribute("SelecionadorNome") or ""
  v.bola.Transparency=podeVer and 0 or 1
  v.bola.Color=nome~="" and Color3.fromRGB(30,150,255) or (m:GetAttribute("Revelado")==true and Color3.fromRGB(30,235,100) or Color3.fromRGB(240,45,45))
  v.bola.Position=Vector3.new(alvo.X,topoY+0.55,alvo.Z)
  if not v.nomeGui then
   v.nomeGui=criar("BillboardGui",{Name="Selecionador",Size=UDim2.fromOffset(170,28),StudsOffset=Vector3.new(0,0.6,0),AlwaysOnTop=false},v.bola)
   v.nomeLabel=criar("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,TextColor3=Color3.new(1,1,1),TextStrokeTransparency=0.4,TextSize=14,Font=Enum.Font.GothamBold,Text=""},v.nomeGui)
  end
  v.nomeGui.Enabled=podeVer and nome~=""
  v.nomeLabel.Text=nome
 end

 -- Abertura da luz continua 180. No setor frontal de 270 ela mira a
 -- camera no plano horizontal; no setor sul volta ao rumo do token.
 local origem=Vector3.new(alvo.X,alvo.Y+(m:GetAttribute("Invertido")==true and -.5 or .5),alvo.Z)
 if v.luzPart then
  local foco=CFrame.new(origem)*CFrame.Angles(0,math.rad(tonumber(m:GetAttribute("RotacaoY")) or 0),0)
  if v.tipo=="img" and v.setorFrontal then
   local dir=Vector3.new(cam.CFrame.Position.X-origem.X,0,cam.CFrame.Position.Z-origem.Z)
   if dir.Magnitude>.001 then foco=CFrame.lookAt(origem,origem+dir.Unit) end
  end
  v.luzPart.CFrame=foco
 end
 if v.luz then v.luz.Enabled=(m:GetAttribute("Luz")==true) end
 if v.disco then v.disco.CFrame=CFrame.new(alvo.X,alvo.Y+(m:GetAttribute("Invertido")==true and -.06 or .06),alvo.Z)*CFrame.Angles(0,0,math.pi/2+(m:GetAttribute("Invertido")==true and math.pi or 0)) end

end

local function esconderVisual(v)
	if v.raiz then v.raiz.Parent = nil end
	if v.hit and v.hit.Parent then v.hit.Parent = nil end
	if v.bola then v.bola.Parent = nil end
	if v.luzPart then v.luzPart.Parent = nil end
 if v.disco then v.disco.Parent=nil end
end

local function mostrarVisual(v)
	if v.raiz and not v.raiz.Parent then v.raiz.Parent = pastaVisual end
	if v.hit and not v.hit.Parent then v.hit.Parent = pastaVisual end
	if v.bola and not v.bola.Parent then v.bola.Parent = pastaVisual end
	if v.luzPart and not v.luzPart.Parent then v.luzPart.Parent = pastaVisual end
 if v.disco and not v.disco.Parent then v.disco.Parent=pastaVisual end
end

RunService.RenderStepped:Connect(function()
	local vivos = {}

	for _, m in ipairs(pecasFolder:GetChildren()) do
		if m:IsA("Model") then
			vivos[m] = true
			local vis = visivel(m)
			local v = visuais[m]

			if vis then
				-- trocou a imagem (flip) ou o tipo: refaz o visual
				local tipoAgora = m:GetAttribute("Tipo")
				local idAgora = tostring(m:GetAttribute("ImageId") or "")
				if v and (v.pista ~= (m:GetAttribute("Pista")==true) or v.tipo ~= tipoAgora or (v.tipo == "img" and v.imgId ~= idAgora) or (v.tipo=="obj" and not v.modelo and acharModelo(m:GetAttribute("TokenName"),m:GetAttribute("Pista")==true))) then
					removerVisual(m)
					v = nil
				end
				if not v then v = criarVisual(m) end
				if v then
					mostrarVisual(v)
					desenhar(m, v)
				end
			elseif v then
				esconderVisual(v)
			end
		end
	end

	for m in pairs(visuais) do
		if not vivos[m] then removerVisual(m) end
	end

	-- borda de selecao
	local m = selecionada
	if m and m.Parent and visuais[m] and modo == "redim" then
		local p, pw, ph = dadosTela(m)
		if p then
			selBorda.Visible = true
			selBorda.Position = UDim2.fromOffset(p.X - pw / 2, p.Y - ph / 2)
			selBorda.Size = UDim2.fromOffset(pw, ph)

   local pos={
    {p.X,p.Y-ph/2}, {p.X,p.Y+ph/2},
    {p.X+pw/2,p.Y}, {p.X-pw/2,p.Y},
   }
			for i, al in ipairs(alcas) do
				al.Visible = true
				al.Position = UDim2.fromOffset(pos[i][1] - 14, pos[i][2] - 14)
			end
		else
			selBorda.Visible = false
			for _, al in ipairs(alcas) do al.Visible = false end
		end
	else
		selBorda.Visible = false
		for _, al in ipairs(alcas) do al.Visible = false end
	end
end)

--==============================================================
-- AVISOS DO SERVIDOR
--==============================================================
pecaAviso.OnClientEvent:Connect(function(d)
 if type(d)=="table" and d.redimRecusado and alcaArrasto and alcaArrasto.m==d.redimRecusado then alcaArrasto=nil end
	if type(d)=="table" then
  if d.cadastroOk or (d.modeloOk or d.pistaOk) then fecharCadastro()
  elseif (d.cadastroErro or (d.modeloErro or d.pistaErro)) and avisoCadastro then cadastroPendente=false;avisoCadastro.Text=d.erro or "Cadastro recusado." end
 end
 aplicarDados(d)
 log("board atualizado pelo servidor")
end)

pecasFolder.ChildAdded:Connect(function() atualizarContador() end)
pecasFolder.ChildRemoved:Connect(function() atualizarContador() end)

-- Moderacao no canto inferior esquerdo, acima de Guide.
local pedidoBox=criar("Frame",{Name="PedidoColocacao",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,14,1,-62),Size=UDim2.fromOffset(320,126),BackgroundColor3=COR.painel,BorderSizePixel=0,Visible=false,ZIndex=90},gui);canto(10,pedidoBox)
local pedidoTexto=criar("TextLabel",{Position=UDim2.fromOffset(10,6),Size=UDim2.new(1,-20,0,66),Text="",TextWrapped=true,TextSize=14,TextColor3=COR.branco,BackgroundTransparency=1,ZIndex=91},pedidoBox)
local pedidoAtual=nil
local function receberPedidos(data)
 pedidoAtual=type(data)=="table" and data[1] or nil
 pedidoBox.Visible=player:GetAttribute("NexoraPapel")=="Mestre" and pedidoAtual~=nil
 if pedidoAtual then pedidoTexto.Text=pedidoAtual.usuario.." quer colocar "..pedidoAtual.tipo.." "..pedidoAtual.nome..(#data>1 and ("\n+ "..(#data-1).." pedido(s) aguardando") or "") end
 local cam=workspace.CurrentCamera;local w=cam and cam.ViewportSize.X or 1280
 pedidoBox.Size=UDim2.fromOffset(math.min(320,w-28),126)
end
for i,label in ipairs({"Recusar","Aceitar"}) do
 local btn=criar("TextButton",{Name="Pedido_"..label,Text=label,Position=UDim2.new((i-1)*.5,10,1,-46),Size=UDim2.new(.5,-20,0,36),BackgroundColor3=COR.card,TextColor3=i==1 and COR.ruim or COR.ciano,TextSize=14,Font=Enum.Font.GothamBold,BorderSizePixel=0,ZIndex=91},pedidoBox);canto(6,btn)
 btn.Activated:Connect(function() if pedidoAtual and player:GetAttribute("NexoraPapel")=="Mestre" then pecaControl:FireServer("decidirColocacao",pedidoAtual.id,i==2) end end)
end
local pedidosEvent=remotes:WaitForChild("PedidosColocacao",10)
if pedidosEvent then pedidosEvent.OnClientEvent:Connect(receberPedidos) end
local function buscarPedidos()
 local r=remotes:FindFirstChild("PedidosColocacaoDados")
 if not r then return end
 local ok,data=pcall(function() return r:InvokeServer() end)
 if ok then receberPedidos(data) end
end
player:GetAttributeChangedSignal("NexoraPapel"):Connect(buscarPedidos)
buscarPedidos()

-- Guide: painel rolavel com atalhos, acessivel sem abrir o board.
do
 local btn=criar("TextButton",{Name="Guide",Text="Guide",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,14,1,-14),Size=UDim2.fromOffset(72,34),BackgroundColor3=COR.painel,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,ZIndex=20},gui)
 canto(9,btn);criar("UIStroke",{Color=COR.ciano,Thickness=1},btn)
 local function layout()
  local cam=workspace.CurrentCamera;local vp=cam and cam.ViewportSize
  local mobile=UIS.TouchEnabled and (not UIS.KeyboardEnabled or (vp and vp.X<900))
  btn.AnchorPoint=Vector2.new(0,1)
  btn.Position=UDim2.new(0,14,1,-14)
 end
 layout()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
 btn.Activated:Connect(function()
  if guideOverlay then guideOverlay:Destroy();guideOverlay=nil;return end
  guideOverlay=criar("TextButton",{Name="GuideOverlay",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.4,Text="",AutoButtonColor=false,ZIndex=110},gui)
  local box=criar("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,1,-32),BackgroundColor3=COR.fundo,BorderSizePixel=0,ZIndex=111},guideOverlay)
  criar("UISizeConstraint",{MaxSize=Vector2.new(520,560)},box);canto(12,box)
  criar("UIStroke",{Color=COR.ciano,Thickness=1.5},box)
  criar("TextLabel",{Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-60,0,48),Text="Nexora Tabletop\nGuide • Versao 3.1",TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.ciano,TextSize=17,Font=Enum.Font.GothamBold,ZIndex=112},box)
  local x=criar("TextButton",{Position=UDim2.new(1,-38,0,10),Size=UDim2.fromOffset(28,28),Text="X",BackgroundColor3=COR.card,TextColor3=COR.branco,ZIndex=112},box)
  x.Activated:Connect(function() guideOverlay:Destroy();guideOverlay=nil end)
  local sc=criar("ScrollingFrame",{Position=UDim2.fromOffset(14,65),Size=UDim2.new(1,-28,1,-79),BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0),ScrollBarThickness=4,ZIndex=112},box)
  criar("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},sc)
  local items={
   {"Clique / toque + arrastar","Seleciona e move uma peca no piso. Clique fora para liberar a selecao."},
   {"1 / 2 — Aparencia","Com um token selecionado, 1 escolhe a primeira aparencia e 2 escolhe a segunda. No celular, botoes no topo."},
   {"T — Inverter","Com token selecionado, inverte, leva o apoio/colisao ao teto e permite arrastar no teto. T novamente retorna ao piso."},
   {"R — Model 3D","Gira apenas um Model 3D selecionado em 90 graus; nao troca aparencias de imagem."},
   {"Z — Inverter","Gira o rumo 180 graus. No token de imagem, troca frente/costas da aparencia atual."},
   {"F — Iluminacao","Com a peca selecionada, liga/desliga a luz frontal de 180 graus. Em imagens, a luz segue a camera dentro do setor frontal de 270; atras volta ao rumo."},
   {"ALT + arrastar","Aponta uma superficie visivel para trocar de andar. Sem ALT, preserva o andar e acompanha degraus."},
   {"Camera — Frente e costas","A imagem continua em pe e acompanha a camera. Setor frontal de 270 graus mostra Frente 1/2; os 90 graus atras mostram Costas. 1/2 preservam o lado; Z inverte o rumo."},
   {"Ctrl","Nao possui mais a funcao antiga de flip/troca por imagem avulsa."},
   {"Adicionar / arrastar card","Cadastre nome e faces. Ao arrastar token/Model ao mapa, Players aguardam Aceitar/Recusar do Mestre. O pedido aparece acima de Guide."},
   {"Limpar","Exclusivo do Mestre: confirma antes de apagar todos os tokens e Models colocados no mapa. Preserva o catalogo."},
   {"Cam","Mestre: Players OFF/ON, Camera Livre e Seguir Camera. Player: clique liga/desliga Camera Livre somente se autorizado."},
   {"Tres pontinhos","No card: organizar ou apagar do board. Na pasta: renomear ou apagar a pasta. Apagar pasta preserva os tokens."},
   {"Apagar / Revelar","Apagar no board remove uma peca do mapa. Revelar e exclusivo do Mestre. Vermelho: oculto; verde: revelado; azul: selecionado."},
   {"Redimensionar","Ative o modo e arraste uma das quatro bolinhas. Models mantem escala proporcional."},
   {"Adicionar — Tokens / Modelos","Escolha Tokens para cadastrar as faces ou Modelos para informar nome e ID. Models importados entram em 3DModelos."},
   {"ATR — Atributos","Primeira aba da ficha: Agilidade, Força, Vigor, Intelecto e Presença. Clique no numero para editar; cada ponto vale um d20."},
   {"PER — Testes de pericia","Clique no nome da pericia para rolar os d20 do atributo. O maior dado + bonus forma o teste. T marca treinamento nas pericias restritas."},
   {"Historico / critico","A direita da ficha ficam os ultimos 10 testes daquele Player. Todos os d20 que tiram 20 aparecem em vermelho neon."},
   {"Defesa / Esquiva","Na aba Atributos, cada linha soma seus tres campos. Resistencias e Deslocamento ficam abaixo."},
   {"Ini — Inimigos","Mestre: fichas de inimigos em pastas coloridas com 12 cores. Clique na ficha para editar; tres pontinhos renomeiam, mudam de pasta ou excluem."},
   {"Tkn / Fic / Clima","Tkn abre o board. Fic abre a ficha; Mestre acessa fichas dos Players. Clima fica disponivel ao Mestre."},
   {"Movimento e salvamento","Destino livre com percurso bloqueado reposiciona a peca. Sem limite de distancia no codigo. Persistencia requer DataStore ativo."},
  }
  for i,item in ipairs(items) do
   local row=criar("Frame",{Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=COR.painel,BorderSizePixel=0,LayoutOrder=i,ZIndex=113},sc);canto(7,row)
   criar("UIPadding",{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)},row)
   criar("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},row)
   criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=item[1],TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.ciano,Font=Enum.Font.GothamBold,TextSize=13,LayoutOrder=1,ZIndex=114},row)
   criar("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=item[2],TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=COR.branco,Font=Enum.Font.Gotham,TextSize=12,LayoutOrder=2,ZIndex=114},row)
  end
 end)
end

--==============================================================
-- INICIO
--==============================================================
pedirDados()

task.delay(6, function()
	if not btnTkn.Visible then
		-- se o jogador ainda nao escolheu Player/Mestre, mostra mesmo assim
		btnTkn.Visible = true
		log("Tkn visivel (papel ainda nao escolhido)")
	end
end)

log("pronto")
]=]})
table.insert(pacote,{nome="TeleportGui",classe="LocalScript",destino="StarterPlayer/StarterPlayerScripts",preservar=false,fonte=[=[
-- TIPO: LocalScript | ONDE: StarterPlayer > StarterPlayerScripts | NOME: TeleportGui
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local config=require(RS:WaitForChild("TeleportConfig"))
local remotes=RS:WaitForChild("OrdemRemotes")
local pedido=remotes:WaitForChild("TeleportarGrupo")
local aviso=remotes:WaitForChild("TeleportAviso")
local gui=Instance.new("ScreenGui")
gui.Name="NexoraTeleportGui";gui.ResetOnSpawn=false;gui.DisplayOrder=150
gui.Parent=player:WaitForChild("PlayerGui")
local label=Instance.new("TextLabel")
label.AnchorPoint=Vector2.new(.5,0);label.Position=UDim2.fromScale(.5,.05)
label.Size=UDim2.new(.85,0,0,90);label.BackgroundColor3=Color3.fromRGB(27,23,38)
label.BackgroundTransparency=.08;label.TextColor3=Color3.fromRGB(245,242,255)
label.TextWrapped=true;label.TextSize=18;label.Font=Enum.Font.Gotham
label.Visible=false;label.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=label
local padding=Instance.new("UIPadding");padding.PaddingLeft=UDim.new(0,12);padding.PaddingRight=UDim.new(0,12);padding.Parent=label
local versao=0
local function mostrar(texto)
 versao=versao+1;local v=versao
 label.Text=tostring(texto);label.Visible=true
 task.delay(10,function() if v==versao then label.Visible=false end end)
end
aviso.OnClientEvent:Connect(mostrar)
local teclas={
 [Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,
 [Enum.KeyCode.Four]=4,[Enum.KeyCode.Five]=5,[Enum.KeyCode.Six]=6,[Enum.KeyCode.Seven]=7,
 [Enum.KeyCode.KeypadOne]=1,[Enum.KeyCode.KeypadTwo]=2,[Enum.KeyCode.KeypadThree]=3,
 [Enum.KeyCode.KeypadFour]=4,[Enum.KeyCode.KeypadFive]=5,[Enum.KeyCode.KeypadSix]=6,[Enum.KeyCode.KeypadSeven]=7,
}
local ultima=0
UIS.InputBegan:Connect(function(input,processado)
 if processado or UIS:GetFocusedTextBox() then return end
 if input.UserInputType~=Enum.UserInputType.Keyboard then return end
 if not UIS:IsKeyDown(Enum.KeyCode.LeftShift) and not UIS:IsKeyDown(Enum.KeyCode.RightShift) then return end
 local indice=teclas[input.KeyCode];if not indice then return end
 local autorizado=config.MestresAutorizados[player.UserId]==true
 if not autorizado and (config.SomenteLista or player:GetAttribute("NexoraPapel")~="Mestre") then
  mostrar("Apenas o Mestre autorizado pode teleportar o grupo.");return
 end
 if remotes:GetAttribute("NexoraTeleportando") then mostrar("Teleporte em andamento. Aguarde.");return end
 if os.clock()-ultima<1 then return end
 ultima=os.clock();pedido:FireServer(indice)
end)
]=]})

local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local SP=game:GetService("StarterPlayer")
local SS=game:GetService("ServerStorage")
local ChangeHistory=game:GetService("ChangeHistoryService")
local destinos={
 ReplicatedStorage=RS,
 ServerScriptService=SSS,
 ["StarterPlayer/StarterPlayerScripts"]=SP:FindFirstChildOfClass("StarterPlayerScripts"),
}
assert(destinos["StarterPlayer/StarterPlayerScripts"],"StarterPlayerScripts nao foi encontrado.")
-- Prepara todas as fontes ANTES de substituir qualquer componente existente.
local preparados={}
local preservados=0
local ok,erro=pcall(function()
 for _,item in ipairs(pacote) do
  local destino=assert(destinos[item.destino])
  local existentes={}
  for _,obj in ipairs(destino:GetChildren()) do
   if obj.Name==item.nome then table.insert(existentes,obj) end
  end
  if item.preservar and #existentes>0 then
   assert(#existentes==1 and existentes[1]:IsA(item.classe),"TeleportConfig existente invalido/duplicado: corrija antes de instalar.")
   preservados=preservados+1
  else
   for _,obj in ipairs(existentes) do
    assert(obj:IsA("LuaSourceContainer"),"Existe objeto nao-script com o nome "..item.nome.."; renomeie-o primeiro.")
   end
   local novo=Instance.new(item.classe)
   novo.Name=item.nome
   if novo:IsA("BaseScript") then novo.Disabled=true end
   table.insert(preparados,{novo=novo,destino=destino,antigos=existentes})
   novo.Source=item.fonte -- Permitido no contexto da Command Bar do Studio.
  end
 end
end)
if not ok then
 for _,t in ipairs(preparados) do t.novo:Destroy() end
 error("Nada foi substituido. Falha ao preparar fontes: "..tostring(erro))
end
local backup=Instance.new("Folder")
backup.Name="NexoraBackup_"..os.date("%Y%m%d_%H%M%S").."_"..game:GetService("HttpService"):GenerateGUID(false):sub(1,8)
local restaurar={}
local sucesso,falha=pcall(function()
 ChangeHistory:SetWaypoint("Antes de instalar Nexora 3.3.0")
 backup.Parent=SS
 for _,t in ipairs(preparados) do
  for _,antigo in ipairs(t.antigos) do
   local reg={obj=antigo,parent=antigo.Parent,disabled=antigo:IsA("BaseScript") and antigo.Disabled or false}
   table.insert(restaurar,reg)
   if antigo:IsA("BaseScript") then antigo.Disabled=true end
   local pasta=backup:FindFirstChild(t.destino.Name)
   if not pasta then pasta=Instance.new("Folder");pasta.Name=t.destino.Name;pasta.Parent=backup end
   antigo.Parent=pasta
  end
  t.novo.Parent=t.destino
 end
 for _,t in ipairs(preparados) do if t.novo:IsA("BaseScript") then t.novo.Disabled=false end end
end)
if not sucesso then
 for _,t in ipairs(preparados) do t.novo:Destroy() end
 for _,reg in ipairs(restaurar) do
  reg.obj.Parent=reg.parent
  if reg.obj:IsA("BaseScript") then reg.obj.Disabled=reg.disabled end
 end
 backup:Destroy()
 error("Instalacao revertida: "..tostring(falha))
end
ChangeHistory:SetWaypoint("Nexora 3.3.0 instalado")
print("[Nexora] Instalacao concluida na place aberta: "..#preparados.." componentes instalados; "..preservados.." configuracao preservada.")
print("[Nexora] Backup dos scripts substituidos em ServerStorage > "..backup.Name)
print("[Nexora] Revise ReplicatedStorage > TeleportConfig, preencha IDs 3 a 7 e configure seus administradores.")
print("[Nexora] Publique esta place. Repita o instalador nas demais places da MESMA experiencia.")

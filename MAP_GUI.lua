-- Nexora V4.0.4 | LocalScript MapGui em StarterPlayerScripts
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local p=Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local rem=RS:WaitForChild("OrdemRemotes",25)
local get=rem and rem:WaitForChild("MapPlacesDados",15)
local control=rem and rem:WaitForChild("MapPlacesControl",15)
local events=rem and rem:WaitForChild("MapPlacesAviso",15)
if not get or not control or not events then warn("[Nexora] Instale MapServer, PlacesRegras e TeleporteContexto V4.0.1.");return end
local C={bg=Color3.fromRGB(8,11,22),card=Color3.fromRGB(23,33,58),white=Color3.fromRGB(232,240,255),cyan=Color3.fromRGB(110,170,195),red=Color3.fromRGB(210,75,90)}
local function make(cl,props,parent) local o=Instance.new(cl);for k,v in pairs(props or {}) do o[k]=v end;o.Parent=parent;return o end
local function round(o) make("UICorner",{CornerRadius=UDim.new(0,8)},o) end
local function button(parent,name,text,pos,size,fn,z)
 local o=make("TextButton",{Name=name,Text=text,Position=pos,Size=size,BackgroundColor3=C.card,TextColor3=C.white,TextSize=13,TextWrapped=true,Font=Enum.Font.GothamMedium,BorderSizePixel=0,ZIndex=z or 3},parent)
 round(o);o.Activated:Connect(fn);return o
end
local oldModal=pg:FindFirstChild("NexoraMapModalGui");if oldModal then oldModal:Destroy() end
local modalGui=make("ScreenGui",{Name="NexoraMapModalGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=600,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local old=pg:FindFirstChild("NexoraMapGui");if old then old:Destroy() end
local gui=make("ScreenGui",{Name="NexoraMapGui",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=435,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},pg)
local board=make("Frame",{Name="BoardMap",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,12,.5,0),Size=UDim2.fromOffset(360,430),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=false,Active=true,ClipsDescendants=true},gui);round(board)
make("UIStroke",{Color=C.cyan,Thickness=1.5},board)
local scale=make("UIScale",{Scale=1},board)
make("TextLabel",{Name="TituloMap",Position=UDim2.fromOffset(12,7),Size=UDim2.new(1,-130,0,28),Text="MAP — PLACES",TextColor3=C.cyan,TextSize=16,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},board)
local search=make("TextBox",{Name="PesquisarMap",Position=UDim2.fromOffset(12,45),Size=UDim2.new(1,-24,0,34),Text="",PlaceholderText="Pesquisar places do Universe",ClearTextOnFocus=false,TextColor3=C.white,TextSize=13,BackgroundColor3=C.card,BorderSizePixel=0},board);round(search)
local list=make("ScrollingFrame",{Name="ListaPlacesMap",Position=UDim2.fromOffset(12,91),Size=UDim2.new(1,-24,1,-191),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0),ClipsDescendants=true},board)
make("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},list)
local status=make("TextLabel",{Name="StatusMap",Position=UDim2.new(0,12,1,-94),Size=UDim2.new(1,-24,0,38),Text="",TextColor3=C.cyan,TextSize=12,TextWrapped=true,BackgroundTransparency=1},board)
local data={places={}};local busy=false;local modal=nil;local request=0
local render=function() end
local open=function() end
local refresh=function() end
local function closeModal() if modal then modal:Destroy() end;modal=nil end
local function box(title,body)
 closeModal()
 modal=make("TextButton",{Name="ModalMapa",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.4,Text="",AutoButtonColor=false,ZIndex=90},modalGui)
 local panel=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-24,0,230),BackgroundColor3=C.bg,BorderSizePixel=0,ZIndex=91},modal);round(panel)
 make("UISizeConstraint",{MaxSize=Vector2.new(420,230)},panel)
 make("TextLabel",{Position=UDim2.fromOffset(14,12),Size=UDim2.new(1,-28,0,38),Text=title,TextColor3=C.cyan,TextSize=18,TextWrapped=true,Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=92},panel)
 make("TextLabel",{Position=UDim2.fromOffset(14,56),Size=UDim2.new(1,-28,0,90),Text=body,TextColor3=C.white,TextSize=14,TextWrapped=true,BackgroundTransparency=1,ZIndex=92},panel)
 return panel
end
local function errorBox(text)
 status.Text=text;local panel=box("Nao foi possivel teleportar",text)
 button(panel,"FecharErroMapa","Fechar",UDim2.new(0,14,1,-58),UDim2.new(1,-28,0,42),closeModal,92)
end
local function teleport(place)
 if busy or data.teleportando then status.Text="Um teleporte ja esta em andamento.";return end
 if place.atual then status.Text="Voce ja esta nesta place.";return end
 local panel=box("Teleportar todos?","Enviar todos os jogadores deste servidor para “"..place.nome.."”? A cena e as fichas serao salvas antes da viagem. Se este mapa ja foi visitado, sera tentado o servidor da mesma sessao.")
 button(panel,"AceitarMapa","Teleportar todos",UDim2.new(0,14,1,-58),UDim2.new(.5,-21,0,42),function()
  if busy then return end
  closeModal();busy=true;status.Text="Preparando teleporte..."
  task.spawn(function()
   local ok,response=pcall(function() return control:InvokeServer("teleportar",place.id) end)
   busy=false
   if not ok or type(response)~="table" then errorBox("Falha de comunicacao com o servidor.");return end
   if response.erro then errorBox(response.erro);return end
   data.teleportando=true;status.Text="Enviando "..tostring(response.total).." jogador(es) para "..tostring(response.nome).."..."
  end)
 end,92)
 button(panel,"RecusarMapa","Cancelar",UDim2.new(.5,7,1,-58),UDim2.new(.5,-21,0,42),closeModal,92)
end
render=function()
 for _,o in ipairs(list:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
 local query=search.Text:lower();local shown=0
 for _,place in ipairs(data.places or {}) do
  if query=="" or place.nome:lower():find(query,1,true) or tostring(place.id):find(query,1,true) then
   shown=shown+1;local item=place
   local row=make("Frame",{Name="PlaceMap_"..place.id,LayoutOrder=shown,Size=UDim2.new(1,-6,0,64),BackgroundColor3=C.card,BorderSizePixel=0},list);round(row)
   local btn=button(row,"IrPlace_"..place.id,place.nome..(place.atual and "  • atual" or ""),UDim2.fromOffset(8,2),UDim2.new(1,-16,0,36),function() teleport(item) end)
   btn.TextXAlignment=Enum.TextXAlignment.Left;btn.TextWrapped=false;btn.TextTruncate=Enum.TextTruncate.AtEnd
   if place.atual then btn.TextColor3=C.cyan end
   make("TextLabel",{Position=UDim2.fromOffset(8,39),Size=UDim2.new(1,-16,0,20),Text="Place ID: "..tostring(place.id),TextColor3=C.cyan,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1},row)
  end
 end
 if shown==0 then make("TextLabel",{Text=query~="" and "Nenhuma place encontrada." or "Nenhuma place disponivel neste Universe.",Size=UDim2.new(1,-6,0,64),TextColor3=C.white,TextSize=13,TextWrapped=true,BackgroundTransparency=1},list) end
end
refresh=function(force)
 if busy then return end
 request=request+1;local seq=request;busy=true;status.Text="Buscando places do Universe..."
 task.spawn(function()
  local ok,response=pcall(function() return get:InvokeServer(force==true) end)
  busy=false
  if seq~=request or not board.Visible then return end
  if not ok or type(response)~="table" then status.Text="Falha de comunicacao. Use Atualizar.";return end
  if response.erro then status.Text=response.erro;return end
  data=response;render();status.Text="Escolha uma place para enviar todo o grupo."
 end)
end
button(board,"FecharMap","X",UDim2.new(1,-40,0,8),UDim2.fromOffset(28,28),function() open(false) end)
button(board,"AtualizarPlacesMap","Atualizar places",UDim2.new(0,12,1,-50),UDim2.new(1,-24,0,40),function() refresh(true) end)
local icon=button(gui,"BotaoMap","Map",UDim2.new(1,-14,0,338),UDim2.fromOffset(54,54),function() open(not board.Visible) end);icon.AnchorPoint=Vector2.new(1,0);icon.ZIndex=10
local function layout()
 local vp=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
 local compact=vp.X<900 or vp.Y<620;local side=compact and 38 or 54
 icon.Size=UDim2.fromOffset(side,side);icon.Position=UDim2.new(1,-(compact and 10 or 14),0,(compact and 12 or 18)+5*(side+10))
 local w=math.min(360,math.max(280,vp.X-76));local h=math.min(430,math.max(220,vp.Y-124))
 board.Size=UDim2.fromOffset(w,h);scale.Scale=math.min(1,(vp.X-24)/w,(vp.Y-124)/h)
 icon.Visible=p:GetAttribute("NexoraPapel")=="Mestre"
 if not icon.Visible then board.Visible=false;closeModal() end
end
open=function(value)
 if value==false then board.Visible=false;closeModal();request=request+1;return end
 if p:GetAttribute("NexoraPapel")~="Mestre" then return end
 if _G.Nexora_FecharBoards then _G.Nexora_FecharBoards("mapas") end
 board.Visible=true;refresh(false)
end
_G.Nexora_MapAbrir=open
search:GetPropertyChangedSignal("Text"):Connect(render)
p:GetAttributeChangedSignal("NexoraPapel"):Connect(layout)
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
layout()
UIS.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape then if modal then closeModal() elseif board.Visible then open(false) end end end)
events.OnClientEvent:Connect(function(d)
 if type(d)~="table" then return end
 status.Text=tostring(d.texto or "")
 if d.tipo=="inicio" then data.teleportando=true
 elseif d.tipo=="fim" then data.teleportando=false end
end)
script.Destroying:Connect(function() request=request+1;closeModal();if _G.Nexora_MapAbrir==open then _G.Nexora_MapAbrir=nil end end)

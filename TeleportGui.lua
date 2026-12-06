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
 if UIS:GetFocusedTextBox() then return end -- Shift + numero pode ser marcado como processado pelo Studio/controles.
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

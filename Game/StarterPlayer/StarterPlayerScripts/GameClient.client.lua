-- LocalScript (StarterPlayer/StarterPlayerScripts/GameClient)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local remotes = ReplicatedStorage:WaitForChild("GameRemotes")

local gui = Instance.new("ScreenGui")
gui.Name = "CookieHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(360, 130)
panel.Position = UDim2.fromOffset(20, 20)
panel.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
panel.BackgroundTransparency = 0.15
panel.Parent = gui

local uiStroke = Instance.new("UIStroke")
uiStroke.Color = Color3.fromRGB(255, 213, 92)
uiStroke.Thickness = 1.5
uiStroke.Parent = panel

local stateLabel = Instance.new("TextLabel")
stateLabel.Size = UDim2.new(1, -12, 0, 28)
stateLabel.Position = UDim2.fromOffset(6, 6)
stateLabel.TextXAlignment = Enum.TextXAlignment.Left
stateLabel.BackgroundTransparency = 1
stateLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
stateLabel.Font = Enum.Font.GothamBold
stateLabel.TextSize = 18
stateLabel.Text = "Loading..."
stateLabel.Parent = panel

local infoLabel = Instance.new("TextLabel")
infoLabel.Size = UDim2.new(1, -12, 0, 24)
infoLabel.Position = UDim2.fromOffset(6, 40)
infoLabel.TextXAlignment = Enum.TextXAlignment.Left
infoLabel.BackgroundTransparency = 1
infoLabel.TextColor3 = Color3.fromRGB(208, 208, 208)
infoLabel.Font = Enum.Font.Gotham
infoLabel.TextSize = 15
infoLabel.Text = ""
infoLabel.Parent = panel

local weaponLabel = Instance.new("TextLabel")
weaponLabel.Size = UDim2.new(1, -12, 0, 24)
weaponLabel.Position = UDim2.fromOffset(6, 66)
weaponLabel.TextXAlignment = Enum.TextXAlignment.Left
weaponLabel.BackgroundTransparency = 1
weaponLabel.TextColor3 = Color3.fromRGB(160, 230, 255)
weaponLabel.Font = Enum.Font.Gotham
weaponLabel.TextSize = 15
weaponLabel.Text = ""
weaponLabel.Parent = panel

local toastLabel = Instance.new("TextLabel")
toastLabel.Size = UDim2.new(1, -12, 0, 24)
toastLabel.Position = UDim2.fromOffset(6, 94)
toastLabel.TextXAlignment = Enum.TextXAlignment.Left
toastLabel.BackgroundTransparency = 1
toastLabel.TextColor3 = Color3.fromRGB(255, 247, 140)
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 15
toastLabel.Text = "Click the cookie. Stand on pads to buy upgrades."
toastLabel.Parent = panel

local function getActiveTool()
	local character = player.Character
	if not character then
		return nil
	end
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			return child
		end
	end
	return nil
end

local function updateWeaponUi()
	local tool = getActiveTool()
	if not tool then
		weaponLabel.Text = "Weapon: none equipped"
		return
	end
	local weaponId = tool:GetAttribute("WeaponId") or tool.Name
	local ammo = tool:GetAttribute("Ammo") or 0
	local reserve = tool:GetAttribute("ReserveAmmo") or 0
	local reloading = tool:GetAttribute("Reloading") and " (reloading)" or ""
	weaponLabel.Text = (`Weapon: {weaponId} | Ammo: {ammo}/{reserve}{reloading}`)
end

local function hookTool(tool)
	if not tool:IsA("Tool") then
		return
	end
	for _, attr in ipairs({ "Ammo", "ReserveAmmo", "Reloading" }) do
		tool:GetAttributeChangedSignal(attr):Connect(updateWeaponUi)
	end
end

local function bindCharacter(character)
	character.ChildAdded:Connect(hookTool)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(updateWeaponUi)
		end
	end)
	for _, child in ipairs(character:GetChildren()) do
		hookTool(child)
	end
end

player.CharacterAdded:Connect(bindCharacter)
if player.Character then
	bindCharacter(player.Character)
end

local clickCooldown = 0
mouse.Button1Down:Connect(function()
	local target = mouse.Target
	if target and target.Name == "CookieClicker" then
		if os.clock() - clickCooldown > 0.08 then
			clickCooldown = os.clock()
			remotes.CookieClicked:FireServer()
		end
		return
	end

	local tool = getActiveTool()
	if tool then
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local mouseUnitRay = cam:ScreenPointToRay(mouse.X, mouse.Y)
		remotes.RequestShoot:FireServer(mouseUnitRay.Origin, mouseUnitRay.Direction, tool)
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		local tool = getActiveTool()
		if tool then
			remotes.RequestReload:FireServer(tool)
		end
	end
end)

remotes.GameState.OnClientEvent:Connect(function(state)
	stateLabel.Text = (`Wave {state.Wave} - {state.Status}`)
	local timerText = state.Timer and (` | Next: {state.Timer}s`) or ""
	infoLabel.Text = (`Core HP: {math.floor(state.CoreHealth)}/{math.floor(state.CoreMaxHealth)}{timerText}`)
	updateWeaponUi()
end)

local toastTweenTicket = 0
local function showToast(message)
	toastTweenTicket += 1
	local ticket = toastTweenTicket
	toastLabel.Text = message
	task.delay(3, function()
		if toastTweenTicket == ticket then
			toastLabel.Text = ""
		end
	end)
end

remotes.Toast.OnClientEvent:Connect(showToast)
remotes.WeaponFeedback.OnClientEvent:Connect(showToast)

RunService.RenderStepped:Connect(updateWeaponUi)

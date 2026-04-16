--!strict
-- ScriptType: LocalScript

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local requestStats = remotes:WaitForChild("RequestStats") :: RemoteFunction
local gameState = ReplicatedStorage:WaitForChild("GameState")

local waveValue = gameState:WaitForChild("Wave") :: IntValue
local enemiesAliveValue = gameState:WaitForChild("EnemiesAlive") :: IntValue

local gui = Instance.new("ScreenGui")
gui.Name = "CookiePortHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(360, 180)
panel.Position = UDim2.fromOffset(16, 16)
panel.BackgroundColor3 = Color3.fromRGB(25, 29, 38)
panel.BackgroundTransparency = 0.15
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.Parent = panel

local content = Instance.new("TextLabel")
content.Size = UDim2.fromScale(1, 1)
content.BackgroundTransparency = 1
content.TextXAlignment = Enum.TextXAlignment.Left
content.TextYAlignment = Enum.TextYAlignment.Top
content.TextScaled = false
content.TextSize = 20
content.Font = Enum.Font.GothamBold
content.TextColor3 = Color3.fromRGB(255, 255, 255)
content.Text = "Loading..."
content.Parent = panel

local function refresh()
	local stats = requestStats:InvokeServer()
	if not stats then
		return
	end
	content.Text = string.format(
		"Cookies: %d\nWave: %d\nEnemies Alive: %d\n\nClick Power: %d\nDamage Lv: %d\nFireRate Lv: %d\n\nWeapon Damage: %d\nShot Cooldown: %.2fs",
		stats.Cookies,
		waveValue.Value,
		enemiesAliveValue.Value,
		stats.ClickPowerLevel,
		stats.DamageLevel,
		stats.FireRateLevel,
		stats.Weapon.Damage,
		stats.Weapon.FireCooldown
	)
end

waveValue:GetPropertyChangedSignal("Value"):Connect(refresh)
enemiesAliveValue:GetPropertyChangedSignal("Value"):Connect(refresh)

local leaderstats = player:WaitForChild("leaderstats")
for _, name in ipairs({"Cookies", "ClickPower", "DamageLevel", "FireRateLevel"}) do
	local value = leaderstats:WaitForChild(name)
	value:GetPropertyChangedSignal("Value"):Connect(refresh)
end

refresh()

while true do
	task.wait(0.5)
	refresh()
end

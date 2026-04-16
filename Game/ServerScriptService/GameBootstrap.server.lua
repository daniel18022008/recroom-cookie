--!strict
-- ScriptType: Script

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Weapons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Weapons"))

local remotesFolder = ReplicatedStorage:FindFirstChild("GameRemotes") or Instance.new("Folder")
remotesFolder.Name = "GameRemotes"
remotesFolder.Parent = ReplicatedStorage

do
	local remote = remotesFolder:FindFirstChild("FireWeapon") or Instance.new("RemoteEvent")
	remote.Name = "FireWeapon"
	remote.Parent = remotesFolder
end

local requestStatsRemote = remotesFolder:FindFirstChild("RequestStats") or Instance.new("RemoteFunction")
requestStatsRemote.Name = "RequestStats"
requestStatsRemote.Parent = remotesFolder

local gameStateFolder = ReplicatedStorage:FindFirstChild("GameState") or Instance.new("Folder")
gameStateFolder.Name = "GameState"
gameStateFolder.Parent = ReplicatedStorage

local waveValue = gameStateFolder:FindFirstChild("Wave") or Instance.new("IntValue")
waveValue.Name = "Wave"
waveValue.Value = 1
waveValue.Parent = gameStateFolder

local enemiesAliveValue = gameStateFolder:FindFirstChild("EnemiesAlive") or Instance.new("IntValue")
enemiesAliveValue.Name = "EnemiesAlive"
enemiesAliveValue.Value = 0
enemiesAliveValue.Parent = gameStateFolder

local mapFolder = workspace:FindFirstChild("GameMap") or Instance.new("Folder")
mapFolder.Name = "GameMap"
mapFolder.Parent = workspace

do
	local folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
end

local function createFloor(): BasePart
	local floor = mapFolder:FindFirstChild("ArenaFloor") :: BasePart?
	if floor then
		return floor
	end

	floor = Instance.new("Part")
	floor.Name = "ArenaFloor"
	floor.Anchored = true
	floor.Size = Config.Map.FloorSize
	floor.Position = Vector3.new(0, 0, 0)
	floor.Material = Enum.Material.Slate
	floor.Color = Color3.fromRGB(43, 50, 64)
	floor.Parent = mapFolder
	return floor
end

local function createCookieButton(): ClickDetector
	local existing = mapFolder:FindFirstChild("CookieButton")
	if existing then
		return (existing :: BasePart):FindFirstChildOfClass("ClickDetector") :: ClickDetector
	end

	local button = Instance.new("Part")
	button.Name = "CookieButton"
	button.Anchored = true
	button.Size = Config.CookieButton.Size
	button.Position = Config.CookieButton.Position
	button.Material = Enum.Material.Neon
	button.Shape = Enum.PartType.Cylinder
	button.Color = Color3.fromRGB(255, 196, 110)
	button.Parent = mapFolder

	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 24
	click.Parent = button

	local prompt = Instance.new("BillboardGui")
	prompt.Size = UDim2.fromOffset(260, 60)
	prompt.AlwaysOnTop = true
	prompt.StudsOffset = Vector3.new(0, 6, 0)
	prompt.Parent = button

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Text = "CLICK FOR COOKIES"
	label.Parent = prompt

	return click
end

local function createUpgradePad(name: string, position: Vector3, color: Color3, text: string): BasePart
	local existing = mapFolder:FindFirstChild(name)
	if existing then
		return existing :: BasePart
	end

	local pad = Instance.new("Part")
	pad.Name = name
	pad.Anchored = true
	pad.Size = Vector3.new(14, 1, 14)
	pad.Position = position
	pad.Material = Enum.Material.SmoothPlastic
	pad.Color = color
	pad.Parent = mapFolder

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(280, 100)
	gui.AlwaysOnTop = true
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.Parent = pad

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.2
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.Parent = gui

	return pad
end

local function ensureStarterWeapon()
	local starterPack = game:GetService("StarterPack")
	local tool = starterPack:FindFirstChild(Config.Weapon.Name)
	if tool then
		return
	end

	tool = Instance.new("Tool")
	tool.Name = Config.Weapon.Name
	tool.RequiresHandle = true
	tool.CanBeDropped = false

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 1, 2)
	handle.Color = Color3.fromRGB(255, 232, 130)
	handle.Material = Enum.Material.Neon
	handle.Parent = tool

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0, -1)
	muzzle.Parent = handle

	tool.Parent = starterPack
end

local playerState: {[Player]: {
	Cookies: number,
	ClickPowerLevel: number,
	DamageLevel: number,
	FireRateLevel: number,
	LastClickTime: number,
}} = {}

local function upgradeCost(baseCost: number, growth: number, level: number): number
	return math.floor(baseCost * (growth ^ level))
end

local function setupLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local cookies = Instance.new("IntValue")
	cookies.Name = Config.CurrencyName
	cookies.Value = 0
	cookies.Parent = leaderstats

	local clickPower = Instance.new("IntValue")
	clickPower.Name = "ClickPower"
	clickPower.Value = 1
	clickPower.Parent = leaderstats

	local damage = Instance.new("IntValue")
	damage.Name = "DamageLevel"
	damage.Value = 0
	damage.Parent = leaderstats

	local fireRate = Instance.new("IntValue")
	fireRate.Name = "FireRateLevel"
	fireRate.Value = 0
	fireRate.Parent = leaderstats
end

local function syncPlayerStateToValues(player: Player)
	local state = playerState[player]
	if not state then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return
	end
	(leaderstats:FindFirstChild(Config.CurrencyName) :: IntValue).Value = state.Cookies
	(leaderstats:FindFirstChild("ClickPower") :: IntValue).Value = state.ClickPowerLevel
	(leaderstats:FindFirstChild("DamageLevel") :: IntValue).Value = state.DamageLevel
	(leaderstats:FindFirstChild("FireRateLevel") :: IntValue).Value = state.FireRateLevel
end

local function modifyCookies(player: Player, delta: number)
	local state = playerState[player]
	if not state then
		return
	end
	state.Cookies = math.max(0, state.Cookies + delta)
	syncPlayerStateToValues(player)
end

local clickDetector = createCookieButton()

clickDetector.MouseClick:Connect(function(player: Player)
	local state = playerState[player]
	if not state then
		return
	end
	local now = os.clock()
	if now - state.LastClickTime < Config.CookieButton.Cooldown then
		return
	end
	state.LastClickTime = now
	modifyCookies(player, Config.CookieButton.BaseReward + state.ClickPowerLevel)
end)

local clickPowerPad = createUpgradePad(
	"ClickPowerPad",
	Vector3.new(-26, 0.5, 0),
	Color3.fromRGB(108, 157, 255),
	"UPGRADE CLICK POWER"
)
local damagePad = createUpgradePad(
	"DamagePad",
	Vector3.new(26, 0.5, 0),
	Color3.fromRGB(255, 124, 124),
	"UPGRADE BLASTER DAMAGE"
)
local fireRatePad = createUpgradePad(
	"FireRatePad",
	Vector3.new(0, 0.5, 26),
	Color3.fromRGB(113, 255, 177),
	"UPGRADE FIRE RATE"
)

local touchDebounce: {[Player]: number} = {}

local function onUpgradePadTouched(padType: string, hit: BasePart)
	local character = hit.Parent
	if not character then
		return
	end
	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end

	local lastTouch = touchDebounce[player] or 0
	local now = os.clock()
	if now - lastTouch < 0.5 then
		return
	end
	touchDebounce[player] = now

	local state = playerState[player]
	if not state then
		return
	end

	if padType == "ClickPower" then
		local level = state.ClickPowerLevel - 1
		local cfg = Config.Upgrades.ClickPower
		local cost = upgradeCost(cfg.BaseCost, cfg.Growth, level)
		if state.Cookies >= cost then
			state.Cookies -= cost
			state.ClickPowerLevel += cfg.Delta
		end
	elseif padType == "Damage" then
		local level = state.DamageLevel
		local cfg = Config.Upgrades.Damage
		local cost = upgradeCost(cfg.BaseCost, cfg.Growth, level)
		if state.Cookies >= cost then
			state.Cookies -= cost
			state.DamageLevel += 1
		end
	elseif padType == "FireRate" then
		local level = state.FireRateLevel
		local cfg = Config.Upgrades.FireRate
		local cost = upgradeCost(cfg.BaseCost, cfg.Growth, level)
		if state.Cookies >= cost then
			state.Cookies -= cost
			state.FireRateLevel += 1
		end
	end

	syncPlayerStateToValues(player)
end

clickPowerPad.Touched:Connect(function(hit)
	onUpgradePadTouched("ClickPower", hit)
end)

fireRatePad.Touched:Connect(function(hit)
	onUpgradePadTouched("FireRate", hit)
end)

damagePad.Touched:Connect(function(hit)
	onUpgradePadTouched("Damage", hit)
end)

requestStatsRemote.OnServerInvoke = function(player: Player)
	local state = playerState[player]
	if not state then
		return nil
	end
	local effective = Weapons.applyUpgrades({
		Damage = Config.Weapon.BaseDamage,
		FireCooldown = Config.Weapon.BaseFireCooldown,
		ClipSize = Config.Weapon.ClipSize,
		ReloadTime = Config.Weapon.ReloadTime,
		Range = Config.Weapon.Range,
	}, state.DamageLevel, state.FireRateLevel)

	return {
		Cookies = state.Cookies,
		ClickPowerLevel = state.ClickPowerLevel,
		DamageLevel = state.DamageLevel,
		FireRateLevel = state.FireRateLevel,
		Weapon = effective,
	}
end

Players.PlayerAdded:Connect(function(player)
	playerState[player] = {
		Cookies = 0,
		ClickPowerLevel = 1,
		DamageLevel = 0,
		FireRateLevel = 0,
		LastClickTime = 0,
	}
	setupLeaderstats(player)
	syncPlayerStateToValues(player)
end)

Players.PlayerRemoving:Connect(function(player)
	playerState[player] = nil
	touchDebounce[player] = nil
end)

createFloor()
ensureStarterWeapon()

_G.CookiePortState = {
	ModifyCookies = modifyCookies,
	GetState = function(player: Player)
		return playerState[player]
	end,
}

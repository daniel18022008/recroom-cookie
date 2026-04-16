-- Script (ServerScriptService/GameServer)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modulesFolder = ReplicatedStorage:FindFirstChild("Modules")
if not modulesFolder then
	modulesFolder = Instance.new("Folder")
	modulesFolder.Name = "Modules"
	modulesFolder.Parent = ReplicatedStorage
end

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local WeaponProfiles = require(ReplicatedStorage.Modules.WeaponProfiles)

local PlayerDataService = require(script.Modules.PlayerDataService)
local EnemyService = require(script.Modules.EnemyService)
local WeaponService = require(script.Modules.WeaponService)

local function createArena()
	local arena = workspace:FindFirstChild("GameArena")
	if arena then
		arena:Destroy()
	end

	arena = Instance.new("Model")
	arena.Name = "GameArena"
	arena.Parent = workspace

	local basePlate = Instance.new("Part")
	basePlate.Name = "BasePlate"
	basePlate.Size = Vector3.new(260, 2, 260)
	basePlate.Anchored = true
	basePlate.Material = Enum.Material.Concrete
	basePlate.Color = Color3.fromRGB(77, 77, 77)
	basePlate.Position = Vector3.new(0, -1, 0)
	basePlate.Parent = arena

	local cookie = Instance.new("Part")
	cookie.Name = "CookieClicker"
	cookie.Shape = Enum.PartType.Cylinder
	cookie.Size = Vector3.new(3, 18, 18)
	cookie.Orientation = Vector3.new(0, 0, 90)
	cookie.Material = Enum.Material.Sand
	cookie.Color = Color3.fromRGB(193, 138, 73)
	cookie.Position = Vector3.new(0, 6, 0)
	cookie.Anchored = true
	cookie.Parent = arena

	local core = Instance.new("Part")
	core.Name = "CookieCore"
	core.Size = Vector3.new(10, 16, 10)
	core.Position = Vector3.new(0, 8, -22)
	core.Anchored = true
	core.Material = Enum.Material.Neon
	core.Color = Color3.fromRGB(255, 211, 74)
	core.Parent = arena

	local enemiesFolder = Instance.new("Folder")
	enemiesFolder.Name = "Enemies"
	enemiesFolder.Parent = arena

	local shop = Instance.new("Folder")
	shop.Name = "ShopPads"
	shop.Parent = arena

	local function addPad(name, position, color)
		local pad = Instance.new("Part")
		pad.Name = name
		pad.Size = Vector3.new(10, 1, 10)
		pad.Anchored = true
		pad.Material = Enum.Material.Neon
		pad.Color = color
		pad.Position = position
		pad.Parent = shop
		return pad
	end

	addPad("Damage", Vector3.new(-20, 0.5, 20), Color3.fromRGB(255, 90, 90))
	addPad("Click", Vector3.new(0, 0.5, 20), Color3.fromRGB(88, 201, 255))
	addPad("Core", Vector3.new(20, 0.5, 20), Color3.fromRGB(109, 255, 109))
	addPad("BuyRangerRifle", Vector3.new(40, 0.5, 20), Color3.fromRGB(255, 196, 80))

	return arena
end

local function createRemotes()
	local remotes = ReplicatedStorage:FindFirstChild("GameRemotes")
	if remotes then
		remotes:Destroy()
	end

	remotes = Instance.new("Folder")
	remotes.Name = "GameRemotes"
	remotes.Parent = ReplicatedStorage

	for _, name in ipairs({
		"RequestShoot",
		"RequestReload",
		"CookieClicked",
		"RequestPurchase",
		"GameState",
		"WeaponFeedback",
		"Toast",
	}) do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = remotes
	end

	return remotes
end

local arena = createArena()
local remotes = createRemotes()

local playerDataService = PlayerDataService.new()
local enemyService = EnemyService.new(arena)
local weaponService = WeaponService.new(playerDataService)

local gameState = {
	Wave = 0,
	CoreHealth = GameConfig.BaseCoreMaxHealth,
	CoreMaxHealth = GameConfig.BaseCoreMaxHealth,
	Status = "Intermission",
}

local function broadcastState()
	remotes.GameState:FireAllClients(gameState)
end

local function recomputeCoreMax()
	local sumBonus = 0
	for _, player in ipairs(Players:GetPlayers()) do
		sumBonus += playerDataService:GetCoreHealthBonus(player)
	end
	gameState.CoreMaxHealth = GameConfig.BaseCoreMaxHealth + sumBonus
	gameState.CoreHealth = math.clamp(gameState.CoreHealth, 0, gameState.CoreMaxHealth)
end

local function setCoreHealth(value)
	gameState.CoreHealth = math.clamp(value, 0, gameState.CoreMaxHealth)
	arena.CookieCore.Color = gameState.CoreHealth > 0 and Color3.fromRGB(255, 211, 74) or Color3.fromRGB(40, 40, 40)
	broadcastState()
end

local function onCoreDamaged(amount)
	if gameState.Status ~= "Wave" then
		return
	end
	setCoreHealth(gameState.CoreHealth - amount)
	if gameState.CoreHealth <= 0 then
		gameState.Status = "Defeat"
		broadcastState()
	end
end

enemyService:Start(onCoreDamaged)

local function grantStarterKit(player)
	for weaponId, _ in pairs(WeaponProfiles) do
		if playerDataService:HasWeapon(player, weaponId) then
			weaponService:GiveWeapon(player, weaponId)
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	playerDataService:CreateProfile(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.3)
		grantStarterKit(player)
	end)
	if player.Character then
		grantStarterKit(player)
	end
	broadcastState()
end)

Players.PlayerRemoving:Connect(function(player)
	playerDataService:DestroyProfile(player)
	recomputeCoreMax()
	broadcastState()
end)

remotes.CookieClicked.OnServerEvent:Connect(function(player)
	if gameState.Status == "Defeat" then
		return
	end
	local reward = playerDataService:GetClickReward(player)
	local total = playerDataService:AddCookies(player, reward)
	remotes.Toast:FireClient(player, `+{reward} cookies (total: {total})`)
end)

local function processPurchase(player, itemId)
	if itemId == "RangerRifle" then
		local data = WeaponProfiles.RangerRifle
		if playerDataService:HasWeapon(player, "RangerRifle") then
			remotes.Toast:FireClient(player, "You already own this weapon.")
			return
		end
		if not playerDataService:TrySpend(player, data.Cost) then
			remotes.Toast:FireClient(player, "Not enough cookies.")
			return
		end
		playerDataService:OwnWeapon(player, "RangerRifle")
		weaponService:GiveWeapon(player, "RangerRifle")
		remotes.Toast:FireClient(player, "Purchased Ranger Rifle.")
		return
	end

	local ok, reason = playerDataService:TryUpgrade(player, itemId)
	if ok then
		if itemId == "Core" then
			recomputeCoreMax()
			setCoreHealth(gameState.CoreHealth + GameConfig.Upgrades.Core.BonusFlat)
		end
		remotes.Toast:FireClient(player, `Upgraded {itemId}.`)
		return
	end

	if reason == "Max" then
		remotes.Toast:FireClient(player, `{itemId} is maxed.`)
	elseif reason == "NotEnough" then
		remotes.Toast:FireClient(player, "Not enough cookies.")
	end
end

remotes.RequestPurchase.OnServerEvent:Connect(processPurchase)

remotes.RequestReload.OnServerEvent:Connect(function(player, tool)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then
		return
	end
	weaponService:TryStartReload(tool)
end)

remotes.RequestShoot.OnServerEvent:Connect(function(player, origin, direction, tool)
	if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
		return
	end
	if direction.Magnitude <= 0 then
		return
	end
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then
		return
	end

	local ok, enemy, damageOrNil = weaponService:TryShoot(player, origin, direction, tool)
	if not ok then
		return
	end
	if enemy and damageOrNil then
		local killed, reward = enemyService:DamageEnemy(enemy, damageOrNil)
		if killed then
			playerDataService:AddCookies(player, reward)
			remotes.WeaponFeedback:FireClient(player, `Eliminated enemy (+{reward} cookies)`)
		end
	end
end)

local function setupShopPads()
	for _, pad in ipairs(arena.ShopPads:GetChildren()) do
		if not pad:IsA("BasePart") then
			continue
		end
		pad.Touched:Connect(function(hit)
			local character = hit.Parent
			local player = character and Players:GetPlayerFromCharacter(character)
			if not player then
				return
			end
			if pad.Name == "BuyRangerRifle" then
				processPurchase(player, "RangerRifle")
				return
			end
			if GameConfig.Upgrades[pad.Name] then
				processPurchase(player, pad.Name)
			end
		end)
	end
end

setupShopPads()

local function runLoop()
	while true do
		if #Players:GetPlayers() == 0 then
			task.wait(1)
			continue
		end

		gameState.Status = "Intermission"
		for t = GameConfig.IntermissionSeconds, 0, -1 do
			gameState.Timer = t
			broadcastState()
			task.wait(1)
		end

		gameState.Wave += 1
		gameState.Status = "Wave"
		recomputeCoreMax()
		setCoreHealth(gameState.CoreMaxHealth)

		local spawnTarget = GameConfig.Progression.EnemiesPerWaveBase + ((gameState.Wave - 1) * GameConfig.Progression.EnemiesPerWaveGrowth)
		local spawned = 0
		while spawned < spawnTarget and gameState.Status == "Wave" do
			enemyService:SpawnEnemy(gameState.Wave)
			spawned += 1
			gameState.Spawned = spawned
			gameState.TotalThisWave = spawnTarget
			broadcastState()
			task.wait(GameConfig.EnemySpawnInterval)
		end

		while enemyService:GetAliveCount() > 0 and gameState.Status == "Wave" do
			broadcastState()
			task.wait(0.5)
		end

		if gameState.Status == "Defeat" then
			for _, enemy in ipairs(arena.Enemies:GetChildren()) do
				enemy:Destroy()
			end
			gameState.Wave = 0
			gameState.Status = "Intermission"
			gameState.Timer = GameConfig.IntermissionSeconds
			setCoreHealth(gameState.CoreMaxHealth)
		else
			gameState.Status = "WaveComplete"
			for t = GameConfig.WaveBreakSeconds, 0, -1 do
				gameState.Timer = t
				broadcastState()
				task.wait(1)
			end
		end
	end
end

task.spawn(runLoop)

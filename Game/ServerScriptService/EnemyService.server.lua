--!strict
-- ScriptType: Script

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local EnemyArchetypes = require(ServerStorage:WaitForChild("EnemyArchetypes"))

local gameState = ReplicatedStorage:WaitForChild("GameState")
local waveValue = gameState:WaitForChild("Wave") :: IntValue
local enemiesAliveValue = gameState:WaitForChild("EnemiesAlive") :: IntValue

local enemyFolder = workspace:WaitForChild("Enemies")

export type EnemyData = {
	Model: Model,
	Humanoid: Humanoid,
	Reward: number,
	TargetPosition: Vector3,
}

local activeEnemies: {EnemyData} = {}
local waveInProgress = false

local function getRandomArchetype()
	return EnemyArchetypes[math.random(1, #EnemyArchetypes)]
end

local function getSpawnPosition(): Vector3
	local theta = math.random() * math.pi * 2
	local radius = Config.Map.EnemySpawnRadius
	return Vector3.new(math.cos(theta) * radius, Config.Map.SpawnHeight, math.sin(theta) * radius)
end

local function createEnemy(waveNumber: number): EnemyData
	local archetype = getRandomArchetype()
	local model = Instance.new("Model")
	model.Name = archetype.Name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = archetype.Size
	root.Anchored = false
	root.CanCollide = true
	root.Color = archetype.Color
	root.Material = Enum.Material.SmoothPlastic
	root.Position = getSpawnPosition()
	root.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(2, 1, 1)
	head.Position = root.Position + Vector3.new(0, archetype.Size.Y * 0.55, 0)
	head.Color = Color3.fromRGB(255, 255, 255)
	head.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = root

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = Config.Enemy.BaseHealth * (1 + (waveNumber - 1) * 0.22) * archetype.HealthMultiplier
	humanoid.Health = humanoid.MaxHealth
	humanoid.WalkSpeed = Config.Enemy.BaseSpeed * (1 + (waveNumber - 1) * 0.04) * archetype.SpeedMultiplier
	humanoid.Parent = model

	model.PrimaryPart = root
	model:PivotTo(CFrame.new(root.Position))
	model.Parent = enemyFolder

	local reward = math.floor(Config.Enemy.BaseReward * (1 + (waveNumber - 1) * 0.2) * archetype.RewardMultiplier)

	return {
		Model = model,
		Humanoid = humanoid,
		Reward = reward,
		TargetPosition = Config.Map.EnemyGoalPosition,
	}
end

local function rewardPlayer(player: Player?, amount: number)
	if not player then
		return
	end
	local stateApi = _G.CookiePortState
	if stateApi and stateApi.ModifyCookies then
		stateApi.ModifyCookies(player, amount)
	end
end

local function startWave(waveNumber: number)
	waveInProgress = true
	waveValue.Value = waveNumber

	local count = Config.Enemy.WaveStartCount + (waveNumber - 1) * Config.Enemy.WaveGrowth

	for i = 1, count do
		table.insert(activeEnemies, createEnemy(waveNumber))
		enemiesAliveValue.Value = #activeEnemies
		task.wait(Config.Enemy.SpawnInterval)
	end
end

local function onEnemyDied(enemy: EnemyData, killerUserId: number?)
	for i, v in ipairs(activeEnemies) do
		if v == enemy then
			table.remove(activeEnemies, i)
			break
		end
	end
	enemiesAliveValue.Value = #activeEnemies

	local player: Player? = nil
	if killerUserId then
		player = Players:GetPlayerByUserId(killerUserId)
	end
	rewardPlayer(player, enemy.Reward)

	enemy.Model:Destroy()
end

local function setupEnemyDeathTracking(enemy: EnemyData)
	enemy.Humanoid.Died:Connect(function()
		local killerTag = enemy.Humanoid:FindFirstChild("LastHitBy")
		local killerUserId: number? = nil
		if killerTag and killerTag:IsA("IntValue") then
			killerUserId = killerTag.Value
		end
		onEnemyDied(enemy, killerUserId)
	end)
end

RunService.Heartbeat:Connect(function(_dt)
	for _, enemy in ipairs(activeEnemies) do
		if enemy.Model.Parent and enemy.Humanoid.Health > 0 then
			enemy.Humanoid:MoveTo(enemy.TargetPosition)
		end
	end

	if not waveInProgress then
		waveInProgress = true
		task.spawn(function()
			local wave = waveValue.Value
			startWave(wave)
			for _, enemy in ipairs(activeEnemies) do
				setupEnemyDeathTracking(enemy)
			end
			while #activeEnemies > 0 do
				task.wait(0.5)
			end
			task.wait(4)
			waveValue.Value += 1
			waveInProgress = false
		end)
	end
end)

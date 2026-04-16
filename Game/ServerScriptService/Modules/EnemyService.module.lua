-- ModuleScript (ServerScriptService/Modules/EnemyService)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local EnemyProfiles = require(ReplicatedStorage.Modules.EnemyProfiles)

local EnemyService = {}
EnemyService.__index = EnemyService

local function pickProfile()
	local total = 0
	for _, profile in ipairs(EnemyProfiles) do
		total += profile.Weight
	end

	local roll = math.random() * total
	local cursor = 0
	for _, profile in ipairs(EnemyProfiles) do
		cursor += profile.Weight
		if roll <= cursor then
			return profile
		end
	end
	return EnemyProfiles[1]
end

function EnemyService.new(arenaModel)
	local self = setmetatable({}, EnemyService)
	self._arena = arenaModel
	self._enemies = {}
	self._basePart = arenaModel:WaitForChild("CookieCore")
	self._alive = 0
	self._updater = nil
	return self
end

function EnemyService:Start(onCoreDamaged)
	if self._updater then
		return
	end
	self._updater = RunService.Heartbeat:Connect(function(dt)
		for enemy, state in pairs(self._enemies) do
			if enemy.Parent and state.Humanoid.Health > 0 then
				local basePos = self._basePart.Position
				local root = state.Root
				local direction = (basePos - root.Position)
				if direction.Magnitude > 4 then
					root.AssemblyLinearVelocity = direction.Unit * state.Speed
				else
					root.AssemblyLinearVelocity = Vector3.zero
					state.TouchCd -= dt
					if state.TouchCd <= 0 then
						state.TouchCd = GameConfig.EnemyTouchCooldown
						onCoreDamaged(state.Damage)
					end
				end
			else
				self._enemies[enemy] = nil
			end
		end
	end)
end

function EnemyService:Stop()
	if self._updater then
		self._updater:Disconnect()
		self._updater = nil
	end
end

function EnemyService:GetAliveCount()
	local count = 0
	for model in pairs(self._enemies) do
		if model.Parent then
			count += 1
		end
	end
	self._alive = count
	return count
end

function EnemyService:SpawnEnemy(wave)
	local profile = pickProfile()
	local stats = GameConfig.Progression
	local maxHealth = (stats.EnemyHealthBase * (1 + (wave - 1) * stats.EnemyHealthGrowth)) * profile.MaxHealthMult
	local damage = (stats.EnemyDamageBase * (1 + (wave - 1) * stats.EnemyDamageGrowth)) * profile.DamageMult
	local speed = (stats.EnemySpeedBase * (1 + (wave - 1) * stats.EnemySpeedGrowth)) * profile.SpeedMult

	local radius = GameConfig.EnemySpawnDistance
	local theta = math.random() * math.pi * 2
	local spawnPos = self._basePart.Position + Vector3.new(math.cos(theta) * radius, 4, math.sin(theta) * radius)

	local enemy = Instance.new("Model")
	enemy.Name = (`Enemy_{profile.Id}`)
	enemy:SetAttribute("Enemy", true)
	enemy:SetAttribute("Reward", math.floor(8 * wave * profile.RewardMult))

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = profile.Size
	root.Material = Enum.Material.Slate
	root.Color = profile.Color
	root.CanCollide = true
	root.Position = spawnPos
	root.Parent = enemy

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(2, 2, 2)
	head.Position = spawnPos + Vector3.new(0, profile.Size.Y * 0.35, 0)
	head.Color = Color3.new(1, 1, 1)
	head.CanCollide = false
	head.Parent = enemy

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = root

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth
	humanoid.WalkSpeed = speed
	humanoid.Parent = enemy

	enemy.PrimaryPart = root
	enemy.Parent = self._arena:WaitForChild("Enemies")

	self._enemies[enemy] = {
		Humanoid = humanoid,
		Root = root,
		Damage = damage,
		Speed = speed,
		TouchCd = 0,
	}

	humanoid.Died:Connect(function()
		self._enemies[enemy] = nil
		task.defer(function()
			enemy:Destroy()
		end)
	end)

	return enemy
end

function EnemyService:DamageEnemy(enemy, amount)
	local state = self._enemies[enemy]
	if not state then
		return false, 0
	end
	state.Humanoid:TakeDamage(amount)
	if state.Humanoid.Health <= 0 then
		return true, enemy:GetAttribute("Reward") or 0
	end
	return false, 0
end

return EnemyService

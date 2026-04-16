--!strict
-- ScriptType: ModuleScript

local Config = {
	CurrencyName = "Cookies",
	Map = {
		FloorSize = Vector3.new(320, 1, 320),
		SpawnHeight = 6,
		EnemySpawnRadius = 120,
		EnemyGoalPosition = Vector3.new(0, 3, 0),
	},
	CookieButton = {
		Position = Vector3.new(0, 4, 0),
		Size = Vector3.new(16, 16, 2),
		BaseReward = 1,
		Cooldown = 0.15,
	},
	Upgrades = {
		ClickPower = { BaseCost = 25, Growth = 1.35, Delta = 1 },
		Damage = { BaseCost = 50, Growth = 1.4, Delta = 2 },
		FireRate = { BaseCost = 80, Growth = 1.45, Delta = 0.05 },
	},
	Weapon = {
		Name = "CookieBlaster",
		ClipSize = 20,
		ReloadTime = 1.2,
		BaseDamage = 8,
		BaseFireCooldown = 0.25,
		Range = 300,
	},
	Enemy = {
		BaseHealth = 35,
		BaseSpeed = 10,
		BaseReward = 12,
		SpawnInterval = 1.2,
		WaveStartCount = 6,
		WaveGrowth = 2,
	},
}

return Config

-- ModuleScript (ReplicatedStorage/Modules/GameConfig)

local GameConfig = {
	CookieClickReward = 1,
	HeadshotMultiplier = 1.75,
	BaseCoreMaxHealth = 500,
	IntermissionSeconds = 15,
	WaveBreakSeconds = 8,
	EnemySpawnInterval = 1.25,
	EnemySpawnDistance = 120,
	EnemyTouchDamage = 15,
	EnemyTouchCooldown = 1.2,
	Progression = {
		EnemyHealthBase = 70,
		EnemyHealthGrowth = 0.2,
		EnemyDamageBase = 12,
		EnemyDamageGrowth = 0.12,
		EnemySpeedBase = 11,
		EnemySpeedGrowth = 0.04,
		EnemiesPerWaveBase = 6,
		EnemiesPerWaveGrowth = 2,
	},
	Weapons = {
		StarterBlaster = {
			DisplayName = "Starter Blaster",
			Damage = 20,
			FireRate = 5,
			MagazineSize = 12,
			ReloadSeconds = 1.5,
			Range = 380,
			SpreadDegrees = 1.6,
			Cost = 0,
		},
		RangerRifle = {
			DisplayName = "Ranger Rifle",
			Damage = 48,
			FireRate = 2.2,
			MagazineSize = 6,
			ReloadSeconds = 2.2,
			Range = 700,
			SpreadDegrees = 0.35,
			Cost = 350,
		},
	},
	Upgrades = {
		Damage = {
			BaseCost = 25,
			CostGrowth = 1.65,
			BonusPerLevel = 0.14,
			Cap = 30,
		},
		Click = {
			BaseCost = 20,
			CostGrowth = 1.45,
			BonusFlat = 1,
			Cap = 40,
		},
		Core = {
			BaseCost = 60,
			CostGrowth = 1.75,
			BonusFlat = 125,
			Cap = 12,
		},
	},
}

return GameConfig

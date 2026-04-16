--!strict
-- ScriptType: ModuleScript

local EnemyArchetypes = {
	{
		Name = "CrumbCrawler",
		Color = Color3.fromRGB(255, 188, 92),
		Size = Vector3.new(4, 4, 4),
		HealthMultiplier = 1.0,
		SpeedMultiplier = 1.0,
		RewardMultiplier = 1.0,
	},
	{
		Name = "SugarTank",
		Color = Color3.fromRGB(255, 119, 119),
		Size = Vector3.new(6, 6, 6),
		HealthMultiplier = 1.8,
		SpeedMultiplier = 0.8,
		RewardMultiplier = 1.5,
	},
	{
		Name = "MintRunner",
		Color = Color3.fromRGB(122, 255, 188),
		Size = Vector3.new(3, 3, 3),
		HealthMultiplier = 0.8,
		SpeedMultiplier = 1.45,
		RewardMultiplier = 1.2,
	},
}

return EnemyArchetypes

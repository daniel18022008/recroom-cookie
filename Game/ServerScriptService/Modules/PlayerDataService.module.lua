-- ModuleScript (ServerScriptService/Modules/PlayerDataService)

local Players = game:GetService("Players")

local GameConfig = require(game:GetService("ReplicatedStorage").Modules.GameConfig)

local PlayerDataService = {}
PlayerDataService.__index = PlayerDataService

function PlayerDataService.new()
	local self = setmetatable({}, PlayerDataService)
	self._profiles = {}
	return self
end

function PlayerDataService:CreateProfile(player)
	local profile = {
		Cookies = 0,
		LifetimeCookies = 0,
		DamageLevel = 0,
		ClickLevel = 0,
		CoreLevel = 0,
		OwnedWeapons = { StarterBlaster = true },
	}
	self._profiles[player] = profile

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local cookies = Instance.new("IntValue")
	cookies.Name = "Cookies"
	cookies.Parent = leaderstats

	self:SyncLeaderstats(player)
	return profile
end

function PlayerDataService:GetProfile(player)
	return self._profiles[player]
end

function PlayerDataService:DestroyProfile(player)
	self._profiles[player] = nil
end

function PlayerDataService:AddCookies(player, amount)
	local profile = self._profiles[player]
	if not profile then
		return 0
	end
	profile.Cookies += amount
	profile.LifetimeCookies += math.max(amount, 0)
	self:SyncLeaderstats(player)
	return profile.Cookies
end

function PlayerDataService:TrySpend(player, amount)
	local profile = self._profiles[player]
	if not profile then
		return false
	end
	if profile.Cookies < amount then
		return false
	end
	profile.Cookies -= amount
	self:SyncLeaderstats(player)
	return true
end

function PlayerDataService:GetClickReward(player)
	local profile = self._profiles[player]
	if not profile then
		return GameConfig.CookieClickReward
	end
	return GameConfig.CookieClickReward + (profile.ClickLevel * GameConfig.Upgrades.Click.BonusFlat)
end

function PlayerDataService:GetDamageMultiplier(player)
	local profile = self._profiles[player]
	if not profile then
		return 1
	end
	return 1 + (profile.DamageLevel * GameConfig.Upgrades.Damage.BonusPerLevel)
end

function PlayerDataService:GetCoreHealthBonus(player)
	local profile = self._profiles[player]
	if not profile then
		return 0
	end
	return profile.CoreLevel * GameConfig.Upgrades.Core.BonusFlat
end

function PlayerDataService:GetUpgradeCost(upgradeName, currentLevel)
	local config = GameConfig.Upgrades[upgradeName]
	if not config then
		return math.huge
	end
	return math.floor(config.BaseCost * (config.CostGrowth ^ currentLevel))
end

function PlayerDataService:TryUpgrade(player, upgradeName)
	local profile = self._profiles[player]
	local config = GameConfig.Upgrades[upgradeName]
	if not profile or not config then
		return false, "Invalid"
	end

	local levelKey = (`{upgradeName}Level`)
	local current = profile[levelKey]
	if current >= config.Cap then
		return false, "Max"
	end

	local cost = self:GetUpgradeCost(upgradeName, current)
	if not self:TrySpend(player, cost) then
		return false, "NotEnough"
	end

	profile[levelKey] += 1
	self:SyncLeaderstats(player)
	return true, cost
end

function PlayerDataService:OwnWeapon(player, weaponId)
	local profile = self._profiles[player]
	if profile then
		profile.OwnedWeapons[weaponId] = true
	end
end

function PlayerDataService:HasWeapon(player, weaponId)
	local profile = self._profiles[player]
	if not profile then
		return false
	end
	return profile.OwnedWeapons[weaponId] == true
end

function PlayerDataService:SyncLeaderstats(player)
	local profile = self._profiles[player]
	if not profile then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local cookies = leaderstats:FindFirstChild("Cookies")
		if cookies then
			cookies.Value = profile.Cookies
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	-- no-op hook for explicit lifetime clarity
end)

return PlayerDataService

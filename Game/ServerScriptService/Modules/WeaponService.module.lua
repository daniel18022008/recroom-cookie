-- ModuleScript (ServerScriptService/Modules/WeaponService)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local WeaponProfiles = require(ReplicatedStorage.Modules.WeaponProfiles)

local WeaponService = {}
WeaponService.__index = WeaponService

function WeaponService.new(playerDataService)
	local self = setmetatable({}, WeaponService)
	self._playerDataService = playerDataService
	self._weaponStates = {}
	return self
end

function WeaponService:GiveWeapon(player, weaponId)
	local profile = WeaponProfiles[weaponId]
	if not profile then
		return nil
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return nil
	end

	if backpack:FindFirstChild(weaponId) or (player.Character and player.Character:FindFirstChild(weaponId)) then
		return nil
	end

	local tool = Instance.new("Tool")
	tool.Name = weaponId
	tool.RequiresHandle = true
	tool.CanBeDropped = false

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1, 1, 3)
	handle.BrickColor = BrickColor.new("Really black")
	handle.Material = Enum.Material.Metal
	handle.Parent = tool

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0, -1.4)
	muzzle.Parent = handle

	tool:SetAttribute("WeaponId", weaponId)
	tool:SetAttribute("Ammo", profile.MagazineSize)
	tool:SetAttribute("ReserveAmmo", profile.MagazineSize * 8)
	tool:SetAttribute("Reloading", false)
	tool:SetAttribute("LastShotAt", 0)

	self._weaponStates[tool] = {
		Owner = player,
		WeaponId = weaponId,
	}

	tool.Destroying:Connect(function()
		self._weaponStates[tool] = nil
	end)

	tool.Parent = backpack
	return tool
end

function WeaponService:TryStartReload(tool)
	local state = self._weaponStates[tool]
	if not state then
		return false
	end

	local profile = WeaponProfiles[state.WeaponId]
	if not profile then
		return false
	end

	if tool:GetAttribute("Reloading") then
		return false
	end

	local ammo = tool:GetAttribute("Ammo") or 0
	local reserve = tool:GetAttribute("ReserveAmmo") or 0
	if ammo >= profile.MagazineSize or reserve <= 0 then
		return false
	end

	tool:SetAttribute("Reloading", true)
	task.delay(profile.ReloadSeconds, function()
		if not tool.Parent then
			return
		end
		local currentAmmo = tool:GetAttribute("Ammo") or 0
		local currentReserve = tool:GetAttribute("ReserveAmmo") or 0
		local needed = math.max(profile.MagazineSize - currentAmmo, 0)
		local moved = math.min(needed, currentReserve)
		tool:SetAttribute("Ammo", currentAmmo + moved)
		tool:SetAttribute("ReserveAmmo", currentReserve - moved)
		tool:SetAttribute("Reloading", false)
	end)
	return true
end

function WeaponService:TryShoot(player, origin, direction, activeTool)
	if not activeTool then
		return false, "NoTool"
	end
	local state = self._weaponStates[activeTool]
	if not state or state.Owner ~= player then
		return false, "NotOwner"
	end

	local weaponProfile = WeaponProfiles[state.WeaponId]
	if not weaponProfile then
		return false, "BadWeapon"
	end

	if activeTool:GetAttribute("Reloading") then
		return false, "Reloading"
	end

	local now = os.clock()
	local lastShotAt = activeTool:GetAttribute("LastShotAt") or 0
	local minInterval = 1 / weaponProfile.FireRate
	if now - lastShotAt < minInterval then
		return false, "RateLimited"
	end

	local ammo = activeTool:GetAttribute("Ammo") or 0
	if ammo <= 0 then
		self:TryStartReload(activeTool)
		return false, "NoAmmo"
	end

	local character = player.Character
	if not character then
		return false, "NoCharacter"
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false, "NoRoot"
	end

	local dir = direction.Unit
	local spreadRadians = math.rad(weaponProfile.SpreadDegrees)
	local spreadOffset = Vector3.new(
		(math.random() - 0.5) * spreadRadians,
		(math.random() - 0.5) * spreadRadians,
		(math.random() - 0.5) * spreadRadians
	)
	dir = (dir + spreadOffset).Unit

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character }

	local cast = workspace:Raycast(origin, dir * weaponProfile.Range, rayParams)
	activeTool:SetAttribute("Ammo", ammo - 1)
	activeTool:SetAttribute("LastShotAt", now)

	if not cast then
		return true, nil, nil
	end

	local hitPart = cast.Instance
	local enemyModel = hitPart:FindFirstAncestorOfClass("Model")
	if enemyModel and enemyModel:GetAttribute("Enemy") then
		local baseDamage = weaponProfile.Damage * self._playerDataService:GetDamageMultiplier(player)
		if hitPart.Name == "Head" then
			baseDamage *= GameConfig.HeadshotMultiplier
		end
		return true, enemyModel, baseDamage
	end

	local marker = Instance.new("Part")
	marker.Anchored = true
	marker.CanCollide = false
	marker.Size = Vector3.new(0.25, 0.25, 0.25)
	marker.Shape = Enum.PartType.Ball
	marker.Material = Enum.Material.Neon
	marker.Color = Color3.fromRGB(255, 247, 96)
	marker.Position = cast.Position
	marker.Parent = workspace
	Debris:AddItem(marker, 0.08)

	return true, nil, nil
end

return WeaponService

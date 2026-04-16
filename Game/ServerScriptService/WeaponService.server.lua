--!strict
-- ScriptType: Script

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Weapons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Weapons"))
local GunDefinitions = require(ServerStorage:WaitForChild("GunDefinitions"))

local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local fireWeaponRemote = remotes:WaitForChild("FireWeapon") :: RemoteEvent

local weaponState: {[Player]: {
	LastShotTime: number,
	Ammo: number,
	Reloading: boolean,
}} = {}

local function ensurePlayerState(player: Player)
	if weaponState[player] then
		return
	end
	weaponState[player] = {
		LastShotTime = 0,
		Ammo = Config.Weapon.ClipSize,
		Reloading = false,
	}
end

local function beginReload(player: Player)
	local state = weaponState[player]
	if not state or state.Reloading then
		return
	end
	state.Reloading = true
	task.delay(Config.Weapon.ReloadTime, function()
		if weaponState[player] then
			state.Ammo = Config.Weapon.ClipSize
			state.Reloading = false
		end
	end)
end

local function getEffectiveStats(player: Player)
	local stateApi = _G.CookiePortState
	if not stateApi or not stateApi.GetState then
		return nil
	end
	local pState = stateApi.GetState(player)
	if not pState then
		return nil
	end
	return Weapons.applyUpgrades({
		Damage = Config.Weapon.BaseDamage,
		FireCooldown = Config.Weapon.BaseFireCooldown,
		ClipSize = Config.Weapon.ClipSize,
		ReloadTime = Config.Weapon.ReloadTime,
		Range = Config.Weapon.Range,
	}, pState.DamageLevel, pState.FireRateLevel)
end

local function raycastForTarget(origin: Vector3, direction: Vector3, character: Model?): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filter = {workspace:FindFirstChild("GameMap")}
	if character then
		table.insert(filter, character)
	end
	params.FilterDescendantsInstances = filter
	return workspace:Raycast(origin, direction, params)
end

local function markKiller(humanoid: Humanoid, player: Player)
	local old = humanoid:FindFirstChild("LastHitBy")
	if old then
		old:Destroy()
	end
	local tag = Instance.new("IntValue")
	tag.Name = "LastHitBy"
	tag.Value = player.UserId
	tag.Parent = humanoid
	task.delay(6, function()
		if tag.Parent then
			tag:Destroy()
		end
	end)
end

fireWeaponRemote.OnServerEvent:Connect(function(player: Player, muzzlePosition: Vector3, shotDirection: Vector3)
	ensurePlayerState(player)
	local state = weaponState[player]
	if not state then
		return
	end

	local now = os.clock()
	local effective = getEffectiveStats(player)
	if not effective then
		return
	end

	if state.Reloading then
		return
	end
	if now - state.LastShotTime < effective.FireCooldown then
		return
	end
	state.LastShotTime = now

	if state.Ammo <= 0 then
		beginReload(player)
		return
	end
	state.Ammo -= 1
	if state.Ammo <= 0 then
		beginReload(player)
	end

	local normalizedDirection = shotDirection.Magnitude > 0 and shotDirection.Unit or Vector3.new(0, 0, -1)
	local hit = raycastForTarget(muzzlePosition, normalizedDirection * effective.Range, player.Character)
	if not hit then
		return
	end

	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	if not model then
		return
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local damage = effective.Damage
	local def = GunDefinitions.CookieBlaster
	if def.CanCrit and math.random() < def.CritChance then
		damage = math.floor(damage * def.CritMultiplier)
	end

	markKiller(humanoid, player)
	humanoid:TakeDamage(damage)
end)

Players.PlayerAdded:Connect(ensurePlayerState)
Players.PlayerRemoving:Connect(function(player)
	weaponState[player] = nil
end)

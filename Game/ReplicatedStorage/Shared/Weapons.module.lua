--!strict
-- ScriptType: ModuleScript

local Weapons = {}

export type WeaponStats = {
	Damage: number,
	FireCooldown: number,
	ClipSize: number,
	ReloadTime: number,
	Range: number,
}

function Weapons.applyUpgrades(base: WeaponStats, damageLevel: number, fireRateLevel: number): WeaponStats
	local damageBoost = damageLevel * 2
	local fireRateReduction = fireRateLevel * 0.05
	local minimumCooldown = 0.07

	return {
		Damage = base.Damage + damageBoost,
		FireCooldown = math.max(minimumCooldown, base.FireCooldown - fireRateReduction),
		ClipSize = base.ClipSize,
		ReloadTime = base.ReloadTime,
		Range = base.Range,
	}
end

return Weapons

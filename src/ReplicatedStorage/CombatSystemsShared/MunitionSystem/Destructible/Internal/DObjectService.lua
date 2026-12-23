--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DestructibleObjectConfig = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.DestructibleObjectConfig)
local MunitionFacade = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.MunitionFacade)

-- IMPORTS INTERNAL
local DestructibleObject = require(script.Parent.DestructibleObject)

-- PUBLIC API
function module.getDamageForPart(config: MunitionFacade.DefaultType, part: BasePart)
	local foundArmorInfo: DestructibleObject.ArmorInfo = module.findFirstArmorInfo(part)
	local totalDamage: number = (config.ObjectDamageConfig :: { [string]: number })[foundArmorInfo.ArmorType]
	assert(totalDamage, "Munition object damage config doesn't have value for armor type " .. foundArmorInfo.ArmorType)

	local resistDamage = totalDamage * (1 - foundArmorInfo.Resistance / 100)
	return resistDamage
end

function module.findFirstArmorInfo(basePart: BasePart): DestructibleObject.ArmorInfo
	local armorInfo: DestructibleObject.ArmorInfo = {
		ArmorType = DestructibleObjectConfig.ArmorTypes[1],
		Resistance = 0,
	}

	local armorAncestor: Instance? = basePart
	while armorAncestor do
		local found = false
		for _, armorType: string in ipairs(DestructibleObjectConfig.ArmorTypes) do
			if armorAncestor:GetAttribute(DestructibleObjectConfig.ArmorAttribute) == armorType then
				armorInfo.ArmorType = armorType
				armorInfo.Resistance = funcs.findFirstArmorResistance(basePart)
				found = true
				break
			end
		end

		if found then break end
		armorAncestor = armorAncestor.Parent
	end

	return armorInfo
end

-- INTERNAL FUNCTIONS
function funcs.findFirstArmorResistance(instance: Instance): number
	local armorResistance: number = 0
	local armorAncestor: Instance? = instance
	while armorAncestor do
		local resistance = armorAncestor:GetAttribute(DestructibleObjectConfig.ArmorResistanceAttribute)
		if resistance and typeof(resistance) == "number" then
			armorResistance = resistance
			break
		end
		armorAncestor = armorAncestor.Parent
	end

	return armorResistance
end

return module

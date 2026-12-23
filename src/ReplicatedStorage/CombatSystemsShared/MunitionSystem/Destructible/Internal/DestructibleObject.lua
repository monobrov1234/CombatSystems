--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DestructibleObjectConfig = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.DestructibleObjectConfig)

module.__index = module

-- TYPES
export type ArmorInfo = {
	ArmorType: string,
	Resistance: number,
}
export type SelfObject = typeof(setmetatable({}, module)) & {
	object: Instance,
	HealthChanged: RBXScriptSignal,
}

-- PUBLIC API
function module.fromInstanceChild(instance: Instance): SelfObject?
	local objectAncestor: Instance? = instance
	while objectAncestor do
		local dObject: SelfObject? = module.fromInstance(objectAncestor)
		if dObject then
			return dObject
		end

		if objectAncestor:HasTag(DestructibleObjectConfig.Tag) then break end
		objectAncestor = objectAncestor.Parent
	end

	return nil
end

function module.fromInstance(instance: Instance): SelfObject?
	if not module.validateObject(instance) then return nil end
	module.parseValidateObject(instance)
	local self = setmetatable({}, module) :: SelfObject
	self.object = instance
	self.HealthChanged = instance:GetAttributeChangedSignal(DestructibleObjectConfig.HealthAttribute)
	return self
end

function module.parseValidateObject(dObject: Instance)
	assert(module.validateObject(dObject), "Not a destructible object")
	assert(dObject:GetAttribute(DestructibleObjectConfig.MaxHealthAttribute), "Destructible object should have its max health attribute")
	assert(dObject:GetAttribute(DestructibleObjectConfig.HealthAttribute), "Destructible object should have its health attribute")
end

function module.validateObject(dObject: Instance)
	return dObject:HasTag(DestructibleObjectConfig.Tag)
end

function module.takeDamage(self: SelfObject, amount: number)
	local health = self:getHealth()
	self:setHealth(math.max(0, health - amount))
end

function module.isDestroyed(self: SelfObject)
	return self:getHealth() <= 0
end

function module.getMaxHealth(self: SelfObject): number
	return self.object:GetAttribute(DestructibleObjectConfig.MaxHealthAttribute) :: number
end

function module.getHealth(self: SelfObject): number
	return self.object:GetAttribute(DestructibleObjectConfig.HealthAttribute) :: number
end

function module.setMaxHealth(self: SelfObject, maxHealth: number)
	return self.object:SetAttribute(DestructibleObjectConfig.MaxHealthAttribute, maxHealth)
end

function module.setHealth(self: SelfObject, health: number)
	return self.object:SetAttribute(DestructibleObjectConfig.HealthAttribute, health)
end

return module

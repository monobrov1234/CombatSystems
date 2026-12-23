--!strict

local module = {}

-- IMPORTS
local PhysicsService = game:GetService("PhysicsService")

-- PUBLIC API
function module.init()
	if not PhysicsService:IsCollisionGroupRegistered("Vehicle") then
		PhysicsService:RegisterCollisionGroup("Vehicle")
	end
	if not PhysicsService:IsCollisionGroupRegistered("Wheel") then
		PhysicsService:RegisterCollisionGroup("Wheel")
	end
	PhysicsService:CollisionGroupSetCollidable("Wheel", "Wheel", false)
	PhysicsService:CollisionGroupSetCollidable("Wheel", "Vehicle", false)
end

return module

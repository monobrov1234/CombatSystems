--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local VehicleFacade = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleRigFacade = require(ServerScriptService.CombatSystemsServer.VehicleSystem.Rig.VehicleRigFacade)

-- PUBLIC API
function module.requestSpawn(vehicleModel: Model, cframe: CFrame)
	VehicleFacade.parseVehicleInfoNonRig(vehicleModel)

	local vehicleClone: Model = vehicleModel:Clone()
	vehicleClone:PivotTo(cframe)

	local vehicleCloneInfoNonRig: VehicleFacade.VehicleInfoNotRigged = VehicleFacade.parseVehicleInfoNonRig(vehicleClone)
	VehicleRigFacade.rigVehicle(vehicleCloneInfoNonRig)

	local wheels: { BasePart } = VehicleRigFacade.findWheels(vehicleClone)
	for _, wheel: BasePart in ipairs(wheels) do
		for _, descendant: Instance in ipairs(wheel:GetDescendants()) do
			if descendant:IsA("BasePart") then descendant.Anchored = false end
		end
		wheel.Anchored = false
	end

	vehicleClone.Parent = workspace

	task.wait(0.5)

	for _, descendant: Instance in ipairs(vehicleClone:GetDescendants()) do
		if descendant:IsA("BasePart") then descendant.Anchored = false end
	end
end

return module

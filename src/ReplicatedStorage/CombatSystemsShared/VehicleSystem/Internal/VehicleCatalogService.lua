--!strict

local module = {}
local funcs = {}

-- IMPORTS
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)

-- IMPORTS INTERNAL
local VehicleSystemConfig = require(script.Parent.Parent.VehicleSystemConfig)

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	funcs.refresh()

	-- SUBSCRIPTIONS
	local tag = VehicleSystemConfig.FolderTag
	scope.listen(CollectionService:GetInstanceAddedSignal(tag), funcs.refresh)
	scope.listen(CollectionService:GetInstanceRemovedSignal(tag), funcs.refresh)
end

function module.destroy()
	VehicleSystemConfig.Folder = nil
end

function module.getSpawnableFolder(): Folder
	local folder = VehicleSystemConfig.Folder
	assert(folder, "Missing folder tagged " .. VehicleSystemConfig.FolderTag)
	return folder
end

-- INTERNAL FUNCTIONS
function funcs.refresh()
	local tag = VehicleSystemConfig.FolderTag
	local folders = CollectionService:GetTagged(tag)
	assert(#folders <= 1, "Multiple folders tagged " .. tag)
	local folder = folders[1]
	assert(not folder or folder:IsA("Folder"), "Expected a Folder tagged " .. tag)
	VehicleSystemConfig.Folder = folder
end

return module

--!strict

local StarterGui = game:GetService("StarterGui")

local assets = game:GetService("ReplicatedStorage").CombatSystemsShared.VehicleSystem.Assets

local config = {
	FolderTag = "SpawnableVehicles",
	Folder = nil :: Folder?,

	Tag = "VehicleControl",
	DismountPartName = "DismountPart",
	PassengerSeatTag = "PassengerSeat",
	TeamAttribute = "VehicleTeam",

	VehicleAccessToolTag = "VehicleAccessTool",
	VehicleDeleterToolTag = "VehicleDeleterTool",
	VehicleSpawnerToolTag = "VehicleSpawnerTool",

	HideToolsCallback = function(character: Model, humanoid: Humanoid)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		humanoid:UnequipTools()
	end,

	ShowToolsCallback = function(character: Model, humanoid: Humanoid)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
	end,

	BasePrompt = assets.VehicleBasePrompt,
}

return config

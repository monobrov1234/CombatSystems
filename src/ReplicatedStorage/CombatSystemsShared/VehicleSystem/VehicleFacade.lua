--!strict

local module = {}

-- IMPORTS INTERNAL
local VehicleCatalogService = require(script.Parent.Internal.VehicleCatalogService)
local VehicleConfigService = require(script.Parent.Internal.VehicleConfigService)
local VehicleSpawnerConfigService = require(script.Parent.Internal.VehicleSpawnerConfigService)
local VehicleUtil = require(script.Parent.Internal.VehicleUtil)

-- TYPES
export type NormalConfig = VehicleConfigService.NormalConfig
export type TrackedConfig = VehicleConfigService.TrackedConfig
export type DefaultType = VehicleConfigService.DefaultType
export type SpawnerConfig = VehicleSpawnerConfigService.DefaultType
export type VehicleInfoNotRigged = VehicleUtil.VehicleInfoNotRigged
export type VehicleInfo = VehicleUtil.VehicleInfo

-- PUBLIC API
module.getSpawnableFolder = VehicleCatalogService.getSpawnableFolder
module.getConfig = VehicleConfigService.getConfig
module.parseSpawnerConfig = VehicleSpawnerConfigService.parseSpawnerConfig
module.validateVehicle = VehicleUtil.validateVehicle
module.validatePassengerSeat = VehicleUtil.validatePassengerSeat
module.parseVehicleInfo = VehicleUtil.parseVehicleInfo
module.parseVehicleInfoNonRig = VehicleUtil.parseVehicleInfoNonRig
module.isVehicleFriendly = VehicleUtil.isVehicleFriendly
module.findPlayerCurrentVehicle = VehicleUtil.findPlayerCurrentVehicle
module.findDescendantVehicles = VehicleUtil.findDescendantVehicles
module.findVehiclePassengerSeats = VehicleUtil.findVehiclePassengerSeats

return module

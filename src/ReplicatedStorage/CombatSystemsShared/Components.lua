--!strict

-- IMPORTS INTERNAL
local components: { ModuleScript } = {
	script.Parent.GunSystem.Internal.GunConfigService,
	script.Parent.MunitionSystem.Internal.MunitionConfigService,
	script.Parent.VehicleSystem.Internal.VehicleCatalogService,
	script.Parent.VehicleSystem.Internal.VehicleConfigService,
	script.Parent.VehicleSystem.Internal.VehicleSpawnerConfigService,
	script.Parent.MunitionSystem.Damage.Internal.SharedDamageService,
	script.Parent.MunitionSystem.Damage.Internal.DamageHandler.DObjectDamageHandler,
	script.Parent.MunitionSystem.Damage.Internal.DamageHandler.HumanoidDamageHandler,
	script.Parent.TurretSystem.Internal.TurretConfigService,
}

return components

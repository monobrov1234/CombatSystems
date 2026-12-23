--[[
	Default configuration for every vehicle type
]]

local assets = game:GetService("ReplicatedStorage").CombatSystemsShared.VehicleSystem.Assets.Configs._Default

return {
	-- Vehicle overrides select "Normal" or "Tracked" to inherit the corresponding type defaults.
	-- MovementConfigNormal.WheelTurnAngle is the maximum steering angle in degrees.
	-- MovementConfigTracked.TurnRate divides the maximum wheel speed when steering. Use a positive number.
	ConfigType = "" :: string,

	-- Maximum health of the vehicle
	MaxHealth = 20,
	-- Short description shown in the vehicle HUD
	Description = "Generic vehicle",
	-- Makes the driver invulnerable while seated in the vehicle
	ProtectedDriver = false,
	-- Makes passengers invulnerable while seated in the vehicle
	ProtectedPassenger = false,

	-- Set to true if the vehicle has a turret without any seats, and you want the driver to control it
	-- Will error if the turret cannot be found
	HasDriverTurret = false,

	SeatConfig = {
		-- Hold time (seconds) required to enter the driver seat via ProximityPrompt
		DriverPromptHoldDuration = 0.5,
		-- Maximum distance (studs) at which the driver prompt appears
		DriverPromptDistance = 20,

		-- Hold time (seconds) required to enter as passenger
		PassengerPromptHoldDuration = 0.5,
		-- Maximum distance (studs) at which the passenger prompt appears
		PassengerPromptDistance = 15,

		-- Player must be in at least one of these groups to drive (nil = no restriction)
		DriverGroupWhitelist = nil :: { number }?,
		-- Player must be in one of these teams to drive (nil = no restriction)
		DriverTeamWhitelist = nil :: { string }?,

		-- Player must be in at least one of these groups to ride as passenger
		PassengerGroupWhitelist = nil :: { number }?,
		-- Player must be in one of these teams to ride as passenger
		PassengerTeamWhitelist = nil :: { string }?,
	},

	DecorConfig = {
		SoundsConfig = {
			-- Sound played when entering the driver seat
			Enter = assets.Start :: Sound?,
			-- Sound played when dismounting from the vehicle
			Dismount = assets.Stop :: Sound?,
			-- Looping idle engine sound
			EngineIdle = assets.Active :: Sound?,
			-- Looping sound played while the vehicle is moving
			EngineMove = assets.Move :: Sound?,
		},
	},

	PhysicalConfig = {
		-- Mass multiplier. Final vehicle mass = Mass × 1000
		Mass = 1,
		-- Physical properties applied to all parts, do not increase density much here
		DefaultPhysicalProperties = PhysicalProperties.new(0.0001, 1, 0, 1, 0),
		-- Automatically weld and rig the main vehicle model on spawn
		AutoRig = true,
		-- Automatically rig all turrets mounted on the vehicle on spawn
		AutoRigTurrets = true,
	},

	MovementConfig = {
		-- Maximum vehicle speed in studs per second
		MaxSpeed = 40,
		-- Acceleration strength (higher = faster)
		Acceleration = 0.5,
		-- Braking strength (higher = faster)
		Braking = 1,
		-- Torque multiplier (Torque formula = Mass * TorqueMultiplier) TODO: rework
		TorqueMultiplier = 130,
	},

	WheelConfig = {
		-- Physical properties for all wheels
		PhysicalProperties = PhysicalProperties.new(
			2,   -- Density (0 to 100)
			1,   -- Friction
			0,   -- Elasticity
			50,  -- FrictionWeight
			0    -- ElasticityWeight
		),
	},

	SuspensionConfig = {
		-- Distance between the chassis mount and wheel center at rest, in studs.
		RideHeight = 1,
		-- Static compression under the chassis weight. Larger values give softer springs.
		StaticSag = 0.5,
		-- Upward travel from rest, in studs. Must be less than RideHeight.
		CompressionTravel = 0.8,
		-- Downward travel from rest, in studs.
		ExtensionTravel = 0.5,
		-- Fraction of critical damping for the supported mass.
		DampingRatio = 0.8,
		-- Maximum force per spring. Must cover the static load on that wheel.
		MaxForce = math.huge,
		-- Center moves the ballast above the wheel centroid. Preload keeps it at the chassis
		-- origin and adjusts each spring. Off keeps the original center and equal springs.
		BalanceMode = "Center" :: "Center" | "Preload" | "Off",
		-- Align the bottoms of the wheels at rest, accounting for different radii.
		NormalizeMounts = true,
	},
}

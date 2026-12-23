return {
	ConfigType = "Tracked",

	PhysicalConfig = {
		Mass = 40,
	},

	MovementConfig = {
		MaxSpeed = 20,
		Acceleration = 0.45,
		Braking = 1,
		TorqueMultiplier = 250,
	},

	MovementConfigTracked = {
		TurnRate = 4,
	},

	WheelConfig = {
		PhysicalProperties = PhysicalProperties.new(
			20,
			1,
			1,
			50,
			50
		),
	},

	SuspensionConfig = {
		RideHeight = 0.87,
		StaticSag = 2.18,
		CompressionTravel = 0.67,
		ExtensionTravel = 2.68,
		DampingRatio = 0.474,
	},
}

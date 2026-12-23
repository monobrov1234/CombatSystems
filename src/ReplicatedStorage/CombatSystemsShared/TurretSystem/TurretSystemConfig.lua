return {
	Tag = "TurretControl",
	NameAttribute = "TurretName",
	StationaryFolderTag = "StationaryTurrets",

	Debug = false,
	ReplicationResolution = 1 / 20,

	DropIndicatorConfig = {
		Resolution = 30,

		Steps = 30,

	},

	KeyBindings = {
		FirstPersonMode = {
			ToggleKey = Enum.KeyCode.Q,
			ZoomInKey = Enum.KeyCode.LeftShift,
			ZoomOutKey = Enum.KeyCode.LeftControl,
		},

		MainGunKey = Enum.KeyCode.One,
		CoaxGunKey = Enum.KeyCode.Two,
		ReloadKey = Enum.KeyCode.R,
		SwitchShellsKey = Enum.KeyCode.V,
		LockTurretKey = Enum.KeyCode.L,
		CalculateDropKey = Enum.KeyCode.P,
	},
}

return {
	Spawnables = {} :: { string },
	Delay = 2,
	MaxUseDistance = 20,
	DisabledColor = Color3.new(1, 0.235294, 0),
	EnabledColor = nil :: Color3?,

	PositionOffset = Vector3.new(5, 0, 0),
	RotationOffset = Vector3.new(0, -90, 0),

	ForceDestroyObstruction = false,

	GroupWhitelist = nil :: { number }?,
	TeamWhitelist = nil :: { string }?
}

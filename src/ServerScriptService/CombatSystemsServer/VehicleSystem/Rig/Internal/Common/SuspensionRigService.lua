--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- TYPES
type SuspensionConfig = typeof(require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.Configs.Default.DefaultConfig).SuspensionConfig)
export type WheelMount = {
	Position: Vector3,
	Radius: number,
}
export type SpringSettings = {
	Position: Vector3,
	FreeLength: number,
	Stiffness: number,
	Damping: number,
	MaxForce: number,
	LowerLimit: number,
	UpperLimit: number,
}

-- PUBLIC API
function module.calculateSuspension(
	config: SuspensionConfig,
	mounts: { WheelMount },
	chassisMass: number,
	gravity: number
): (Vector3, { SpringSettings })
	local count = #mounts
	assert(count > 0 and chassisMass > 0 and gravity > 0, "Suspension requires wheels, positive mass and gravity")
	assert(config.StaticSag > 0 and config.DampingRatio >= 0, "Invalid suspension sag or damping")
	assert(config.CompressionTravel >= 0 and config.CompressionTravel < config.RideHeight, "Invalid compression travel")
	assert(config.ExtensionTravel >= 0, "Invalid extension travel")

	local center = Vector3.zero
	local ground = 0
	for _, mount in mounts do
		center += mount.Position
		ground += mount.Position.Y - mount.Radius
	end
	center /= count
	ground /= count

	local centerOfMassOffset = Vector3.zero
	local slopeX, slopeZ = 0, 0
	if config.BalanceMode == "Center" then
		centerOfMassOffset = Vector3.new(center.X, 0, center.Z)
	elseif config.BalanceMode == "Preload" then
		slopeX, slopeZ = funcs.calculatePreloadGradient(mounts, center)
	else
		assert(config.BalanceMode == "Off", "Unknown suspension balance mode: " .. config.BalanceMode)
	end

	local massPerWheel = chassisMass / count
	local stiffness = massPerWheel * gravity / config.StaticSag
	local springs: { SpringSettings } = {}
	for i, mount in mounts do
		local position = mount.Position
		local delta = position - center
		local loadFactor = 1 + slopeX * delta.X + slopeZ * delta.Z
		assert(loadFactor > 0, "Preload would unload a wheel. Use Center or adjust wheel placement")
		assert(massPerWheel * gravity * loadFactor <= config.MaxForce, "Spring MaxForce is below static load")
		if config.NormalizeMounts then
			position = Vector3.new(position.X, ground + mount.Radius, position.Z)
		end
		springs[i] = {
			Position = position,
			FreeLength = config.RideHeight + config.StaticSag * loadFactor,
			Stiffness = stiffness,
			Damping = 2 * config.DampingRatio * math.sqrt(stiffness * massPerWheel * loadFactor),
			MaxForce = config.MaxForce,
			LowerLimit = config.RideHeight - config.CompressionTravel,
			UpperLimit = config.RideHeight + config.ExtensionTravel,
		}
	end
	return centerOfMassOffset, springs
end

-- INTERNAL FUNCTIONS
function funcs.calculatePreloadGradient(mounts: { WheelMount }, center: Vector3): (number, number)
	local xx, xz, zz = 0, 0, 0
	for _, mount in mounts do
		local delta = mount.Position - center
		xx += delta.X * delta.X
		xz += delta.X * delta.Z
		zz += delta.Z * delta.Z
	end

	local determinant = xx * zz - xz * xz
	assert(determinant > 1e-6 * xx * zz, "Preload requires non-collinear wheel mounts")
	local scale = #mounts / determinant
	return (xz * center.Z - zz * center.X) * scale, (xz * center.X - xx * center.Z) * scale
end

return module

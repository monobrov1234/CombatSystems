--!strict

local module = {}

-- IMPORTS INTERNAL
local GunConfigService = require(script.Parent.GunConfigService)
local GunSystemConfig = require(script.Parent.Parent.GunSystemConfig)

-- TYPES
export type GunInfo = {
	Tool: Tool,
	Config: GunConfigService.DefaultType,
	AnimPart: BasePart,
	FiringPoint: BasePart,
}

-- PUBLIC API
function module.validateGun(gunTool: Tool): boolean
	return gunTool:HasTag(GunSystemConfig.Tag)
end

function module.attachToolMotor(humanoid: Humanoid, animPart: BasePart): Motor6D?
	local character = humanoid.Parent
	if not character then return nil end
	local torso = humanoid.RigType == Enum.HumanoidRigType.R6 and character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")
	if not torso or not torso:IsA("BasePart") then return nil end

	local motor = Instance.new("Motor6D")
	motor.Name = "toolAnim"
	motor.Part0 = torso
	motor.Part1 = animPart
	motor.Parent = torso
	return motor
end

function module.parseGunInfo(gunTool: Tool): GunInfo
	assert(module.validateGun(gunTool), "Gun " .. gunTool.Name .. " doesn't have gun tag")

	local config = GunConfigService.getConfig(gunTool.Name)
	assert(config, "Gun " .. gunTool.Name .. " doesn't have config")

	local animPart = gunTool:FindFirstChild("AnimPart")
	assert(animPart and animPart:IsA("BasePart"), "Gun " .. gunTool.Name .. " doesn't have anim part")

	local firingPoint = gunTool:FindFirstChild("Barrel")
	assert(firingPoint and firingPoint:IsA("BasePart"), "Gun " .. gunTool.Name .. " doesn't have Barrel part (firing point)")

	return {
		Tool = gunTool,
		Config = config,
		AnimPart = animPart,
		FiringPoint = firingPoint,
	}
end

return module

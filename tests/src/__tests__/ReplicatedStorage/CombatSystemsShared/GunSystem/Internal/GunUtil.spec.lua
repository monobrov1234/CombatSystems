-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ComponentScope = require(ReplicatedStorage.CombatSystemsShared.Internal.ComponentScope)
local GunUtil = require(ReplicatedStorage.CombatSystemsShared.GunSystem.Internal.GunUtil)
local GunSystemConfig = require(ReplicatedStorage.CombatSystemsShared.GunSystem.GunSystemConfig)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local it = JestGlobals.it
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local beforeEach = JestGlobals.beforeEach
local afterEach = JestGlobals.afterEach

-- TESTS
describe("GunUtil", function()
	local gunTool

	beforeEach(function()
		gunTool = Instance.new("Tool")
	end)

	afterEach(function()
		gunTool:Destroy()
	end)

	it("recognizes a tool with the gun tag", function()
		gunTool:AddTag(GunSystemConfig.Tag)

		expect(GunUtil.validateGun(gunTool)).toBe(true)
	end)

	it("releases the equipped motor without destroying a replicated motor of the same name", function()
		local character = Instance.new("Model")
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = character
		local torso = Instance.new("Part")
		torso.Name = humanoid.RigType == Enum.HumanoidRigType.R6 and "Torso" or "UpperTorso"
		torso.Parent = character
		local other = Instance.new("Motor6D")
		other.Name = "toolAnim"
		other.Parent = torso
		local part = Instance.new("Part")
		part.Parent = gunTool
		local scope = ComponentScope.new()

		local motor = GunUtil.attachToolMotor(humanoid, part)
		assert(motor)
		scope.own(motor)
		expect(motor.Part0).toBe(torso)
		expect(motor.Part1).toBe(part)
		expect(motor.Parent).toBe(torso)
		scope.destroy()
		expect(motor.Parent).toBeNil()
		expect(other.Parent).toBe(torso)
		character:Destroy()
	end)

	it("skips an incomplete character", function()
		local character = Instance.new("Model")
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = character
		local part = Instance.new("Part")
		part.Parent = gunTool

		expect(GunUtil.attachToolMotor(humanoid, part)).toBeNil()
		character:Destroy()
	end)

	it("rejects a tool without the gun tag", function()
		expect(GunUtil.validateGun(gunTool)).toBe(false)
	end)
end)

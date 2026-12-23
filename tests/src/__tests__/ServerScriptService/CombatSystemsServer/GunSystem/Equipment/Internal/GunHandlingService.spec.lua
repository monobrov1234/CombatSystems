-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local GunSystem = ServerScriptService.CombatSystemsServer.GunSystem
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- TESTS
describe("GunHandlingService", function()
	local GunStateEvents
	local player
	local torso
	local gunInfo

	beforeEach(function()
		jest.resetModules()
		GunStateEvents = require(GunSystem.Platform.Events.GunStateEvents)
		local GunHandlingService = require(GunSystem.Equipment.Internal.GunHandlingService)
		GunHandlingService.init()

		local character = Instance.new("Model")
		player = { Character = character }
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = character
		local animator = Instance.new("Animator")
		animator.Parent = humanoid
		torso = Instance.new("Part")
		torso.Name = humanoid.RigType == Enum.HumanoidRigType.R6 and "Torso" or "UpperTorso"
		torso.Parent = character

		local tool = Instance.new("Tool")
		tool.Parent = character
		local animPart = Instance.new("Part")
		animPart.Name = "AnimPart"
		animPart.Parent = tool
		gunInfo = { Tool = tool, AnimPart = animPart }
	end)

	afterEach(function()
		GunStateEvents.GunEquipped:destroy()
		GunStateEvents.GunUnequipped:destroy()
		player.Character:Destroy()
	end)

	it("attaches the animation part to the torso while equipped", function()
		GunStateEvents.GunEquipped:fire(player, gunInfo)
		local motor = torso:FindFirstChild("toolAnim")
		expect(motor.Part0).toBe(torso)
		expect(motor.Part1).toBe(gunInfo.AnimPart)

		GunStateEvents.GunUnequipped:fire(player, gunInfo)
		expect(torso:FindFirstChild("toolAnim")).toBeNil()
	end)

	it("removes the first child named toolAnim on unequip", function()
		local existing = Instance.new("Motor6D")
		existing.Name = "toolAnim"
		existing.Parent = torso
		GunStateEvents.GunEquipped:fire(player, gunInfo)
		local first = torso:FindFirstChild("toolAnim")
		expect(#torso:GetChildren()).toBe(2)

		GunStateEvents.GunUnequipped:fire(player, gunInfo)
		expect(first.Parent).toBeNil()
		expect(#torso:GetChildren()).toBe(1)
	end)

	it("skips a character without an animator", function()
		player.Character.Humanoid.Animator:Destroy()
		GunStateEvents.GunEquipped:fire(player, gunInfo)
		expect(torso:FindFirstChild("toolAnim")).toBeNil()
	end)
end)

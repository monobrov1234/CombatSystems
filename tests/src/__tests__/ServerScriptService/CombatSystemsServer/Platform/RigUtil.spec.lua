-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local it = JestGlobals.it
local describe = JestGlobals.describe
local expect = JestGlobals.expect

-- TESTS
describe("RigUtil", function()
	it("attaches sounds to their parent without replacing or duplicating them", function()
		local part = Instance.new("Part")
		local template = Instance.new("Sound")
		local original = Instance.new("Sound")
		original.Name = "Original"
		original.Parent = part

		RigUtil.attachSound("Original", template, part)
		RigUtil.attachSound("Fire", template, part)
		RigUtil.attachSound("Fire", template, part)
		expect(#part:GetChildren()).toBe(2)
		local attached = part:FindFirstChild("Fire")
		expect(attached.Parent).toBe(part)
		expect(original.Parent).toBe(part)
		part:Destroy()
		expect(attached.Parent).toBeNil()
		template:Destroy()
	end)

	it("replaces only the matching rig prompt on repeated setup", function()
		local seat = Instance.new("Seat")
		local template = Instance.new("ProximityPrompt")
		local other = template:Clone()
		other.Parent = seat
		local original = RigUtil.createPrompt(seat, template, "Sit")
		original.Parent = seat
		local replacement = RigUtil.createPrompt(seat, template, "Sit")
		replacement.Parent = seat
		expect(original.Parent).toBeNil()
		expect(other.Parent).toBe(seat)
		expect(#seat:GetChildren()).toBe(2)
		seat:Destroy()
		template:Destroy()
	end)

	it("welds two parts together", function()
		local part0 = Instance.new("Part")
		local part1 = Instance.new("Part")
		part0.CFrame = CFrame.new(1, 2, 3)
		part1.CFrame = CFrame.new(4, 5, 6)

		RigUtil.weld(part0, part1)

		local weld = part0:FindFirstChildOfClass("Weld")
		assert(weld)
		expect(weld.Part0).toBe(part0)
		expect(weld.Part1).toBe(part1)
		expect(weld.C0).toEqual(part0.CFrame:ToObjectSpace(part1.CFrame))

		part0:Destroy()
		part1:Destroy()
	end)

	it("removes descendant Welds without removing other joints", function()
		local model = Instance.new("Model")
		local part = Instance.new("Part")
		part.Parent = model
		local weld = Instance.new("Weld")
		weld.Parent = part
		local motor = Instance.new("Motor6D")
		motor.Parent = part

		RigUtil.clearWelds(model)

		expect(weld.Parent).toBe(nil)
		expect(motor.Parent).toBe(part)

		model:Destroy()
	end)
end)

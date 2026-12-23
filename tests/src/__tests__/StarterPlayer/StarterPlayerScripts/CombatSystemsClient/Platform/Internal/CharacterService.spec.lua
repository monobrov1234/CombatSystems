-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Platform = StarterPlayer.StarterPlayerScripts.CombatSystemsClient.Platform
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- INTERNAL FUNCTIONS
local function event()
	local signal = Signal.new()
	signal.Connect = signal.connect
	return signal
end

-- TESTS
describe("CharacterFacade.observe", function()
	local CharacterFacade
	local CharacterService
	local player
	local a
	local b

	beforeEach(function()
		jest.resetModules()
		CharacterFacade = require(Platform.CharacterFacade)
		CharacterService = require(Platform.Internal.CharacterService)
		player = {
			CharacterAdded = event(),
			CharacterRemoving = event(),
		}
		a = Instance.new("Model")
		b = Instance.new("Model")
		a.Name = "a"
		b.Name = "b"
	end)

	afterEach(function()
		player.CharacterAdded:destroy()
		player.CharacterRemoving:destroy()
		a:Destroy()
		b:Destroy()
	end)

	it("ignores duplicate spawns and removals for a previous character", function()
		local calls = {}
		local spawned
		CharacterFacade.observe(function(character)
			spawned = character.Name
			table.insert(calls, character.Name .. ".spawn")
		end, function()
			table.insert(calls, spawned .. ".despawn")
		end)
		CharacterService.bind(player)
		player.CharacterAdded:fire(a)
		player.CharacterAdded:fire(a)
		player.CharacterAdded:fire(b)
		player.CharacterRemoving:fire(a)
		expect(calls).toEqual({ "a.spawn", "a.despawn", "b.spawn" })
		player.CharacterRemoving:fire(b)
		player.CharacterRemoving:fire(b)
		expect(calls).toEqual({ "a.spawn", "a.despawn", "b.spawn", "b.despawn" })
	end)

	it("disconnects character subscriptions on replacement and removal", function()
		local signal = Signal.new()
		local calls = {}
		CharacterFacade.observe(function(character, cleaner)
			cleaner:add(signal:connect(function() table.insert(calls, character.Name) end))
		end)
		CharacterService.bind(player)
		player.CharacterAdded:fire(a)
		signal:fire()
		player.CharacterAdded:fire(b)
		signal:fire()
		player.CharacterRemoving:fire(b)
		signal:fire()
		expect(calls).toEqual({ "a", "b" })
	end)

	it("cancels a waiting observer when the existing character leaves", function()
		local pending
		local fired = false
		player.Character = a
		CharacterFacade.observe(function()
			pending = coroutine.running()
			task.wait(1)
			fired = true
		end)
		CharacterService.bind(player)
		assert(pending)
		expect(coroutine.status(pending)).toBe("suspended")
		player.CharacterRemoving:fire(a)
		task.wait()
		expect(coroutine.status(pending)).toBe("dead")
		expect(fired).toBe(false)
	end)

	it("supports late observers and releases each observer independently", function()
		player.Character = a
		CharacterService.bind(player)
		local calls = {}
		local function added(character)
			table.insert(calls, character.Name)
		end
		CharacterFacade.observe(added, function() table.insert(calls, "released") end)
		CharacterFacade.observe(function(character)
			table.insert(calls, "other." .. character.Name)
		end)
		CharacterFacade.unobserve(added)
		player.CharacterAdded:fire(b)
		expect(calls).toEqual({ "a", "other.a", "released", "other.b" })
	end)
end)

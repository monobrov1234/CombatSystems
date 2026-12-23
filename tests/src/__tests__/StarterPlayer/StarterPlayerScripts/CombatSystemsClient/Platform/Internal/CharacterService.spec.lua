-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Platform = StarterPlayer.StarterPlayerScripts.CombatSystemsClient.Platform
local CharacterFacade = require(Platform.CharacterFacade)
local CharacterService = require(Platform.Internal.CharacterService)
local ComponentScope = require(ReplicatedStorage.CombatSystemsShared.Internal.ComponentScope)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- TESTS
describe("CharacterFacade.observe", function()
	local scope
	local player
	local a
	local b

	beforeEach(function()
		scope = ComponentScope.new()
		player = {
			CharacterAdded = Signal.new(),
			CharacterRemoving = Signal.new(),
		}
		a = Instance.new("Model")
		b = Instance.new("Model")
		a.Name = "a"
		b.Name = "b"
	end)

	afterEach(function()
		scope.destroy()
		a:Destroy()
		b:Destroy()
	end)

	it("ignores duplicate spawns and removals for a previous character", function()
		local calls = {}
		CharacterFacade.observe(scope, function(character, child)
			table.insert(calls, character.Name .. ".spawn")
			child.add(function() table.insert(calls, character.Name .. ".despawn") end)
		end)
		CharacterService.bind(player, scope)
		player.CharacterAdded:fire(a)
		player.CharacterAdded:fire(a)
		player.CharacterAdded:fire(b)
		player.CharacterRemoving:fire(a)
		expect(calls).toEqual({ "a.spawn", "a.despawn", "b.spawn" })
		scope.destroy()
		player.CharacterAdded:fire(a)
		expect(calls).toEqual({ "a.spawn", "a.despawn", "b.spawn", "b.despawn" })
	end)

	it("cancels a waiting observer and its timer when the existing character leaves", function()
		local pending
		local fired = false
		player.Character = a
		CharacterFacade.observe(scope, function(_, child)
			child.delay(0, function() fired = true end)
			pending = coroutine.running()
			task.wait(1)
			fired = true
		end)
		CharacterService.bind(player, scope)
		assert(pending)
		expect(coroutine.status(pending)).toBe("suspended")
		player.CharacterRemoving:fire(a)
		task.wait()
		expect(coroutine.status(pending)).toBe("dead")
		expect(fired).toBe(false)
	end)

	it("supports late observers and releases each observer independently", function()
		player.Character = a
		CharacterService.bind(player, scope)
		local owner = scope.child()
		local calls = {}
		CharacterFacade.observe(owner, function(character, child)
			table.insert(calls, character.Name)
			child.add(function() table.insert(calls, "released") end)
		end)
		CharacterFacade.observe(scope, function(character)
			table.insert(calls, "other." .. character.Name)
		end)
		owner.destroy()
		CharacterFacade.observe(owner, function() table.insert(calls, "closed") end)
		player.CharacterAdded:fire(b)
		expect(calls).toEqual({ "a", "other.a", "released", "other.b" })
	end)
end)

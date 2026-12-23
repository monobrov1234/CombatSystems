--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)

-- TYPES
type Scope = ApplicationService.Scope
type Observer = {
	active: boolean,
	callback: (Model, Scope) -> (),
	scope: Scope?,
}

-- STATE
local observers: { Observer } = {}
local current: Model?
local lifetime: Scope?

-- PUBLIC API
function module.observe(scope: Scope, callback: (Model, Scope) -> ())
	local observer: Observer = { active = true, callback = callback }
	table.insert(observers, observer)
	scope.add(function()
		observer.active = false
		local index = table.find(observers, observer)
		if index then table.remove(observers, index) end
		if observer.scope then observer.scope.destroy() end
	end)

	if current and lifetime and observer.active then
		funcs.notify(observer, current, lifetime)
	end
end

function module.start(scope: Scope)
	module.bind(Players.LocalPlayer, scope)
end

function module.bind(player: Player, scope: Scope)
	local function attach(character: Model)
		if current == character then return end
		if lifetime then lifetime.destroy() end
		local session = scope.child(character)
		current = character
		lifetime = session
		session.add(function()
			current = nil
			lifetime = nil
		end)

		for _, observer in ipairs(table.clone(observers)) do
			if lifetime ~= session then break end
			if observer.active then funcs.notify(observer, character, session) end
		end
	end

	-- SUBSCRIPTIONS
	scope.listen(player.CharacterAdded, attach)
	scope.listen(player.CharacterRemoving, function(character: Model)
		if current == character and lifetime then lifetime.destroy() end
	end)
	if player.Character then attach(player.Character) end
end

-- INTERNAL FUNCTIONS
function funcs.notify(observer: Observer, character: Model, session: Scope)
	local child = session.child()
	observer.scope = child
	child.add(function()
		observer.scope = nil
	end)
	child.spawn(function()
		local ok, message = xpcall(function(): string?
			observer.callback(character, child)
			return nil
		end, debug.traceback)
		if not ok then
			child.destroy()
			error(message, 0)
		end
	end)
end

return module

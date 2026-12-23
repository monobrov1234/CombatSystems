--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ConnectionCleaner = require(ReplicatedStorage.CombatSystemsShared.Utils.ConnectionCleaner)

-- TYPES
type Cleaner = ConnectionCleaner.SelfObject
type Handler = (Model, Cleaner) -> ()
type Observer = {
	added: Handler,
	removed: (() -> ())?,
	cleaner: Cleaner?,
	worker: thread?,
}

-- STATE
local observers: { Observer } = {}
local current: Model?
local destroying: RBXScriptConnection?

-- PUBLIC API
function module.onSpawn(added: (Model) -> (), ready: (() -> ())?)
	local player = Players.LocalPlayer :: Player
	task.spawn(function()
		added(player.Character or player.CharacterAdded:Wait())

		-- SUBSCRIPTIONS
		player.CharacterAdded:Connect(added)
		if ready then ready() end
	end)
end

function module.observe(added: Handler, removed: (() -> ())?)
	local observer: Observer = { added = added, removed = removed }
	table.insert(observers, observer)
	if current then funcs.notify(observer, current) end
end

function module.unobserve(added: Handler)
	for index, observer in observers do
		if observer.added == added then
			table.remove(observers, index)
			funcs.clearObserver(observer)
			return
		end
	end
end

function module.start()
	module.bind(Players.LocalPlayer)
end

function module.bind(player: Player)
	local function attach(character: Model)
		if current == character then return end
		funcs.clearCharacter()
		current = character
		destroying = character.Destroying:Connect(funcs.clearCharacter)

		for _, observer in table.clone(observers) do
			if current ~= character then break end
			if table.find(observers, observer) then funcs.notify(observer, character) end
		end
	end

	-- SUBSCRIPTIONS
	player.CharacterAdded:Connect(attach)
	player.CharacterRemoving:Connect(function(character: Model)
		if current == character then funcs.clearCharacter() end
	end)
	if player.Character then attach(player.Character) end
end

-- INTERNAL FUNCTIONS
function funcs.clearCharacter()
	if destroying then destroying:Disconnect() end
	destroying = nil
	current = nil
	for _, observer in table.clone(observers) do
		funcs.clearObserver(observer)
	end
end

function funcs.clearObserver(observer: Observer)
	local cleaner = observer.cleaner
	if not cleaner then return end
	observer.cleaner = nil
	local worker = observer.worker
	observer.worker = nil
	if worker and worker ~= coroutine.running() then task.cancel(worker) end
	cleaner:destroy()
	if observer.removed then
		local ok, message = pcall(observer.removed)
		if not ok then warn("Character cleanup failed", message) end
	end
end

function funcs.notify(observer: Observer, character: Model)
	local cleaner = ConnectionCleaner.new()
	observer.cleaner = cleaner
	local worker = coroutine.create(function()
		local ok, message = xpcall(function(): string?
			observer.added(character, cleaner)
			return nil
		end, debug.traceback)
		if observer.cleaner == cleaner then
			observer.worker = nil
			if not ok then funcs.clearObserver(observer) end
		end
		if not ok then error(message, 0) end
	end)
	observer.worker = worker
	task.spawn(worker)
end

return module

--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)

-- PUBLIC API
function module.attachSound(scope: ApplicationService.Scope, name: string, sound: Sound?, parent: Instance)
	if not sound then return end
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Sound") then return end

	local clone = sound:Clone()
	clone.Name = name
	scope.own(clone)
	clone.Parent = parent
end

function module.weld(part0: BasePart, part1: BasePart)
	local weld = Instance.new("Weld")
	weld.Part0 = part0
	weld.Part1 = part1
	weld.C0 = part0.CFrame:ToObjectSpace(part1.CFrame)
	weld.Parent = part0
end

function module.clearWelds(instance: Instance)
	for _, descendant: Instance in ipairs(instance:GetDescendants()) do
		if descendant:IsA("Weld") then descendant:Destroy() end
	end
end

return module

--!strict

local module = {}

-- PUBLIC API
function module.attachSound(name: string, sound: Sound?, parent: Instance)
	if not sound then return end
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Sound") then return end

	local clone = sound:Clone()
	clone.Name = name
	clone.Parent = parent
end

function module.createPrompt(parent: Instance, template: ProximityPrompt, action: string): ProximityPrompt
	for _, child in parent:GetChildren() do
		if child:IsA("ProximityPrompt") and child:GetAttribute("CombatSystemsAction") == action then
			child:Destroy()
		end
	end

	local prompt = template:Clone()
	prompt:SetAttribute("CombatSystemsAction", action)
	prompt.ActionText = action
	return prompt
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

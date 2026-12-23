--!strict

local module = {}

-- PUBLIC API
function module.collectSteering(wheels: { BasePart }, container: Instance): { [number]: string }
	local steering: { [number]: string } = {}
	for i, wheel in wheels do
		assert(wheel:IsDescendantOf(container), wheel:GetFullName() .. " is outside Wheels")
		local direction = wheel:GetAttribute("SteeringDirection")
		if direction == nil then continue end
		assert(direction == "L" or direction == "R", "Invalid SteeringDirection on " .. wheel:GetFullName())
		steering[i] = "AttachmentS" .. direction
	end
	return steering
end

function module.setupSteering(attachments: { Attachment }, steering: { [number]: string })
	for index, name in steering do
		attachments[index].Name = name
	end
end

return module

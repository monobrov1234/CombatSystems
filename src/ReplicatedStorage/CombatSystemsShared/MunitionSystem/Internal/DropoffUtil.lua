--!strict

local module = {}

-- PUBLIC API
function module.calculateExplosionDropoff(damage: number, distance: number, dropoffStartRadius: number, radius: number): number
	if distance > radius then return 0 end
	if distance <= dropoffStartRadius then return damage end
	local realDistance = distance - dropoffStartRadius
	local maxDistance = radius - dropoffStartRadius
	return module.calculateDropoff(damage, realDistance, 0, maxDistance)
end

function module.calculateDropoff(damage: number, distance: number, dropoffDistance: number, maxDistance: number): number
	if distance >= maxDistance then return 0 end
	if distance <= dropoffDistance then return damage end
	local falloff = 1 - ((distance - dropoffDistance) / (maxDistance - dropoffDistance))
	return damage * math.clamp(falloff, 0, 1)
end

return module

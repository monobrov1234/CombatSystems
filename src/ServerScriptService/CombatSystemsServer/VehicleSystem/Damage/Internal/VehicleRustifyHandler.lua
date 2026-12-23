--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DObjectHitEvents = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Destructible.Events.DObjectHitEvents)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- TYPES
type CacheData = {
	Parts: { BasePart },
	PrevHealth: number,
}

-- FINALS
local log: Logger.SelfObject = Logger.new("VehicleRustifyHandler")
local STEP_PERCENT = 20
local RUST_ATTRIBUTE = "Rusty"
local RUST_COLOR = Color3.fromRGB(0, 0, 0)
local RUST_MATERIAL = Enum.Material.CorrodedMetal

-- STATE
local lifetime: ApplicationService.Scope
local cacheMap = {} :: { [Model]: CacheData }

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(DObjectHitEvents.ObjectHit, funcs.handleHit)
end

function module.destroy()
	table.clear(cacheMap)
end

-- INTERNAL FUNCTIONS
function funcs.handleHit(ray: MunitionServerFacade.RayInfo, rayHit: MunitionRayHitInfo.CommonFull, objectHit: DObjectHitEvents.ObjectHitInfo)
	if objectHit.Damage == 0 then return end

	local vehicle = objectHit.Object.object :: Instance
	if not vehicle:IsA("Model") then return end
	if not VehicleFacade.validateVehicle(vehicle) then return end

	local currentTime = os.clock()

	local cacheData: CacheData? = cacheMap[vehicle]
	if not cacheData then
		cacheData = {
			Parts = funcs.getVehicleParts(vehicle),
			PrevHealth = objectHit.Object:getMaxHealth(),
		}
		cacheMap[vehicle] = cacheData

		lifetime.child(vehicle).listen(vehicle.AncestryChanged, function(oldParent: Instance, newParent: Instance?)
			if not newParent then
				cacheMap[vehicle] = nil
				log:debug("Removed vehicle from rust cache: {}", vehicle.Name)
			end
		end)

		log:debug("Cached vehicle in rust cache: {}", vehicle.Name)
	end

	assert(cacheData)

	local maxHealth = objectHit.Object:getMaxHealth()
	local lostHealthPercent = funcs.getLostHealthPercent(objectHit.Object:getHealth(), maxHealth)
	local prevHealthPercent = funcs.getLostHealthPercent(cacheData.PrevHealth, maxHealth)

	if lostHealthPercent - prevHealthPercent >= STEP_PERCENT then
		cacheData.PrevHealth = objectHit.Object:getHealth()

		local rustedParts: { BasePart } = funcs.getRustedPartsPercent(lostHealthPercent, cacheData.Parts)
		for _, part: BasePart in ipairs(rustedParts) do
			funcs.rustifyPart(part)
		end

		log:debug("Time taken rustifying: {:.1f}ms", (os.clock() - currentTime) * 1000)
	end
end

function funcs.getLostHealthPercent(health: number, maxHealth: number): number
	local lost = (maxHealth - health) / maxHealth
	return math.clamp(lost * 100, 0, 100)
end

function funcs.rustifyPart(part: BasePart)
	part.Color = RUST_COLOR
	part.Material = RUST_MATERIAL
	part:SetAttribute(RUST_ATTRIBUTE, true)
end

function funcs.getRustedPartsPercent(percent: number, parts: { BasePart }): { BasePart }
	percent = math.clamp(percent, 0, 100)

	local totalParts = #parts
	if totalParts == 0 then return {} end

	local targetRustedCount = math.floor(totalParts * (percent / 100) + 0.00001)

	local currentRustedCount = 0
	local candidates: { BasePart } = {}
	for _, part in ipairs(parts) do
		if not part.Parent then continue end

		if funcs.isRustedPart(part) then
			currentRustedCount += 1
		else
			candidates[#candidates + 1] = part
		end
	end

	local needed = targetRustedCount - currentRustedCount
	if needed <= 0 then return {} end

	needed = math.min(needed, #candidates)
	if needed <= 0 then return {} end

	local selected: { BasePart } = {}
	for i = 1, needed do
		local idx = math.random(1, #candidates)
		selected[#selected + 1] = candidates[idx]
		table.remove(candidates, idx)
	end

	return selected
end

function funcs.isRustedPart(part: BasePart): boolean
	return part:GetAttribute(RUST_ATTRIBUTE) ~= nil
end

function funcs.getVehicleParts(vehicle: Model): { BasePart }
	local parts = {} :: { BasePart }

	for _, part: Instance in vehicle:GetDescendants() do
		if part:IsA("BasePart") then table.insert(parts, part :: BasePart) end
	end

	return parts
end

return module

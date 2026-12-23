--!strict

local module = {}

-- IMPORTS
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretSystemConfig = require(CombatSystemsShared.TurretSystem.TurretSystemConfig)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- IMPORTS INTERNAL
local TurretRigEvents = require(script.Parent.Parent.Events.TurretRigEvents)

-- STATE
local lifetime: ApplicationService.Scope

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope
end

function module.start(scope: ApplicationService.Scope)
	for _, folder: Instance in ipairs(CollectionService:GetTagged(TurretSystemConfig.StationaryFolderTag)) do
		module.rigTurrets(folder)
		module.promptTurrets(folder)
	end
end

function module.promptTurrets(instance: Instance)
	local turrets: { Model } = TurretFacade.findDescendantTurrets(instance)
	for _, turretModel: Model in ipairs(turrets) do
		module.promptTurret(turretModel)
	end
end

function module.promptTurret(turretModel: Model)
	local seat: BasePart? = TurretFacade.findTurretSeat(turretModel)
	if not seat then return end

	local turretInfo = TurretFacade.parseTurretInfo(turretModel)
	local prompt: ProximityPrompt = VehicleSystemConfig.BasePrompt:Clone()
	prompt.ObjectText = turretModel.Name
	prompt.ActionText = "Use"
	prompt.HoldDuration = turretInfo.TurretConfig.SeatConfig.PromptHoldDuration
	prompt.MaxActivationDistance = turretInfo.TurretConfig.SeatConfig.PromptDistance
	prompt.RequiresLineOfSight = false
	local promptScope = lifetime.own(prompt)
	promptScope.listen(prompt.Triggered, function(player: Player)
		TurretRigEvents.SeatPromptTriggered:fire(player, turretInfo, prompt)
	end)
	prompt.Parent = seat
end

function module.rigTurrets(instance: Instance)
	local turrets: { Model } = TurretFacade.findDescendantTurrets(instance)
	for _, turretModel: Model in ipairs(turrets) do
		module.rigTurret(turretModel)
	end
end

function module.rigTurret(turret: Model)
	assert(TurretFacade.validateTurret(turret), "Turret doesn't have turret tag")
	local turretConfig = TurretFacade.getConfig(turret.Name)
	assert(turretConfig, "Turret doesn't have config")

	local turretSeat: BasePart? = TurretFacade.findTurretSeat(turret)

	local yawBase: BasePart? = turret:FindFirstChild("YawBase") :: BasePart?
	assert(yawBase and yawBase:IsA("Part"), "Turret yaw base part not found")
	local pitchBase: BasePart? = turret:FindFirstChild("PitchBase") :: BasePart?
	assert(pitchBase and pitchBase:IsA("Part"), "Turret pitch base part not found")

	local turretBody: Model? = turret:FindFirstChild("Body") :: Model?
	assert(turretBody and turretBody:IsA("Model"), "Turret body model not found")
	local turretGun: Model? = turret:FindFirstChild("Gun") :: Model?
	assert(turretGun and turretGun:IsA("Model"), "Turret gun model not found")
	local bodyRoot: BasePart? = turretBody.PrimaryPart
	assert(bodyRoot, "No primary part found in turret body model")
	local gunRoot: BasePart? = turretGun.PrimaryPart
	assert(gunRoot, "No primary part found in turret gun model")

	local cameraFirstPerson: BasePart? = turret:FindFirstChild("CameraFirstPerson") :: BasePart?
	assert(cameraFirstPerson and cameraFirstPerson:IsA("BasePart"), "No CameraFirstPerson part found in turret model")
	local firingPoint: BasePart? = turret:FindFirstChild("FiringPoint") :: BasePart?
	assert(firingPoint and firingPoint:IsA("BasePart"), "No FiringPoint part found in turret model")
	local firingPointCoax: BasePart? = turret:FindFirstChild("FiringPointCoax") :: BasePart?
	assert(not turretConfig.GunConfig.EnableCoax or (firingPointCoax and firingPointCoax:IsA("BasePart")), "No FiringPointCoax part found in turret model")

	for _, descendant: Instance in ipairs(turret:GetDescendants()) do
		if not descendant:IsA("Weld") then continue end
		if descendant.Parent == yawBase then continue end
		if descendant.Parent == turretSeat then continue end
		descendant:Destroy()
	end

	for _, descendant: Instance in ipairs(turretBody:GetDescendants()) do
		if not descendant:IsA("BasePart") then continue end
		if descendant == bodyRoot then continue end
		RigUtil.weld(descendant, bodyRoot)
	end
	for _, descendant: Instance in ipairs(turretGun:GetDescendants()) do
		if not descendant:IsA("BasePart") then continue end
		if descendant == gunRoot then continue end
		RigUtil.weld(descendant, gunRoot)
	end

	local turretViewFolder = turret:FindFirstChild("TurretView") or Instance.new("Folder")
	assert(turretViewFolder:IsA("Folder"), "Expected TurretView to be a Folder")
	turretViewFolder.Name = "TurretView"
	turretViewFolder.Parent = turret

	local soundConfig = turretConfig.DecorConfig.SoundsConfig
	local coaxSoundConfig = turretConfig.GunConfig.CoaxConfig.DecorConfig.SoundsConfig

	RigUtil.attachSound(lifetime, "Fire", soundConfig.FireSound, firingPoint)
	if firingPointCoax then RigUtil.attachSound(lifetime, "FireCoax", coaxSoundConfig.FireSound, firingPointCoax) end

	RigUtil.attachSound(lifetime, "Reload", soundConfig.ReloadSound, gunRoot)
	RigUtil.attachSound(lifetime, "ReloadCoax", coaxSoundConfig.ReloadSound, gunRoot)
	RigUtil.attachSound(lifetime, "Switch", soundConfig.SwitchSound, gunRoot)

	RigUtil.attachSound(lifetime, "CoaxSelect", soundConfig.CoaxSelectSound, yawBase)
	RigUtil.attachSound(lifetime, "TraverseStart", soundConfig.TraverseStartSound, yawBase)
	RigUtil.attachSound(lifetime, "Traverse", soundConfig.TraverseSound, yawBase)
	RigUtil.attachSound(lifetime, "TraverseEnd", soundConfig.TraverseEndSound, yawBase)

	local yawMotor = turretViewFolder:FindFirstChild("YawMotor") or Instance.new("Motor6D")
	assert(yawMotor:IsA("Motor6D"), "Expected YawMotor to be a Motor6D")
	yawMotor.Name = "YawMotor"
	yawMotor.Part0 = yawBase
	yawMotor.Part1 = bodyRoot
	yawMotor.C0 = yawBase.CFrame:ToObjectSpace(bodyRoot.CFrame)
	yawMotor.Parent = turretViewFolder

	bodyRoot.RootPriority = 1 -- bodyRoot will have priority over PitchBase
	RigUtil.weld(pitchBase, bodyRoot)

	local pitchMotor = turretViewFolder:FindFirstChild("PitchMotor") or Instance.new("Motor6D")
	assert(pitchMotor:IsA("Motor6D"), "Expected PitchMotor to be a Motor6D")
	pitchMotor.Name = "PitchMotor"
	pitchMotor.Part0 = pitchBase
	pitchMotor.Part1 = gunRoot
	pitchMotor.C0 = pitchBase.CFrame:ToObjectSpace(gunRoot.CFrame)
	pitchMotor.Parent = turretViewFolder

	RigUtil.weld(cameraFirstPerson, gunRoot)
	RigUtil.weld(firingPoint, gunRoot)
	if firingPointCoax then
		RigUtil.weld(firingPointCoax, gunRoot)
	end

	for _, descendant: Instance in ipairs(turret:GetDescendants()) do
		if not descendant:IsA("BasePart") then continue end
		descendant.Anchored = false
	end
end

return module

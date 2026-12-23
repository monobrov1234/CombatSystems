--!strict

local module = {}
local funcs = {}

-- IMPORTS
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunSystem = script.Parent.Parent.Parent
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local BackpackEvents = require(GunSystem.Platform.Events.BackpackEvents)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local GunClientFacade = require(GunSystem.Platform.GunClientFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunFireEvents = require(GunSystem.Fire.Events.GunFireEvents)
local GunReloadEvents = require(GunSystem.Reload.Events.GunReloadEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local mouse = player:GetMouse()

-- TYPES
type GunHudFrame = Frame & { GunName: TextLabel, GunDescription: TextLabel, Ammo: Frame & { MagSize: TextLabel, AmmoSize: TextLabel } }
type GunHudGui = ScreenGui & { Frame: GunHudFrame }
type GunCursorGui = Frame & { ReloadBar: Frame }
type ReloadBarFrame = Frame & { ReloadProgress: Frame }

-- FINALS
local gunCleaner = ConnectionCleaner.new()

-- STATE
local cursorGui: GunCursorGui
local hudGui: GunHudGui
local reloadBarMargin = 0.04
local gunInfo: GunFacade.GunInfo?
local reloadBarClone: ReloadBarFrame?

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	CharacterFacade.onSpawn(funcs.handleCharacterAdded, function()
		BackpackEvents.GunEquipped:connect(funcs.handleGunEquipped)
		BackpackEvents.GunUnequipped:connect(funcs.handleGunUnequipped)
		BackpackEvents.SetGunState:connect(funcs.handleSetGunState)
		GunReloadEvents.ReloadStarted:connect(funcs.handleReloadStarted)
		GunFireEvents.FireGun:connect(funcs.handleFireGun)
	end)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(_character: Model)
	local playerGui = player.PlayerGui
	local guiRoot = playerGui:WaitForChild("CombatSystemsGui") :: Instance
	local gunSystemGui = guiRoot:WaitForChild("GunSystemGui") :: Instance
	cursorGui = gunSystemGui:WaitForChild("GunCursorHud") :: GunCursorGui
	hudGui = gunSystemGui:WaitForChild("GunHud") :: GunHudGui
end

function funcs.handleGunEquipped(newGunInfo: GunFacade.GunInfo)
	gunInfo = newGunInfo

	local state: GunClientFacade.GunState? = GunClientFacade.getStateFor(newGunInfo.Tool)
	assert(state)

	hudGui.Frame.GunName.Text = newGunInfo.Tool.Name
	hudGui.Frame.GunDescription.Text = newGunInfo.Config.Description
	funcs.updateHud(state.SharedState.MagSize, state.SharedState.AmmoSize)
	hudGui.Enabled = true
end

function funcs.handleGunUnequipped()
	gunCleaner:disconnectAll()
	hudGui.Enabled = false
	if reloadBarClone then
		reloadBarClone:Destroy()
		reloadBarClone = nil
	end
	gunInfo = nil
end

function funcs.handleSetGunState(gunTool: Tool, newState: GunClientFacade.SharedGunState)
	local equipped = GunClientFacade.getEquippedGun()
	if not equipped or equipped.Tool ~= gunTool then return end
	funcs.updateHud(newState.MagSize, newState.AmmoSize)
end

function funcs.handleReloadStarted(duration: number)
	funcs.startReload(duration)
end

function funcs.handleFireGun()
	local equipped = GunClientFacade.getEquippedGun()
	if not equipped then return end
	local state = GunClientFacade.getStateFor(equipped.Tool)
	if not state then return end
	funcs.updateHud(state.SharedState.MagSize, state.SharedState.AmmoSize)
end

function funcs.updateHud(magSize: number, ammoSize: number)
	hudGui.Frame.Ammo.MagSize.Text = tostring(magSize)
	hudGui.Frame.Ammo.AmmoSize.Text = tostring(ammoSize)
end

function funcs.startReload(duration: number)
	if not gunInfo then return end

	local barClone = (cursorGui.ReloadBar:Clone()) :: ReloadBarFrame
	reloadBarClone = barClone
	local inset = GuiService:GetGuiInset()
	barClone.Position = UDim2.new(0, mouse.X + inset.X, reloadBarMargin, mouse.Y + inset.Y)
	barClone.Parent = cursorGui

	local startTime = os.clock()
	local connection: RBXScriptConnection
	connection = gunCleaner:add(RunService.PreSimulation:Connect(function()
		local progress = math.clamp((os.clock() - startTime) / duration, 0, 1)
		if progress < 1 then
			barClone.Position = UDim2.new(0, mouse.X + inset.X, reloadBarMargin, mouse.Y + inset.Y)
			barClone.ReloadProgress.Size = UDim2.new(progress, 0, 1, 0)
			barClone.ReloadProgress.Visible = true
			barClone.Visible = true
		else
			barClone:Destroy()
			if (reloadBarClone :: any) == (barClone :: any) then reloadBarClone = nil end
			gunCleaner:disconnect(connection)
		end
	end)) :: RBXScriptConnection
end

return module

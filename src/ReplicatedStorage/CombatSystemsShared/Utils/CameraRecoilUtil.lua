--!strict

local module = {}
local funcs = {}
module.__index = module

-- IMPORTS
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

-- TYPES
type KickJob = {
	delta: Vector3,
	elapsed: number,
	duration: number,
	lastAlpha: number,
}

export type SelfObject = typeof(setmetatable({}, module)) & {
	bindName: string,
	offset: Vector3,
	applied: Vector3,
	kicks: { KickJob },
	running: boolean,
}

-- PUBLIC API
function module.new(): SelfObject
	local self = setmetatable({}, module) :: SelfObject
	self.bindName = "CameraRecoil_" .. HttpService:GenerateGUID(false)
	self.running = false
	self.offset = Vector3.new()
	self.applied = Vector3.new()
	self.kicks = {}
	return self
end

function module.Kick(self: SelfObject, pitchDeg: number?, yawDeg: number?, rollDeg: number?, strength: number?, lerpTime: number?)
	local finalStrength = strength or 1
	local delta = Vector3.new(math.rad(pitchDeg or 0), math.rad(yawDeg or 0), math.rad(rollDeg or 0)) * finalStrength

	local elapsed = lerpTime or 0
	if elapsed <= 0 then
		self.offset += delta
		return
	end

	table.insert(self.kicks, {
		delta = delta,
		elapsed = 0,
		duration = elapsed,
		lastAlpha = 0,
	})
end

function module.Start(self: SelfObject)
	if self.running then return end
	self.running = true

	RunService:BindToRenderStep(self.bindName, Enum.RenderPriority.Camera.Value + 1, function(dt)
		funcs.step(self, dt)
	end)
end

function module.Stop(self: SelfObject)
	if not self.running then return end
	self.running = false
	RunService:UnbindFromRenderStep(self.bindName)
end

function module.Reset(self: SelfObject)
	self.offset = Vector3.new()
	self.applied = Vector3.new()
	table.clear(self.kicks)
end

function module.Destroy(self: SelfObject)
	self:Stop()
	self:Reset()
end

-- INTERNAL FUNCTIONS
function funcs.step(self: SelfObject, dt: number)
	local camera = workspace.CurrentCamera
	if not camera then return end

	if dt > (1 / 20) then dt = 1 / 20 end

	for i = #self.kicks, 1, -1 do
		local k = self.kicks[i]
		k.elapsed += dt

		local a = funcs.easeOutCubic(k.elapsed / k.duration)
		local da = a - k.lastAlpha
		k.lastAlpha = a

		self.offset += k.delta * da

		if k.elapsed >= k.duration then table.remove(self.kicks, i) end
	end

	local d = self.offset - self.applied
	if d.Magnitude == 0 then return end
	self.applied = self.offset

	local cf = camera.CFrame

	cf = funcs.rotateAround(cf, Vector3.yAxis, d.Y)

	cf = funcs.rotateAround(cf, cf.RightVector, d.X)

	if d.Z ~= 0 then cf = funcs.rotateAround(cf, cf.LookVector, d.Z) end

	camera.CFrame = cf
end

function funcs.easeOutCubic(u: number): number
	local x = math.clamp(u, 0, 1)
	local inv = 1 - x
	return 1 - inv * inv * inv
end

function funcs.rotateAround(cf: CFrame, axis: Vector3, angle: number): CFrame
	if angle == 0 then return cf end

	local pos = cf.Position
	return CFrame.new(pos) * CFrame.fromAxisAngle(axis.Unit, angle) * CFrame.new(-pos) * cf
end

return module

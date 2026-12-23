--!strict

local module = {}

-- PUBLIC API
function module.init()
	module.ProjectileFolder = workspace:WaitForChild("Projectiles") :: Folder
end

return module

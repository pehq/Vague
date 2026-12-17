local SharedFolder = script.Parent.Parent

local Names = require(SharedFolder.Modules.Names)
local RemoteAccess = require(SharedFolder.Modules.RemoteAccess)

local UnreliableVFX = RemoteAccess.get(Names.Remotes.VFX)

local VFXUtils = {}
for i, v in pairs(SharedFolder.VFX:GetChildren()) do
	if v:IsA("ModuleScript") == false then
		continue
	end
	VFXUtils[v.Name] = require(v)
end

UnreliableVFX.OnClientEvent:Connect(function(vfxname, ...)
	VFXUtils[vfxname](...)
end)
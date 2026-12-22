local SharedFolder = script.Parent.Parent

local Names = require(SharedFolder.Scripts.Names)
local RemoteAccess = require(SharedFolder.Scripts.RemoteAccess)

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
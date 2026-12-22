--!strict
-- The one place that finds (or, on the server, creates) the weapon remotes.
--
-- The server creates any remote that is missing, so a fresh place works without
-- hand-made RemoteEvents. If the remote already exists in the place file it is
-- used as is. Clients wait for the server to create it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Names = require(script.Parent.Names)

local RemoteAccess = {}

local UNRELIABLE: { [string]: boolean } = {
	[Names.Remotes.VFX] = true,
}

local function getFolder(): Folder
	local root = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
	local folder = root:FindFirstChild("Remotes")
	if folder then
		return folder :: Folder
	end

	if RunService:IsServer() then
		local created = Instance.new("Folder")
		created.Name = "Remotes"
		created.Parent = root
		return created
	end

	return root:WaitForChild("Remotes") :: Folder
end

-- Returns the remote with the given instance name (use `Names.Remotes.*`).
function RemoteAccess.get(name: string): RemoteEvent | UnreliableRemoteEvent
	local folder = getFolder()
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing :: any
	end

	if RunService:IsServer() then
		local remote = Instance.new(if UNRELIABLE[name] then "UnreliableRemoteEvent" else "RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote :: any
	end

	return folder:WaitForChild(name) :: any
end

return RemoteAccess

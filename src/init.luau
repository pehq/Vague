--Pehq
--This used to package the system into one modulescript as a model.

local LodDataService = game:GetService("LodDataService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
--set up
local Vague = {}

local function load(folder, destination)
    for i, v in ipairs(folder:GetChildren()) do
        v.Parent = destination
    end
end

local function SetUp()
    Vague["SharedWeaponSystem"] = script.shared.SharedWeaponSystem
    Vague["ClientWeaponSystem"] = script.client.ClientWeaponSystem
	Vague["ServerWeaponSystem"] = script.server.ServerWeaponSystem
	
	--load assets
	script.assets.ToolStorage.Parent = Vague.SharedWeaponSystem
	script.assets.Models.Parent = Vague.SharedWeaponSystem
	script.assets.Configuration.Parent = Vague.SharedWeaponSystem
    script.assets.GuiValues.Parent = Vague.ClientWeaponSystem
    script.assets.Controls.Parent = Vague.ClientWeaponSystem
    
	
	--load packages
    if ReplicatedStorage:FindFirstChild("Packages") then
        load(script.Packages, ReplicatedStorage:FindFirstChild("Packages"))
    else
        script.Packages.Parent = ReplicatedStorage 
    end

    if ServerScriptService:FindFirstChild("ServerPackages") then
        load(script.ServerPackages, ServerScriptService:FindFirstChild("ServerPackages"))
    else
        script.ServerPackages.Parent = ServerScriptService 
    end
	
	--load scripts
    load(script.character, StarterPlayer.StarterCharacterScripts)
    script.shared.SharedWeaponSystem.Parent = ReplicatedStorage
    script.client.ClientWeaponSystem.Parent = StarterPlayer.StarterPlayerScripts
    script.server.ServerWeaponSystem.Parent = ServerScriptService
    
    --load UI
    local VagueUI = Instance.new("Folder")
    VagueUI.Name = "VagueUI"
    VagueUI.Parent = StarterPlayer.StarterPlayerScripts
    load(script.ui, VagueUI)
end

SetUp() --runs once it is required.

return Vague
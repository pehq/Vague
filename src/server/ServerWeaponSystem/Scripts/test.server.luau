--Pehq
--Set up all weapon data onto a tool for debugging purpouses.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.SharedWeaponSystem
local ToolStorage = shared.ToolStorage

local configs = require(shared.Names)

function DebugToolPlrSetup(plr:Player) 
    for _, v in ipairs(shared.WeaponData:GetChildren()) do
        if not v:IsA("ModuleScript") then
            continue
        end

        local ToolClone : Tool = ToolStorage.BaseTool:Clone()
        ToolClone.Name = v.Name
        ToolClone:AddTag(configs.Tags.Gun)
        ToolClone:SetAttribute("WeaponData", v.Name)
        ToolClone.Parent = plr.Backpack
    end
end

Players.PlayerAdded:Connect(function(plr: Player)
    plr.CharacterAdded:Connect(function(char: Model)
        DebugToolPlrSetup(plr)
    end)
end)
--Pehq
--Set up all weapon data onto a tool for debugging purpouses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.SharedWeaponSystem
local ToolStorage = shared.ToolStorage

local configs = require(shared.Scripts.Names)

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

return function(context, players)
    for _, player in ipairs(players) do
        print("Loading weapon data for " .. player.Name)

        -- Your weapon loading code goes here
        DebugToolPlrSetup(player)
    end

    return "Weapon data loaded successfully!"
end

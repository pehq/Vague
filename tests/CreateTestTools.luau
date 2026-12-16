--[[
	Paste this whole script into the Studio command bar (View > Command Bar) in EDIT mode.
	It is a setup helper, not game code, so it lives outside src/ and Rojo does not sync it.

	It creates:
	  * one Tool in StarterPack for every Test* module in SharedWeaponSystem.WeaponData
	    (a Handle with a "Muzzle" attachment, the "PekuGun" tag and the WeaponData attribute)
	  * three stationary R15 dummies to shoot at (optional)

	Running it again replaces the tools and dummies it made. Save the place afterwards,
	because the tools and dummies are part of the place file, not of the repo.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local StarterPack = game:GetService("StarterPack")

-- ---- settings -------------------------------------------------------------
local ONLY = nil -- e.g. { "TestSemi", "TestAuto" } to create just these tools
local SPAWN_DUMMIES = true
local DUMMY_ORIGIN = Vector3.new(0, 5, -35) -- the row of dummies is centred here
-- ---------------------------------------------------------------------------

local WeaponData = ReplicatedStorage.SharedWeaponSystem.WeaponData

-- Tools
local made = {}
for _, module in WeaponData:GetChildren() do
	if not (module:IsA("ModuleScript") and module.Name:sub(1, 4) == "Test") then
		continue
	end
	if ONLY and not table.find(ONLY, module.Name) then
		continue
	end

	local old = StarterPack:FindFirstChild(module.Name)
	if old then
		old:Destroy()
	end

	local tool = Instance.new("Tool")
	tool.Name = module.Name
	tool.ToolTip = module.Name
	tool.RequiresHandle = true
	tool.CanBeDropped = false

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 0.9, 3)
	handle.Color = Color3.fromRGB(60, 60, 70)
	handle.Material = Enum.Material.Metal
	handle.Parent = tool

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0, -1.5) -- the front tip of the handle
	muzzle.Parent = handle

	tool:SetAttribute("WeaponData", module.Name)
	tool:AddTag("PekuGun")
	tool.Parent = StarterPack
	table.insert(made, module.Name)
end
table.sort(made)
print(`[TestTools] created {#made} tools in StarterPack: {table.concat(made, ", ")}`)

-- Dummies
if SPAWN_DUMMIES then
	local function makeDummy(name: string, offsetX: number, maxHealth: number, tags: { string })
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end

		local model = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		model.Name = name

		local humanoid = model:FindFirstChildOfClass("Humanoid")
		humanoid.MaxHealth = maxHealth
		humanoid.Health = maxHealth
		humanoid.DisplayName = name

		model.Parent = workspace
		model:PivotTo(CFrame.new(DUMMY_ORIGIN + Vector3.new(offsetX, 0, 0)) * CFrame.Angles(0, math.pi, 0))
		model.HumanoidRootPart.Anchored = true -- stand still

		for _, tag in tags do
			model:AddTag(tag)
		end
	end

	makeDummy("Dummy", -10, 100, {}) -- dies: kills, Killed signal
	makeDummy("Dummy_Tough", 0, 10000, {}) -- survives: read damage as 10000 - Health
	makeDummy("Dummy_NoDamage", 10, 100, { "NoDamage" }) -- must take no damage
	print("[TestTools] created Dummy, Dummy_Tough and Dummy_NoDamage")
end

--!nonstrict
-- Keeps the existing GuiValues (value objects the GUI in the place file reads)
-- in step with ClientState, so the GUI keeps working unchanged. Remove this
-- once the GUI reads ClientState directly.

local GuiValuesAdapter = {}

-- ClientState key -> name of the value object under GuiValues.
local MAPPING = {
	Equipped = "Equipped",
	Ammo = "Ammo",
	MaxAmmo = "MaxAmmo",
	WeaponData = "WeaponData",
	WeaponName = "WeaponName",
	Description = "Description",
	Shooting = "Activated",
	FirstPerson = "FirstPerson",
}

function GuiValuesAdapter.start(guiValues: Instance, ClientState)
	local function push(key: string, value: any)
		local name = MAPPING[key]
		local object = name and guiValues:FindFirstChild(name)
		if object then
			object.Value = value
		end
	end

	for key in MAPPING do
		push(key, ClientState.get(key))
	end

	ClientState.Changed:Connect(push)

	ClientState.Hit:Connect(function(...)
		local hit = guiValues:FindFirstChild("Hit")
		if hit and hit:IsA("BindableEvent") then
			hit:Fire(...)
		end
	end)
end

return GuiValuesAdapter

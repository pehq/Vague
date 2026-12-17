local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local plrGui = LocalPlayer.PlayerGui

local SharedFolder = ReplicatedStorage.SharedWeaponSystem
local Remotes = SharedFolder.Remotes

local dmgScreenGui = Instance.new("ScreenGui")
dmgScreenGui.Name = "dmgIndicator"
dmgScreenGui.ScreenInsets = Enum.ScreenInsets.None
dmgScreenGui.IgnoreGuiInset = false
dmgScreenGui.Parent = plrGui

local indicated = {}

function offsetPos(x, s)
	return 1 / (-x - 1/s) + s
end

function newDmgUI(adornee, num)
	local bbg = Instance.new("BillboardGui")
	bbg.Size = UDim2.fromOffset(25, 25)
	bbg.Adornee = adornee
	bbg.AlwaysOnTop = true
	
	local textFrame = Instance.new("TextLabel")
	textFrame.Size = UDim2.fromScale(1, 1)
	textFrame.BackgroundTransparency = 1
	textFrame.Text = num
	textFrame.TextColor3 = Color3.new(1,1,1)
	textFrame.TextStrokeTransparency = 0
	textFrame.TextStrokeColor3 = Color3.new(0,0,0)
	textFrame.TextScaled = false
	textFrame.TextSize = 20
	textFrame.Parent = bbg
	
	bbg.Parent = dmgScreenGui

	return bbg, textFrame
end

Remotes.DamageIndicator.OnClientEvent:Connect(function(dmg:number, hp:number, mhp, hit:BasePart)
	--print(`You have hit {hit.Name} for {dmg} damage!`)
	
	--Play sound at a higher pitch
	SoundService["bass.wav"].PitchShiftSoundEffect.Octave = 1 + ((1 - hp / mhp) / 2)
	SoundService["bass.wav"]:Play()

	if hit == nil then
		return
	end

	--Create a GUI object indicating that damage was done.
	local dmgIndication = indicated[hit]
	if dmgIndication == nil then
		local bbg = newDmgUI(hit, dmg)
		
		indicated[hit] = {
			dmg,
			os.clock(),
			os.clock(),
			bbg.TextLabel
		}
	else
		indicated[hit][1] += dmg
		indicated[hit][2] = os.clock()
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for i, v in pairs(indicated) do
		--drift effect
		print(os.clock() - v[3])
		v[4].Parent.StudsOffsetWorldSpace = Vector3.yAxis * offsetPos(os.clock() - v[3], 3)

		--Set text
		v[4].Text = math.round(v[1])
		
		--clean up once finished
		if os.clock() - v[2] > 3 then
			--Clean up
			v[4]:Destroy()
			indicated[i] = nil
		end
	end
end)
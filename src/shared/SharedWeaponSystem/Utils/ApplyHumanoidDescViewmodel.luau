return function(vm: Model, hd: HumanoidDescription)
    local newHD = Instance.new("HumanoidDescription")
    --Transfer the values to a new Humanoid description
    newHD.Shirt = hd.Shirt
    
    newHD.LeftArmColor = hd.LeftArmColor
    newHD.RightArmColor = hd.RightArmColor
    
    newHD.LeftArm = hd.LeftArm
    newHD.RightArm = hd.RightArm

    newHD.BodyTypeScale = hd.BodyTypeScale
    newHD.DepthScale = hd.DepthScale
    newHD.HeadScale = hd.HeadScale
    newHD.HeightScale = hd.HeightScale
    newHD.ProportionScale = hd.ProportionScale
    newHD.WidthScale = hd.WidthScale

    --Apply the transferred values
    local Humanoid = vm:FindFirstChildOfClass("Humanoid")
    Humanoid:ApplyDescriptionAsync(newHD)
    newHD:Destroy()
end
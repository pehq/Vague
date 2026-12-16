-- This is a local/client script you would create in StarterPlayerScripts, for example
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const Cmdr = require(ReplicatedStorage:WaitForChild("CmdrClient"), 60)

-- Optional. Configurable, and you can choose multiple keys
Cmdr:SetActivationKeys({ Enum.KeyCode.F2 })

-- You can call any extra methods here, like SetPlaceName, or access the registry to register a hook on the client only (if you want to!)
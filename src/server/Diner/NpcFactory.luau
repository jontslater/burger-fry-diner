-- Blocky Roblox-style customer NPCs and simple drive-thru cars.
local NpcFactory = {}

local SKIN = {
	Color3.fromRGB(255, 214, 170),
	Color3.fromRGB(232, 176, 132),
	Color3.fromRGB(196, 132, 92),
	Color3.fromRGB(140, 92, 64),
}

local SHIRTS = {
	Color3.fromRGB(255, 107, 107),
	Color3.fromRGB(78, 205, 196),
	Color3.fromRGB(255, 195, 67),
	Color3.fromRGB(120, 150, 255),
	Color3.fromRGB(255, 141, 192),
}

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function bodyPart(name: string, size: Vector3, color: Color3, cf: CFrame, parent: Model): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = cf
	p.Anchored = false
	p.CanCollide = name == "HumanoidRootPart"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Massless = name ~= "HumanoidRootPart"
	p.Parent = parent
	return p
end

function NpcFactory.CreateCustomer(name: string, position: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name

	local skin = SKIN[math.random(1, #SKIN)]
	local shirt = SHIRTS[math.random(1, #SHIRTS)]

	local root = bodyPart("HumanoidRootPart", Vector3.new(2, 2, 1), shirt, position, model)
	root.Transparency = 1
	root.CanCollide = true

	local torso = bodyPart("Torso", Vector3.new(2, 2, 1), shirt, position, model)
	local head = bodyPart("Head", Vector3.new(1.2, 1.2, 1.2), skin, position * CFrame.new(0, 1.6, 0), model)
	head.Shape = Enum.PartType.Ball
	local leftArm = bodyPart("Left Arm", Vector3.new(1, 2, 1), skin, position * CFrame.new(-1.5, 0, 0), model)
	local rightArm = bodyPart("Right Arm", Vector3.new(1, 2, 1), skin, position * CFrame.new(1.5, 0, 0), model)
	local leftLeg = bodyPart("Left Leg", Vector3.new(1, 2, 1), Color3.fromRGB(52, 72, 120), position * CFrame.new(-0.5, -2, 0), model)
	local rightLeg = bodyPart("Right Leg", Vector3.new(1, 2, 1), Color3.fromRGB(52, 72, 120), position * CFrame.new(0.5, -2, 0), model)

	weld(root, torso)
	weld(root, head)
	weld(root, leftArm)
	weld(root, rightArm)
	weld(root, leftLeg)
	weld(root, rightLeg)

	local humanoid = Instance.new("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.WalkSpeed = 10
	humanoid.JumpPower = 0
	humanoid.Parent = model

	model.PrimaryPart = root

	local bubble = Instance.new("BillboardGui")
	bubble.Name = "OrderBubble"
	bubble.Size = UDim2.fromOffset(120, 36)
	bubble.StudsOffset = Vector3.new(0, 3.2, 0)
	bubble.AlwaysOnTop = true
	bubble.Parent = head
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	label.BackgroundTransparency = 0.1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(60, 50, 40)
	label.Text = "..."
	label.Parent = bubble
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label

	return model
end

function NpcFactory.ClaimServer(model: Model)
	local root = model.PrimaryPart
	if root then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
end

function NpcFactory.SetOrderText(model: Model, text: string)
	local label = model:FindFirstChild("Text", true)
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

function NpcFactory.CreateHelper(position: CFrame): Model
	local helper = NpcFactory.CreateCustomer("Helper", position)
	NpcFactory.SetOrderText(helper, "Helper")
	local torso = helper:FindFirstChild("Torso")
	if torso and torso:IsA("BasePart") then
		torso.Color = Color3.fromRGB(255, 236, 150)
	end
	return helper
end

function NpcFactory.CreateCar(position: CFrame, color: Color3?): Model
	local model = Instance.new("Model")
	model.Name = "DriveThruCar"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(6, 1.6, 10)
	body.Color = color or SHIRTS[math.random(1, #SHIRTS)]
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CFrame = position
	body.Parent = model

	local cabin = Instance.new("Part")
	cabin.Name = "Cabin"
	cabin.Size = Vector3.new(5.2, 1.6, 4.5)
	cabin.Color = Color3.fromRGB(180, 220, 235)
	cabin.Material = Enum.Material.Glass
	cabin.Transparency = 0.25
	cabin.Anchored = true
	cabin.CanCollide = false
	cabin.CFrame = position * CFrame.new(0, 1.5, -0.4)
	cabin.Parent = model

	for _, offset in { Vector3.new(-2.6, -0.7, 3), Vector3.new(2.6, -0.7, 3), Vector3.new(-2.6, -0.7, -3), Vector3.new(2.6, -0.7, -3) } do
		local wheel = Instance.new("Part")
		wheel.Name = "Wheel"
		wheel.Shape = Enum.PartType.Cylinder
		wheel.Size = Vector3.new(0.8, 1.4, 1.4)
		wheel.Color = Color3.fromRGB(30, 30, 30)
		wheel.Anchored = true
		wheel.CanCollide = false
		wheel.CFrame = position * CFrame.new(offset) * CFrame.Angles(0, 0, math.rad(90))
		wheel.Parent = model
	end

	model.PrimaryPart = body

	local bubble = Instance.new("BillboardGui")
	bubble.Name = "OrderBubble"
	bubble.Size = UDim2.fromOffset(130, 36)
	bubble.StudsOffset = Vector3.new(0, 3.4, 0)
	bubble.AlwaysOnTop = true
	bubble.Parent = body
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(60, 50, 40)
	label.Text = "..."
	label.Parent = bubble

	return model
end

function NpcFactory.MoveTo(model: Model, position: Vector3, timeout: number?): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	if not humanoid or not root then
		return false
	end
	humanoid:MoveTo(position)
	local finished = false
	local conn = humanoid.MoveToFinished:Connect(function()
		finished = true
	end)
	local deadline = os.clock() + (timeout or 12)
	while not finished and os.clock() < deadline and model.Parent do
		if (root.Position - position).Magnitude < 3 then
			break
		end
		task.wait(0.15)
	end
	conn:Disconnect()
	return model.Parent ~= nil
end

return NpcFactory

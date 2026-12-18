-- Shared part/model helpers for procedural diner construction.
local Visuals = {}

function Visuals.Part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Color = props.Color or Color3.fromRGB(240, 240, 240)
	p.Size = props.Size or Vector3.new(2, 2, 2)
	p.CFrame = props.CFrame or CFrame.new()
	p.Name = props.Name or "Part"
	p.Transparency = props.Transparency or 0
	p.CastShadow = if props.CastShadow == nil then true else props.CastShadow
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Parent = props.Parent
	return p
end

function Visuals.Wedge(props: { [string]: any }): WedgePart
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Color = props.Color or Color3.fromRGB(240, 240, 240)
	p.Size = props.Size or Vector3.new(2, 2, 2)
	p.CFrame = props.CFrame or CFrame.new()
	p.Name = props.Name or "Wedge"
	p.Parent = props.Parent
	return p
end

function Visuals.Billboard(adornee: BasePart, text: string, size: Vector2?, color: Color3?): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(if size then size.X else 180, if size then size.Y else 40)
	gui.StudsOffset = Vector3.new(0, adornee.Size.Y / 2 + 1.6, 0)
	gui.AlwaysOnTop = true
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = gui
	return gui
end

function Visuals.Prompt(parent: BasePart, name: string, action: string, objectText: string, hold: number?): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = objectText
	prompt.HoldDuration = hold or 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

-- Flat cylinder lying horizontally (axis along Y), like a bun or patty.
local function disc(props: { [string]: any }): Part
	local p = Visuals.Part(props)
	p.Shape = Enum.PartType.Cylinder
	local cf = props.CFrame or CFrame.new()
	p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	return p
end

function Visuals.BurgerModel(perfect: boolean): Model
	local model = Instance.new("Model")
	model.Name = if perfect then "PerfectBurger" else "Burger"

	local bunBottom = disc({
		Name = "BunBottom",
		Size = Vector3.new(0.26, 1.3, 1.3),
		Color = Color3.fromRGB(232, 176, 92),
		Parent = model,
		CanCollide = false,
	})
	local _patty = disc({
		Name = "Patty",
		Size = Vector3.new(0.22, 1.26, 1.26),
		Color = Color3.fromRGB(92, 52, 32),
		CFrame = CFrame.new(0, 0.24, 0),
		Parent = model,
		CanCollide = false,
	})
	-- Lettuce peeks out as a slightly wider, wavy-looking disc with a lighter rim.
	local _lettuce = disc({
		Name = "Lettuce",
		Size = Vector3.new(0.1, 1.42, 1.42),
		Color = Color3.fromRGB(92, 186, 78),
		CFrame = CFrame.new(0, 0.41, 0),
		Parent = model,
		CanCollide = false,
	})
	local cheese = Visuals.Part({
		Name = "Cheese",
		Size = Vector3.new(1.1, 0.05, 1.1),
		Color = Color3.fromRGB(255, 196, 48),
		CFrame = CFrame.new(0, 0.11, 0) * CFrame.Angles(0, math.rad(45), 0),
		Parent = model,
		CanCollide = false,
	})
	cheese.CanQuery = false
	local _bunTop = disc({
		Name = "BunTop",
		Size = Vector3.new(0.34, 1.32, 1.32),
		Color = Color3.fromRGB(240, 188, 104),
		CFrame = CFrame.new(0, 0.63, 0),
		Parent = model,
		CanCollide = false,
	})
	local dome = Visuals.Part({
		Name = "BunDome",
		Size = Vector3.new(1.2, 0.5, 1.2),
		Color = Color3.fromRGB(240, 188, 104),
		CFrame = CFrame.new(0, 0.65, 0),
		Parent = model,
		CanCollide = false,
	})
	dome.Shape = Enum.PartType.Ball
	for i = 1, 3 do
		local seed = Visuals.Part({
			Name = "Sesame" .. i,
			Size = Vector3.new(0.1, 0.05, 0.16),
			Color = Color3.fromRGB(255, 244, 214),
			CFrame = CFrame.new(-0.3 + (i - 1) * 0.28, 0.83, if i == 2 then 0.18 else -0.12),
			Parent = model,
			CanCollide = false,
		})
		seed.Shape = Enum.PartType.Ball
	end
	if perfect then
		local sparkle = Visuals.Part({
			Name = "Sparkle",
			Size = Vector3.new(0.25, 0.25, 0.25),
			Color = Color3.fromRGB(255, 230, 90),
			Material = Enum.Material.Neon,
			CFrame = CFrame.new(0.4, 0.99, 0),
			Parent = model,
			CanCollide = false,
		})
		sparkle.Shape = Enum.PartType.Ball
	end
	model.PrimaryPart = bunBottom
	return model
end

function Visuals.FriesModel(perfect: boolean): Model
	local model = Instance.new("Model")
	model.Name = if perfect then "PerfectFries" else "Fries"
	local carton = Visuals.Part({
		Name = "Carton",
		Size = Vector3.new(0.9, 0.9, 0.7),
		Color = Color3.fromRGB(220, 64, 64),
		Parent = model,
		CanCollide = false,
	})
	-- Lighter front stripe, classic fry-carton look.
	Visuals.Part({
		Name = "CartonStripe",
		Size = Vector3.new(0.92, 0.22, 0.72),
		Color = Color3.fromRGB(255, 226, 120),
		CFrame = carton.CFrame * CFrame.new(0, -0.1, 0),
		Parent = model,
		CanCollide = false,
	})
	for i = 1, 5 do
		local lean = math.rad((i - 3) * 5)
		Visuals.Part({
			Name = "Fry" .. i,
			Size = Vector3.new(0.13, 0.72 + (i % 2) * 0.14, 0.13),
			Color = if perfect then Color3.fromRGB(255, 220, 80) else Color3.fromRGB(242, 196, 74),
			Material = if perfect then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			CFrame = carton.CFrame * CFrame.new(-0.3 + (i - 1) * 0.15, 0.58, if i % 2 == 0 then 0.12 else -0.1) * CFrame.Angles(0, 0, lean),
			Parent = model,
			CanCollide = false,
		})
	end
	model.PrimaryPart = carton
	return model
end

function Visuals.PotatoModel(): Model
	local model = Instance.new("Model")
	model.Name = "Potato"
	local body = Visuals.Part({
		Name = "Body",
		Size = Vector3.new(1.1, 0.8, 0.85),
		Color = Color3.fromRGB(196, 150, 92),
		Parent = model,
		CanCollide = false,
	})
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(0.85, 0.85, 0.85)
	local lump = Visuals.Part({
		Name = "Lump",
		Size = Vector3.new(0.7, 0.62, 0.66),
		Color = Color3.fromRGB(186, 140, 84),
		CFrame = body.CFrame * CFrame.new(0.28, 0.04, 0.02),
		Parent = model,
		CanCollide = false,
	})
	lump.Shape = Enum.PartType.Ball
	model.PrimaryPart = body
	return model
end

function Visuals.PattyModel(): Model
	local model = Instance.new("Model")
	model.Name = "RawPatty"
	local _patty = disc({
		Name = "Patty",
		Size = Vector3.new(0.26, 1.15, 1.15),
		Color = Color3.fromRGB(214, 104, 104),
		Parent = model,
		CanCollide = false,
	})
	model.PrimaryPart = _patty
	return model
end

-- Cooked patty (optionally sitting on the bottom bun while a burger is assembled).
function Visuals.CookedPattyModel(perfect: boolean, onBun: boolean?): Model
	local model = Instance.new("Model")
	model.Name = if perfect then "PerfectPatty" else "CookedPatty"
	local y = 0
	local base: Part? = nil
	if onBun then
		local bun = disc({
			Name = "BunBottom",
			Size = Vector3.new(0.26, 1.3, 1.3),
			Color = Color3.fromRGB(232, 176, 92),
			Parent = model,
			CanCollide = false,
		})
		base = bun
		y = 0.24
	end
	local patty = disc({
		Name = "Patty",
		Size = Vector3.new(0.24, 1.2, 1.2),
		Color = Color3.fromRGB(92, 52, 32),
		Material = if perfect then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(0, y, 0),
		Parent = model,
		CanCollide = false,
	})
	-- Grill marks
	for i = -1, 1 do
		Visuals.Part({
			Name = "GrillMark",
			Size = Vector3.new(0.8, 0.03, 0.08),
			Color = Color3.fromRGB(48, 26, 16),
			CFrame = CFrame.new(0, y + 0.13, i * 0.3),
			Parent = model,
			CanCollide = false,
		})
	end
	model.PrimaryPart = base or patty
	return model
end

-- Shared cook-timer billboard used by every cooking station.
function Visuals.CookTimer(parent: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "CookTimer"
	gui.Adornee = parent
	gui.Size = UDim2.fromOffset(190, 54)
	gui.StudsOffset = Vector3.new(0, parent.Size.Y / 2 + 3.6, 0)
	gui.AlwaysOnTop = true
	gui.Enabled = false
	gui.Parent = parent

	local frame = Instance.new("Frame")
	frame.Name = "Frame"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	frame.BackgroundTransparency = 0.12
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.04, 0.06)
	label.Size = UDim2.fromScale(0.92, 0.52)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.Text = ""
	label.Parent = frame

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.fromScale(0.06, 0.66)
	track.Size = UDim2.fromScale(0.88, 0.22)
	track.BackgroundColor3 = Color3.fromRGB(60, 64, 78)
	track.BorderSizePixel = 0
	track.Parent = frame
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 170, 60)
	fill.BorderSizePixel = 0
	fill.Parent = track
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	return gui
end

-- mode: "idle" (hidden), "cooking" (countdown + progress), "ready" (READY! Grab ...)
function Visuals.SetCookTimer(parent: BasePart, mode: string, text: string, progress: number?)
	local gui = parent:FindFirstChild("CookTimer")
	if not (gui and gui:IsA("BillboardGui")) then
		return
	end
	if mode == "idle" then
		gui.Enabled = false
		return
	end
	gui.Enabled = true
	local frame = gui:FindFirstChild("Frame")
	if not frame then
		return
	end
	local label = frame:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		label.Text = text
		label.TextColor3 = if mode == "ready" then Color3.fromRGB(120, 255, 140) else Color3.fromRGB(255, 255, 255)
	end
	local track = frame:FindFirstChild("Track")
	local fill = track and track:FindFirstChild("Fill")
	if fill and fill:IsA("Frame") then
		fill.Size = UDim2.fromScale(math.clamp(progress or 0, 0, 1), 1)
		fill.BackgroundColor3 = if mode == "ready" then Color3.fromRGB(90, 220, 110) else Color3.fromRGB(255, 170, 60)
	end
end

function Visuals.SetModelCFrame(model: Model, cf: CFrame)
	if model.PrimaryPart then
		model:PivotTo(cf)
	end
end

return Visuals

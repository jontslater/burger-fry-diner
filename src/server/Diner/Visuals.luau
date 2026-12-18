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

function Visuals.BurgerModel(perfect: boolean): Model
	local model = Instance.new("Model")
	model.Name = if perfect then "PerfectBurger" else "Burger"

	local bunBottom = Visuals.Part({
		Name = "BunBottom",
		Size = Vector3.new(1.3, 0.28, 1.3),
		Color = Color3.fromRGB(232, 176, 92),
		Parent = model,
		CanCollide = false,
	})
	local patty = Visuals.Part({
		Name = "Patty",
		Size = Vector3.new(1.2, 0.22, 1.2),
		Color = Color3.fromRGB(92, 52, 32),
		CFrame = bunBottom.CFrame * CFrame.new(0, 0.24, 0),
		Parent = model,
		CanCollide = false,
	})
	local lettuce = Visuals.Part({
		Name = "Lettuce",
		Size = Vector3.new(1.35, 0.12, 1.35),
		Color = Color3.fromRGB(92, 186, 78),
		CFrame = patty.CFrame * CFrame.new(0, 0.18, 0),
		Parent = model,
		CanCollide = false,
	})
	local bunTop = Visuals.Part({
		Name = "BunTop",
		Size = Vector3.new(1.3, 0.38, 1.3),
		Color = Color3.fromRGB(240, 188, 104),
		CFrame = lettuce.CFrame * CFrame.new(0, 0.24, 0),
		Parent = model,
		CanCollide = false,
	})
	if perfect then
		local sparkle = Visuals.Part({
			Name = "Sparkle",
			Size = Vector3.new(0.25, 0.25, 0.25),
			Color = Color3.fromRGB(255, 230, 90),
			Material = Enum.Material.Neon,
			CFrame = bunTop.CFrame * CFrame.new(0.4, 0.3, 0),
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
	for i = 1, 4 do
		Visuals.Part({
			Name = "Fry" .. i,
			Size = Vector3.new(0.12, 0.8, 0.12),
			Color = if perfect then Color3.fromRGB(255, 220, 80) else Color3.fromRGB(242, 196, 74),
			Material = if perfect then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			CFrame = carton.CFrame * CFrame.new(-0.28 + (i - 1) * 0.18, 0.55, 0),
			Parent = model,
			CanCollide = false,
		})
	end
	model.PrimaryPart = carton
	return model
end

function Visuals.SetModelCFrame(model: Model, cf: CFrame)
	if model.PrimaryPart then
		model:PivotTo(cf)
	end
end

return Visuals

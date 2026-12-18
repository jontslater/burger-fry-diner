-- Procedurally builds the plaza, lighting, and 6 diner plots on any blank Baseplate.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PlotBuilder = require(script.Parent.PlotBuilder)
local Visuals = require(script.Parent.Visuals)
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local WorldBuilder = {}

local PLOT_RADIUS = 82

local function paintBaseplate()
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Color = Color3.fromRGB(118, 188, 104)
		baseplate.Material = Enum.Material.Grass
		baseplate.Size = Vector3.new(512, 16, 512)
		baseplate.Position = Vector3.new(0, -8, 0)
	else
		Visuals.Part({
			Name = "Grass",
			Size = Vector3.new(512, 16, 512),
			Color = Color3.fromRGB(118, 188, 104),
			Material = Enum.Material.Grass,
			CFrame = CFrame.new(0, -8, 0),
			Parent = Workspace,
		})
	end

	local spawn = Workspace:FindFirstChild("SpawnLocation")
	if spawn then
		spawn:Destroy()
	end
end

local function applyLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(150, 156, 170)
	Lighting.OutdoorAmbient = Color3.fromRGB(168, 176, 190)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 236, 210)
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)

	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.28
		atmosphere.Offset = 0.1
		atmosphere.Color = Color3.fromRGB(199, 222, 255)
		atmosphere.Decay = Color3.fromRGB(255, 214, 170)
		atmosphere.Parent = Lighting
	end
end

local function buildPlaza(parent: Folder)
	Visuals.Part({
		Name = "Plaza",
		Size = Vector3.new(42, 0.6, 42),
		Color = Color3.fromRGB(255, 214, 170),
		Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(0, 0.3, 0),
		Parent = parent,
	})
	Visuals.Part({
		Name = "PlazaRing",
		Size = Vector3.new(46, 0.3, 46),
		Color = Color3.fromRGB(255, 132, 92),
		CFrame = CFrame.new(0, 0.1, 0),
		Parent = parent,
	})

	local bun = Visuals.Part({
		Name = "PlazaBurgerBun",
		Size = Vector3.new(8, 2.2, 8),
		Color = Color3.fromRGB(240, 188, 104),
		CFrame = CFrame.new(0, 2.2, 0),
		Parent = parent,
	})
	bun.Shape = Enum.PartType.Cylinder
	bun.CFrame = CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90))

	Visuals.Part({
		Name = "PlazaPatty",
		Size = Vector3.new(7.2, 1.1, 7.2),
		Color = Color3.fromRGB(96, 54, 34),
		CFrame = CFrame.new(0, 3.6, 0),
		Parent = parent,
	})
	Visuals.Part({
		Name = "PlazaLettuce",
		Size = Vector3.new(7.6, 0.4, 7.6),
		Color = Color3.fromRGB(92, 186, 78),
		CFrame = CFrame.new(0, 4.3, 0),
		Parent = parent,
	})
	local top = Visuals.Part({
		Name = "PlazaBunTop",
		Size = Vector3.new(8, 2.4, 8),
		Color = Color3.fromRGB(232, 176, 92),
		CFrame = CFrame.new(0, 5.6, 0),
		Parent = parent,
	})
	top.Shape = Enum.PartType.Ball

	local title = Visuals.Part({
		Name = "StudioSign",
		Size = Vector3.new(18, 3, 0.6),
		Color = Color3.fromRGB(214, 72, 72),
		Material = Enum.Material.Neon,
		CFrame = CFrame.new(0, 10, 0),
		Parent = parent,
		CanCollide = false,
	})
	Visuals.Billboard(title, "Burger & Fry Diner", Vector2.new(280, 48), Color3.fromRGB(255, 255, 255))

	for i = 1, 6 do
		local angle = (i - 1) * math.pi / 3
		local x = math.cos(angle) * 28
		local z = math.sin(angle) * 28
		Visuals.Part({
			Name = "Planter" .. i,
			Size = Vector3.new(3, 1.4, 3),
			Color = Color3.fromRGB(176, 122, 64),
			CFrame = CFrame.new(x, 1, z),
			Parent = parent,
		})
		Visuals.Part({
			Name = "Bush" .. i,
			Size = Vector3.new(2.4, 2.2, 2.4),
			Color = Color3.fromRGB(72, 168, 92),
			CFrame = CFrame.new(x, 2.6, z),
			Parent = parent,
		})
	end
end

function WorldBuilder.Build(): Folder
	paintBaseplate()
	applyLighting()

	local existing = Workspace:FindFirstChild("DinerWorld")
	if existing then
		existing:Destroy()
	end

	local world = Instance.new("Folder")
	world.Name = "DinerWorld"
	world.Parent = Workspace

	buildPlaza(world)

	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = world

	for i = 1, DinerConfig.MaxPlots do
		local angle = (i - 1) * (math.pi * 2 / DinerConfig.MaxPlots) - math.pi / 2
		local position = Vector3.new(math.cos(angle) * PLOT_RADIUS, 0, math.sin(angle) * PLOT_RADIUS)
		local origin = CFrame.lookAt(position, Vector3.new(0, 0, 0))
		local plot = PlotBuilder.Build(i, origin, DinerConfig.PlotColors[i])
		plot.Parent = plots

		-- Path from plaza to plot
		local pathPos = position.Unit * 52
		Visuals.Part({
			Name = "Path" .. i,
			Size = Vector3.new(8, 0.25, 28),
			Color = Color3.fromRGB(232, 214, 186),
			CFrame = CFrame.lookAt(Vector3.new(pathPos.X, 0.2, pathPos.Z), Vector3.new(0, 0.2, 0)),
			Parent = world,
			CanCollide = false,
		})
	end

	local lobbySpawn = Instance.new("SpawnLocation")
	lobbySpawn.Name = "PlazaSpawn"
	lobbySpawn.Anchored = true
	lobbySpawn.Duration = 0
	lobbySpawn.Size = Vector3.new(8, 1, 8)
	lobbySpawn.CFrame = CFrame.new(0, 1.1, 0)
	lobbySpawn.Transparency = 1
	lobbySpawn.CanCollide = false
	lobbySpawn.Parent = world

	return world
end

function WorldBuilder.GetPlot(plotId: number): Model?
	local world = Workspace:FindFirstChild("DinerWorld")
	if not world then
		return nil
	end
	local plots = world:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	local plot = plots:FindFirstChild("Plot_" .. plotId)
	if plot and plot:IsA("Model") then
		return plot
	end
	return nil
end

return WorldBuilder

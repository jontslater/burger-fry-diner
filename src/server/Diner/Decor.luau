-- Lightweight visual polish built only from basic Roblox parts
-- (blocks, cylinders, balls, wedges). No meshes.
local Visuals = require(script.Parent.Visuals)

local Decor = {}

local function deco(props: { [string]: any }): Part
	local p = Visuals.Part(props)
	p.CanCollide = false
	p.CanQuery = false
	return p
end

-- Cylinder standing upright (axis along Y). props.CFrame is the desired pose.
local function uprightCylinder(props: { [string]: any }): Part
	local p = deco(props)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = (props.CFrame or CFrame.new()) * CFrame.Angles(0, 0, math.rad(90))
	return p
end

-- Cylinder lying along Z (front-to-back), e.g. knobs facing the player.
local function knob(props: { [string]: any }): Part
	local p = deco(props)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = (props.CFrame or CFrame.new()) * CFrame.Angles(0, math.rad(90), 0)
	return p
end

local function ball(props: { [string]: any }): Part
	local p = deco(props)
	p.Shape = Enum.PartType.Ball
	return p
end

local WOOD_DARK = Color3.fromRGB(120, 78, 42)
local WOOD_LIGHT = Color3.fromRGB(206, 154, 92)
local STEEL = Color3.fromRGB(150, 154, 162)
local DARK = Color3.fromRGB(42, 44, 50)

function Decor.Crate(plot: Model, crate: BasePart)
	local c = crate.CFrame
	local sx, sy, sz = crate.Size.X, crate.Size.Y, crate.Size.Z
	-- Corner posts
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			deco({
				Name = "CratePost",
				Size = Vector3.new(0.3, sy + 0.1, 0.3),
				Color = WOOD_DARK,
				Material = Enum.Material.Wood,
				CFrame = c * CFrame.new(dx * (sx / 2 - 0.12), 0, dz * (sz / 2 - 0.12)),
				Parent = plot,
			})
		end
	end
	-- Horizontal plank seams on front and back, plus a top rim
	for _, dz in { -1, 1 } do
		for _, dy in { -0.5, 0.5 } do
			deco({
				Name = "CratePlank",
				Size = Vector3.new(sx - 0.4, 0.1, 0.06),
				Color = WOOD_DARK,
				Material = Enum.Material.Wood,
				CFrame = c * CFrame.new(0, dy, dz * (sz / 2 + 0.02)),
				Parent = plot,
			})
		end
	end
	deco({
		Name = "CrateRim",
		Size = Vector3.new(sx + 0.2, 0.22, sz + 0.2),
		Color = WOOD_LIGHT,
		Material = Enum.Material.Wood,
		CFrame = c * CFrame.new(0, sy / 2 + 0.05, 0),
		Parent = plot,
	})
	-- Diagonal brace on the front face (two thin wedges' worth of rotated planks)
	for _, sign in { -1, 1 } do
		deco({
			Name = "CrateBrace",
			Size = Vector3.new(2.6, 0.18, 0.06),
			Color = WOOD_DARK,
			Material = Enum.Material.Wood,
			CFrame = c * CFrame.new(sign * 1.3, 0, -(sz / 2 + 0.03)) * CFrame.Angles(0, 0, math.rad(sign * 24)),
			Parent = plot,
		})
	end
end

-- Open bin sitting on top of the crate. Returns the bin base part (holds the prompt).
function Decor.SupplyBin(plot: Model, crate: BasePart, name: string, offsetX: number, label: string, accent: Color3): BasePart
	local base = crate.CFrame * CFrame.new(offsetX, crate.Size.Y / 2 + 0.16 + 0.15, 0)
	local bin = Visuals.Part({
		Name = name,
		Size = Vector3.new(2.2, 0.3, 2.2),
		Color = WOOD_DARK,
		Material = Enum.Material.Wood,
		CFrame = base,
		Parent = plot,
	})
	bin.CanCollide = false
	local wallH = 0.7
	for _, d in { { 0, 1 }, { 0, -1 } } do
		deco({
			Name = name .. "Wall",
			Size = Vector3.new(2.2, wallH, 0.14),
			Color = WOOD_LIGHT,
			Material = Enum.Material.Wood,
			CFrame = base * CFrame.new(0, wallH / 2, d[2] * 1.03),
			Parent = plot,
		})
	end
	for _, dx in { -1, 1 } do
		deco({
			Name = name .. "Wall",
			Size = Vector3.new(0.14, wallH, 2.2),
			Color = WOOD_LIGHT,
			Material = Enum.Material.Wood,
			CFrame = base * CFrame.new(dx * 1.03, wallH / 2, 0),
			Parent = plot,
		})
	end
	-- Colored label plate on the front wall
	local plate = deco({
		Name = name .. "Plate",
		Size = Vector3.new(1.7, 0.46, 0.08),
		Color = accent,
		Material = Enum.Material.SmoothPlastic,
		CFrame = base * CFrame.new(0, wallH / 2, -1.15),
		Parent = plot,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BinLabel"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.Parent = plate
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(40, 30, 24)
	text.Text = label
	text.Parent = gui
	return bin
end

function Decor.Grill(plot: Model, grill: BasePart)
	local c = grill.CFrame
	local sx, sy, sz = grill.Size.X, grill.Size.Y, grill.Size.Z
	-- Rounded corner columns
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			uprightCylinder({
				Name = "GrillCorner",
				Size = Vector3.new(sy, 0.5, 0.5),
				Color = STEEL,
				Material = Enum.Material.Metal,
				CFrame = c * CFrame.new(dx * (sx / 2 - 0.05), 0, dz * (sz / 2 - 0.05)),
				Parent = plot,
			})
		end
	end
	-- Top rim around the cook surface
	deco({
		Name = "GrillRim",
		Size = Vector3.new(sx + 0.3, 0.18, sz + 0.3),
		Color = STEEL,
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(0, sy / 2 + 0.02, 0),
		Parent = plot,
	})
	-- Grill bars over the glowing surface
	for i = 1, 6 do
		deco({
			Name = "GrillBar",
			Size = Vector3.new(0.12, 0.1, sz - 0.7),
			Color = DARK,
			Material = Enum.Material.Metal,
			CFrame = c * CFrame.new(-sx / 2 + 0.55 + (i - 1) * ((sx - 1.1) / 5), sy / 2 + 0.16, 0),
			Parent = plot,
		})
	end
	-- Front panel with two round knobs
	deco({
		Name = "GrillPanel",
		Size = Vector3.new(sx - 0.8, 0.7, 0.1),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		CFrame = c * CFrame.new(0, -0.3, -(sz / 2 + 0.05)),
		Parent = plot,
	})
	for _, dx in { -1.1, 1.1 } do
		knob({
			Name = "GrillKnob",
			Size = Vector3.new(0.18, 0.42, 0.42),
			Color = Color3.fromRGB(220, 64, 64),
			Material = Enum.Material.SmoothPlastic,
			CFrame = c * CFrame.new(dx, -0.3, -(sz / 2 + 0.18)),
			Parent = plot,
		})
	end
	-- Short feet
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			uprightCylinder({
				Name = "GrillFoot",
				Size = Vector3.new(0.3, 0.4, 0.4),
				Color = DARK,
				Material = Enum.Material.Metal,
				CFrame = c * CFrame.new(dx * (sx / 2 - 0.4), -(sy / 2 + 0.1), dz * (sz / 2 - 0.4)),
				Parent = plot,
			})
		end
	end
end

function Decor.Fryer(plot: Model, fryer: BasePart)
	local c = fryer.CFrame
	local sx, sy, sz = fryer.Size.X, fryer.Size.Y, fryer.Size.Z
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			uprightCylinder({
				Name = "FryerCorner",
				Size = Vector3.new(sy, 0.46, 0.46),
				Color = Color3.fromRGB(226, 228, 234),
				Material = Enum.Material.Metal,
				CFrame = c * CFrame.new(dx * (sx / 2 - 0.05), 0, dz * (sz / 2 - 0.05)),
				Parent = plot,
			})
		end
	end
	-- Rim around the oil vat
	deco({
		Name = "FryerRim",
		Size = Vector3.new(sx + 0.25, 0.2, sz + 0.25),
		Color = Color3.fromRGB(226, 228, 234),
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(0, sy / 2 + 0.02, 0),
		Parent = plot,
	})
	-- Basket handles rising from the back
	for _, dx in { -1.1, 1.1 } do
		deco({
			Name = "BasketHandle",
			Size = Vector3.new(0.12, 1.3, 0.12),
			Color = DARK,
			Material = Enum.Material.Metal,
			CFrame = c * CFrame.new(dx, sy / 2 + 0.6, sz / 2 - 0.35) * CFrame.Angles(math.rad(-18), 0, 0),
			Parent = plot,
		})
		ball({
			Name = "BasketGrip",
			Size = Vector3.new(0.3, 0.3, 0.3),
			Color = Color3.fromRGB(40, 40, 44),
			Material = Enum.Material.SmoothPlastic,
			CFrame = c * CFrame.new(dx, sy / 2 + 1.25, sz / 2 - 0.15),
			Parent = plot,
		})
	end
	-- Front control strip with a dial and indicator light
	deco({
		Name = "FryerPanel",
		Size = Vector3.new(sx - 0.8, 0.6, 0.1),
		Color = DARK,
		CFrame = c * CFrame.new(0, -0.4, -(sz / 2 + 0.05)),
		Parent = plot,
	})
	knob({
		Name = "FryerDial",
		Size = Vector3.new(0.16, 0.4, 0.4),
		Color = Color3.fromRGB(240, 240, 244),
		CFrame = c * CFrame.new(-0.7, -0.4, -(sz / 2 + 0.17)),
		Parent = plot,
	})
	ball({
		Name = "FryerLight",
		Size = Vector3.new(0.22, 0.22, 0.22),
		Color = Color3.fromRGB(90, 230, 110),
		Material = Enum.Material.Neon,
		CFrame = c * CFrame.new(0.7, -0.4, -(sz / 2 + 0.14)),
		Parent = plot,
	})
end


-- Prep Station dressing: cutting board, knife, and always-stocked ingredient
-- trays (buns, cheese, lettuce, tomato). Returns the cutting board part.
function Decor.PrepStation(plot: Model, station: BasePart): BasePart
	local c = station.CFrame
	local sx, sy, sz = station.Size.X, station.Size.Y, station.Size.Z
	local top = sy / 2
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			uprightCylinder({
				Name = "PrepCorner",
				Size = Vector3.new(sy, 0.4, 0.4),
				Color = STEEL,
				Material = Enum.Material.Metal,
				CFrame = c * CFrame.new(dx * (sx / 2 - 0.05), 0, dz * (sz / 2 - 0.05)),
				Parent = plot,
			})
		end
	end
	-- Stainless steel top
	deco({
		Name = "PrepTop",
		Size = Vector3.new(sx + 0.2, 0.14, sz + 0.2),
		Color = Color3.fromRGB(206, 210, 218),
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(0, top + 0.05, 0),
		Parent = plot,
	})
	-- Front cabinet panel with a handle
	deco({
		Name = "PrepPanel",
		Size = Vector3.new(sx - 0.8, sy - 0.9, 0.08),
		Color = Color3.fromRGB(226, 228, 234),
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(0, -0.15, -(sz / 2 + 0.04)),
		Parent = plot,
	})
	deco({
		Name = "PrepHandle",
		Size = Vector3.new(1.6, 0.12, 0.12),
		Color = DARK,
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(0, 0.35, -(sz / 2 + 0.14)),
		Parent = plot,
	})

	local board = Visuals.Part({
		Name = "CuttingBoard",
		Size = Vector3.new(0.16, 2.6, 2.0),
		Color = Color3.fromRGB(226, 188, 128),
		Material = Enum.Material.Wood,
		CFrame = c * CFrame.new(0, top + 0.12 + 0.08, -0.1) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = plot,
	})
	board.Shape = Enum.PartType.Cylinder
	board.CanCollide = false

	-- Small knife resting beside the board
	deco({
		Name = "KnifeBlade",
		Size = Vector3.new(0.12, 0.04, 1.1),
		Color = Color3.fromRGB(220, 224, 230),
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(1.75, top + 0.15, -0.55),
		Parent = plot,
	})
	deco({
		Name = "KnifeHandle",
		Size = Vector3.new(0.16, 0.12, 0.5),
		Color = DARK,
		CFrame = c * CFrame.new(1.75, top + 0.16, 0.25),
		Parent = plot,
	})

	-- Ingredient trays along the back edge: buns, cheese, lettuce, tomato.
	local trays = {
		{ "Buns", Color3.fromRGB(232, 176, 92) },
		{ "Cheese", Color3.fromRGB(255, 196, 48) },
		{ "Lettuce", Color3.fromRGB(92, 186, 78) },
		{ "Tomato", Color3.fromRGB(222, 64, 58) },
	}
	for i, tray in trays do
		local x = -2.25 + (i - 1) * 1.5
		local trayBase = c * CFrame.new(x, top + 0.12 + 0.1, sz / 2 - 0.55)
		deco({
			Name = "Tray" .. tray[1],
			Size = Vector3.new(1.3, 0.2, 0.95),
			Color = STEEL,
			Material = Enum.Material.Metal,
			CFrame = trayBase,
			Parent = plot,
		})
		for k = 1, 2 do
			local item = uprightCylinder({
				Name = "Tray" .. tray[1] .. "Item",
				Size = Vector3.new(if tray[1] == "Cheese" then 0.08 else 0.26, 0.8, 0.8),
				Color = tray[2],
				CFrame = trayBase * CFrame.new(0, 0.1 + (k - 0.5) * (if tray[1] == "Cheese" then 0.08 else 0.26), 0),
				Parent = plot,
			})
			if tray[1] == "Cheese" then
				item.Shape = Enum.PartType.Block
				item.Size = Vector3.new(0.8, 0.07, 0.8)
				item.CFrame = trayBase * CFrame.new(0, 0.1 + (k - 0.5) * 0.07, 0)
			end
		end
	end
	return board
end

-- Round plate on the serving counter. offset is relative to the counter center.
function Decor.Plate(plot: Model, counter: BasePart, name: string, offsetX: number): BasePart
	local top = counter.Size.Y / 2
	local plate = uprightCylinder({
		Name = name,
		Size = Vector3.new(0.12, 1.9, 1.9),
		Color = Color3.fromRGB(250, 250, 252),
		Material = Enum.Material.SmoothPlastic,
		CFrame = counter.CFrame * CFrame.new(offsetX, top + 0.06, 0),
		Parent = plot,
	})
	plate.Parent = plot
	uprightCylinder({
		Name = name .. "Rim",
		Size = Vector3.new(0.06, 2.1, 2.1),
		Color = Color3.fromRGB(214, 222, 236),
		Material = Enum.Material.SmoothPlastic,
		CFrame = counter.CFrame * CFrame.new(offsetX, top + 0.03, 0),
		Parent = plot,
	}).Parent = plot
	return plate
end

-- Trash can: rounded metal bin with a lid, side handles, and a "TRASH" label.
function Decor.TrashCan(plot: Model, can: BasePart)
	local c = can.CFrame
	local top = can.Size.Y / 2
	uprightCylinder({
		Name = "TrashLid",
		Size = Vector3.new(0.25, 2.5, 2.5),
		Color = DARK,
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(0, top + 0.12, 0),
		Parent = plot,
	})
	uprightCylinder({
		Name = "TrashLidHandle",
		Size = Vector3.new(0.3, 0.6, 0.6),
		Color = STEEL,
		Material = Enum.Material.Metal,
		CFrame = c * CFrame.new(0, top + 0.38, 0),
		Parent = plot,
	})
	for _, y in { -0.6, 0.6 } do
		uprightCylinder({
			Name = "TrashBand",
			Size = Vector3.new(0.16, 2.25, 2.25),
			Color = STEEL,
			Material = Enum.Material.Metal,
			CFrame = c * CFrame.new(0, y, 0),
			Parent = plot,
		})
	end
	for _, dx in { -1.15, 1.15 } do
		deco({
			Name = "TrashHandle",
			Size = Vector3.new(0.25, 0.3, 0.8),
			Color = DARK,
			CFrame = c * CFrame.new(dx, 0.5, 0),
			Parent = plot,
		})
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "TrashLabel"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = can
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.4)
	label.Position = UDim2.fromScale(0, 0.3)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(235, 240, 235)
	label.Text = "TRASH"
	label.Parent = gui
end

-- Side Drop-Off Counter: six tray pads (3 x 2) on the counter top.
function Decor.DropoffPads(plot: Model, counter: BasePart)
	local top = counter.Size.Y / 2
	for row = 0, 1 do
		for col = 0, 2 do
			deco({
				Name = "DropoffPad" .. (row * 3 + col + 1),
				Size = Vector3.new(1.7, 0.1, 1.3),
				Color = Color3.fromRGB(250, 250, 252),
				Material = Enum.Material.SmoothPlastic,
				CFrame = counter.CFrame * CFrame.new((col - 1) * 2.0, top + 0.05, (row - 0.5) * 1.5),
				Parent = plot,
			})
		end
	end
end

return Decor

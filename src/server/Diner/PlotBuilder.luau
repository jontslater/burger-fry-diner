-- Builds one stylized diner plot in local space, facing the plaza.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Visuals = require(script.Parent.Visuals)
local Decor = require(script.Parent.Decor)
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local PlotBuilder = {}

local function cf(origin: CFrame, x: number, y: number, z: number): CFrame
	return origin * CFrame.new(x, y, z)
end

local function hideDriveThru(folder: Folder, hidden: boolean)
	for _, inst in folder:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Transparency = if hidden then 1 else (inst:GetAttribute("ShownTransparency") or 0)
			inst.CanCollide = if hidden then false else (inst:GetAttribute("ShownCollide") ~= false)
		elseif inst:IsA("ProximityPrompt") then
			inst.Enabled = not hidden
		elseif inst:IsA("BillboardGui") then
			inst.Enabled = not hidden
		end
	end
end

function PlotBuilder.SetDriveThruVisible(plot: Model, visible: boolean)
	local drive = plot:FindFirstChild("DriveThru")
	if drive and drive:IsA("Folder") then
		hideDriveThru(drive, not visible)
	end
	plot:SetAttribute("DriveThruVisible", visible)
end

function PlotBuilder.SetDecorLevel(plot: Model, level: number)
	local decor = plot:FindFirstChild("DecorBoost")
	if not decor then
		return
	end
	for _, inst in decor:GetChildren() do
		if inst:IsA("BasePart") then
			local needed = inst:GetAttribute("DecorLevel") or 1
			inst.Transparency = if level >= needed then 0 else 1
			inst.CanCollide = level >= needed
		end
	end
end

function PlotBuilder.SetOwnerLabel(plot: Model, text: string, vip: boolean?)
	local sign = plot:FindFirstChild("SignLabel", true)
	if sign and sign:IsA("TextLabel") then
		sign.Text = text
		sign.TextColor3 = if vip then Color3.fromRGB(255, 220, 90) else Color3.fromRGB(255, 255, 255)
	end
end

PlotBuilder.PlateOffsets = { -4.8, -1.6, 1.6, 4.8 }
PlotBuilder.PlateCount = 4

function PlotBuilder.RefreshStock(plot: Model, stock: { [string]: number })
	local folder = plot:FindFirstChild("StockVisuals")
	if not folder then
		return
	end
	folder:ClearAllChildren()
	local counter = plot:FindFirstChild("ServingCounter", true)
	if not (counter and counter:IsA("BasePart")) then
		return
	end

	local items = {}
	for _ = 1, stock.PerfectBurger or 0 do
		table.insert(items, "PerfectBurger")
	end
	for _ = 1, stock.Burger or 0 do
		table.insert(items, "Burger")
	end
	for _ = 1, stock.PerfectFries or 0 do
		table.insert(items, "PerfectFries")
	end
	for _ = 1, stock.Fries or 0 do
		table.insert(items, "Fries")
	end

	-- One meal per plate first; Bigger Counter capacity beyond 4 plates stacks
	-- extra meals on top of the plated ones.
	local offsets = PlotBuilder.PlateOffsets
	local plateTop = counter.Size.Y / 2 + 0.12
	for index, itemId in items do
		local plateIndex = (index - 1) % #offsets + 1
		local layer = math.floor((index - 1) / #offsets)
		local model = if string.find(itemId, "Fries")
			then Visuals.FriesModel(itemId == "PerfectFries")
			else Visuals.BurgerModel(itemId == "PerfectBurger")
		model.Parent = folder
		local lift = if string.find(itemId, "Fries") then 0.45 else 0.4
		Visuals.SetModelCFrame(
			model,
			counter.CFrame * CFrame.new(offsets[plateIndex], plateTop + lift + layer * 0.9, 0)
		)
	end
end

function PlotBuilder.Build(plotId: number, origin: CFrame, accent: Color3): Model
	local plot = Instance.new("Model")
	plot.Name = "Plot_" .. plotId
	plot:SetAttribute("PlotId", plotId)
	plot:SetAttribute("OwnerUserId", 0)

	local pad = Visuals.Part({
		Name = "Pad",
		Size = Vector3.new(52, 1, 60),
		Color = Color3.fromRGB(245, 232, 210),
		CFrame = cf(origin, 0, 0.5, 0),
		Parent = plot,
	})
	plot.PrimaryPart = pad

	Visuals.Part({
		Name = "PadTrim",
		Size = Vector3.new(53.2, 0.4, 61.2),
		Color = accent,
		CFrame = cf(origin, 0, 0.15, 0),
		Parent = plot,
	})

	-- Diner shell sits toward +Z; plaza is -Z.
	Visuals.Part({
		Name = "Floor",
		Size = Vector3.new(30, 0.4, 22),
		Color = Color3.fromRGB(255, 244, 230),
		CFrame = cf(origin, 0, 1.2, 8),
		Parent = plot,
	})
	Visuals.Part({
		Name = "BackWall",
		Size = Vector3.new(30, 10, 1),
		Color = Color3.fromRGB(255, 250, 242),
		CFrame = cf(origin, 0, 6.2, 18.5),
		Parent = plot,
	})
	Visuals.Part({
		Name = "LeftWall",
		Size = Vector3.new(1, 10, 22),
		Color = accent,
		CFrame = cf(origin, -14.5, 6.2, 8),
		Parent = plot,
	})
	Visuals.Part({
		Name = "RightWall",
		Size = Vector3.new(1, 10, 22),
		Color = accent,
		CFrame = cf(origin, 14.5, 6.2, 8),
		Parent = plot,
	})
	Visuals.Part({
		Name = "Roof",
		Size = Vector3.new(32, 1, 24),
		Color = Color3.fromRGB(214, 72, 72),
		CFrame = cf(origin, 0, 11.4, 8),
		Parent = plot,
	})
	Visuals.Part({
		Name = "Awning",
		Size = Vector3.new(30, 0.4, 4),
		Color = Color3.fromRGB(255, 214, 90),
		CFrame = cf(origin, 0, 9.4, -4.2),
		Parent = plot,
	})

	local sign = Visuals.Part({
		Name = "NeonSign",
		Size = Vector3.new(16, 2.4, 0.4),
		Color = accent,
		Material = Enum.Material.Neon,
		CFrame = cf(origin, 0, 13.2, -3.4),
		Parent = plot,
	})
	local signGui = Instance.new("BillboardGui")
	signGui.Name = "SignGui"
	signGui.Size = UDim2.fromOffset(260, 50)
	signGui.StudsOffset = Vector3.new(0, 0, 0)
	signGui.AlwaysOnTop = true
	signGui.Parent = sign
	local signLabel = Instance.new("TextLabel")
	signLabel.Name = "SignLabel"
	signLabel.BackgroundTransparency = 1
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.Font = Enum.Font.FredokaOne
	signLabel.TextScaled = true
	signLabel.TextColor3 = Color3.new(1, 1, 1)
	signLabel.TextStrokeTransparency = 0.3
	signLabel.Text = "Open Diner"
	signLabel.Parent = signGui

	local crate = Visuals.Part({
		Name = "SupplyCrate",
		Size = Vector3.new(5.2, 3, 3),
		Color = Color3.fromRGB(176, 122, 64),
		Material = Enum.Material.Wood,
		CFrame = cf(origin, -9.6, 2.7, 12),
		Parent = plot,
	})
	Visuals.Billboard(crate, "Supply Crate", Vector2.new(160, 32), Color3.fromRGB(255, 236, 180))
	Decor.Crate(plot, crate)

	-- Two open bins on top of the crate, one per ingredient. Each bin has its own
	-- prompt on its own key (E = patty, F = potato) and AlwaysShow exclusivity, so
	-- both are always visible and either can be bought reliably.
	local pattyBin = Decor.SupplyBin(plot, crate, "PattyBin", -1.3, "Raw Patties", Color3.fromRGB(214, 104, 104))
	local pattyPrompt = Visuals.Prompt(pattyBin, "BuyPatty", "Buy Patty ($" .. DinerConfig.Items.RawPatty.buyCost .. ")", "Patty Bin  [E]")
	pattyPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	pattyPrompt.KeyboardKeyCode = Enum.KeyCode.E
	for i = 1, 2 do
		local pattyModel = Visuals.PattyModel()
		pattyModel.Parent = pattyBin
		Visuals.SetModelCFrame(pattyModel, pattyBin.CFrame * CFrame.new(0, 0.45 + (i - 1) * 0.27, 0))
	end

	local potatoBin = Decor.SupplyBin(plot, crate, "PotatoBin", 1.3, "Potatoes", Color3.fromRGB(214, 170, 104))
	local potatoPrompt = Visuals.Prompt(potatoBin, "BuyPotato", "Buy Potato ($" .. DinerConfig.Items.RawPotato.buyCost .. ")", "Potato Bin  [F]")
	potatoPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	potatoPrompt.KeyboardKeyCode = Enum.KeyCode.F
	for i = 1, 3 do
		local potato = Visuals.PotatoModel()
		potato.Parent = potatoBin
		Visuals.SetModelCFrame(potato, potatoBin.CFrame * CFrame.new(-0.45 + (i - 1) * 0.45, 0.5, if i == 2 then 0.2 else -0.15))
	end

	local grill = Visuals.Part({
		Name = "Grill",
		Size = Vector3.new(5, 2.4, 3),
		Color = Color3.fromRGB(70, 74, 82),
		Material = Enum.Material.Metal,
		CFrame = cf(origin, -3.4, 2.4, 13),
		Parent = plot,
	})
	Visuals.Part({
		Name = "GrillGlow",
		Size = Vector3.new(4.2, 0.2, 2.2),
		Color = Color3.fromRGB(255, 120, 60),
		Material = Enum.Material.Neon,
		CFrame = cf(origin, -3.4, 3.7, 13),
		Parent = plot,
		CanCollide = false,
	})
	Decor.Grill(plot, grill)
	Visuals.Billboard(grill, "Burger Grill", Vector2.new(150, 32), Color3.fromRGB(255, 190, 140))
	Visuals.CookTimer(grill)
	Visuals.Prompt(grill, "CookBurger", "Cook Patty", "Grill")

	local fryer = Visuals.Part({
		Name = "Fryer",
		Size = Vector3.new(4.4, 2.6, 3),
		Color = Color3.fromRGB(196, 196, 204),
		Material = Enum.Material.Metal,
		CFrame = cf(origin, 4.5, 2.5, 13),
		Parent = plot,
	})
	Visuals.Part({
		Name = "Oil",
		Size = Vector3.new(3.4, 0.2, 2.1),
		Color = Color3.fromRGB(240, 196, 64),
		Material = Enum.Material.SmoothPlastic,
		CFrame = cf(origin, 4.5, 3.9, 13),
		Parent = plot,
		CanCollide = false,
	})
	Decor.Fryer(plot, fryer)
	Visuals.Billboard(fryer, "Fryer Station", Vector2.new(150, 32), Color3.fromRGB(255, 230, 140))
	Visuals.CookTimer(fryer)
	Visuals.Prompt(fryer, "CookFries", "Cook Fries", "Fryer")

	local readyFood = Instance.new("Folder")
	readyFood.Name = "ReadyFood"
	readyFood.Parent = plot

	-- Prep Station: between the back-wall stations and the Serving Counter.
	local prep = Visuals.Part({
		Name = "PrepStation",
		Size = Vector3.new(6.4, 2.4, 3),
		Color = Color3.fromRGB(120, 126, 138),
		Material = Enum.Material.Metal,
		CFrame = cf(origin, -3.4, 2.4, 6.2),
		Parent = plot,
	})
	Decor.PrepStation(plot, prep)
	Visuals.Billboard(prep, "Prep Station", Vector2.new(150, 32), Color3.fromRGB(255, 220, 170))
	Visuals.CookTimer(prep)
	Visuals.Prompt(prep, "PrepBurger", "Assemble Burger", "Prep Station")

	local counter = Visuals.Part({
		Name = "ServingCounter",
		Size = Vector3.new(14, 2.2, 2.4),
		Color = Color3.fromRGB(255, 236, 210),
		CFrame = cf(origin, 0, 2.3, -1.2),
		Parent = plot,
	})
	Visuals.Billboard(counter, "Serving Counter", Vector2.new(180, 32), Color3.fromRGB(255, 255, 255))
	-- Four round plates along the counter top. Meals are plated here.
	local plates = Instance.new("Folder")
	plates.Name = "Plates"
	plates.Parent = plot
	for i, x in PlotBuilder.PlateOffsets do
		Decor.Plate(plates, counter, "Plate" .. i, x)
	end

	-- Single prompt: meals placed on the plates are grabbed by waiting NPCs automatically.
	local stockPrompt = Visuals.Prompt(counter, "StockFood", "Place on Plate", "Serving Counter  [E]")
	stockPrompt.KeyboardKeyCode = Enum.KeyCode.E

	-- Side Drop-Off Counter: right kitchen wall area, beside the Prep Station and
	-- clear of the Serving Counter and Upgrade Board prompts.
	local dropoff = Visuals.Part({
		Name = "DropoffCounter",
		Size = Vector3.new(6.4, 2.2, 3.4),
		Color = Color3.fromRGB(150, 196, 214),
		Material = Enum.Material.SmoothPlastic,
		CFrame = cf(origin, 8.6, 2.3, 6.6),
		Parent = plot,
	})
	Decor.DropoffPads(plot, dropoff)
	Visuals.Billboard(dropoff, "Drop-Off Counter", Vector2.new(170, 32), Color3.fromRGB(210, 240, 255))
	local setDownPrompt = Visuals.Prompt(dropoff, "DropoffSetDown", "Set Down", "Drop-Off Counter  [E]")
	setDownPrompt.KeyboardKeyCode = Enum.KeyCode.E
	setDownPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	local pickUpPrompt = Visuals.Prompt(dropoff, "DropoffPickUp", "Pick Up", "Drop-Off Counter  [F]")
	pickUpPrompt.KeyboardKeyCode = Enum.KeyCode.F
	pickUpPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	pickUpPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	pickUpPrompt.UIOffset = Vector2.new(0, 70)
	pickUpPrompt.Enabled = false
	local dropoffVisuals = Instance.new("Folder")
	dropoffVisuals.Name = "DropoffVisuals"
	dropoffVisuals.Parent = plot

	-- Trash Can: back-left corner by the Supply Crate, out of the walkways.
	local trash = Visuals.Part({
		Name = "TrashCan",
		Size = Vector3.new(2.2, 2.6, 2.2),
		Color = Color3.fromRGB(78, 110, 88),
		Material = Enum.Material.Metal,
		CFrame = cf(origin, -12.4, 2.5, 15.6),
		Parent = plot,
	})
	Decor.TrashCan(plot, trash)
	Visuals.Billboard(trash, "Trash", Vector2.new(110, 30), Color3.fromRGB(220, 240, 220))
	local trashPrompt = Visuals.Prompt(trash, "TrashItem", "Trash Item", "Trash Can  [E]")
	trashPrompt.KeyboardKeyCode = Enum.KeyCode.E
	trashPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	local clearPrompt = Visuals.Prompt(trash, "ClearAll", "Clear All", "Trash Can  [F]")
	clearPrompt.KeyboardKeyCode = Enum.KeyCode.F
	clearPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	clearPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	clearPrompt.UIOffset = Vector2.new(0, 70)
	clearPrompt.Enabled = false

	local upgradeBoard = Visuals.Part({
		Name = "UpgradeBoard",
		Size = Vector3.new(3.2, 4, 0.4),
		Color = Color3.fromRGB(64, 132, 196),
		CFrame = cf(origin, 11, 3.4, 4),
		Parent = plot,
	})
	Visuals.Billboard(upgradeBoard, "Upgrades", Vector2.new(140, 30), Color3.fromRGB(180, 220, 255))
	Visuals.Prompt(upgradeBoard, "OpenUpgrades", "View Upgrades", "Upgrade Board")

	-- Dining tables on the plaza side.
	for i, x in { -8, 8 } do
		Visuals.Part({
			Name = "Table" .. i,
			Size = Vector3.new(4, 0.4, 4),
			Color = Color3.fromRGB(196, 132, 84),
			CFrame = cf(origin, x, 2.2, -12),
			Parent = plot,
		})
		Visuals.Part({
			Name = "TableLeg" .. i,
			Size = Vector3.new(0.5, 1.6, 0.5),
			Color = Color3.fromRGB(120, 78, 48),
			CFrame = cf(origin, x, 1.3, -12),
			Parent = plot,
		})
	end

	local drive = Instance.new("Folder")
	drive.Name = "DriveThru"
	drive.Parent = plot

	local window = Visuals.Part({
		Name = "DriveThruWindow",
		Size = Vector3.new(0.4, 3.2, 4),
		Color = Color3.fromRGB(120, 210, 230),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		CFrame = cf(origin, 14.7, 4.2, 2),
		Parent = drive,
	})
	window:SetAttribute("ShownTransparency", 0.25)
	window:SetAttribute("ShownCollide", false)
	Visuals.Billboard(window, "Drive-Thru", Vector2.new(140, 30), Color3.fromRGB(180, 240, 255))
	Visuals.Prompt(window, "ServeDriveThru", "Serve Car", "Drive-Thru Window")

	for i = 0, 5 do
		local lane = Visuals.Part({
			Name = "Lane" .. i,
			Size = Vector3.new(8, 0.2, 6),
			Color = Color3.fromRGB(70, 74, 82),
			CFrame = cf(origin, 22, 1.05, -16 + i * 6),
			Parent = drive,
			CanCollide = false,
		})
		lane:SetAttribute("ShownTransparency", 0)
		lane:SetAttribute("ShownCollide", false)
	end

	local decor = Instance.new("Folder")
	decor.Name = "DecorBoost"
	decor.Parent = plot
	for i = 1, 3 do
		local plant = Visuals.Part({
			Name = "Plant" .. i,
			Size = Vector3.new(1.4, 2.2, 1.4),
			Color = Color3.fromRGB(72, 168, 92),
			CFrame = cf(origin, -12 + i * 4, 2.3, -18),
			Parent = decor,
		})
		plant:SetAttribute("DecorLevel", i)
		plant.Transparency = 1
		plant.CanCollide = false
	end

	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = plot

	local function marker(name: string, x: number, z: number)
		local m = Visuals.Part({
			Name = name,
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CanCollide = false,
			CFrame = cf(origin, x, 3, z),
			Parent = markers,
			CastShadow = false,
		})
		return m
	end

	marker("PlayerSpawn", 0, -22)
	marker("CustomerSpawn", 0, -26)
	marker("CustomerWait", 0, -4.2)
	marker("CustomerExit", -10, -26)
	marker("DriveThruSpawn", 22, -22)
	marker("DriveThruStop", 22, 2)
	marker("DriveThruExit", 22, 22)
	marker("HelperSpot", 8, 6)

	local npcs = Instance.new("Folder")
	npcs.Name = "Npcs"
	npcs.Parent = plot

	local stockVisuals = Instance.new("Folder")
	stockVisuals.Name = "StockVisuals"
	stockVisuals.Parent = plot

	PlotBuilder.SetDriveThruVisible(plot, false)
	PlotBuilder.SetDecorLevel(plot, 0)

	return plot
end

function PlotBuilder.GetMarker(plot: Model, name: string): BasePart?
	local markers = plot:FindFirstChild("Markers")
	if not markers then
		return nil
	end
	local marker = markers:FindFirstChild(name)
	if marker and marker:IsA("BasePart") then
		return marker
	end
	return nil
end

function PlotBuilder.GetStation(plot: Model, name: string): BasePart?
	local found = plot:FindFirstChild(name, true)
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

return PlotBuilder

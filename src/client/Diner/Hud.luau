-- Code-built HUD: cash, tier, held items, upgrades drawer, shop drawer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Net"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Format"))
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))
local Monetization = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Monetization"))

local Hud = {}

local gui: ScreenGui
local cashLabel: TextLabel
local tierLabel: TextLabel
local heldLabel: TextLabel
local objectiveLabel: TextLabel
local upgradesDrawer: Frame
local shopDrawer: Frame
local upgradeList: Frame
local latestState = nil

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function button(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Text = text
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 10)
	return b
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.Font = Enum.Font.FredokaOne
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function heldText(inventory): string
	local parts = {}
	local order = { "RawPatty", "RawPotato", "CookedPatty", "PerfectPatty", "Burger", "PerfectBurger", "Fries", "PerfectFries" }
	for _, id in order do
		local count = inventory[id] or 0
		if count > 0 then
			local item = DinerConfig.Items[id]
			table.insert(parts, (item and item.name or id) .. " x" .. count)
		end
	end
	if #parts == 0 then
		return "Hands empty"
	end
	return table.concat(parts, "  ·  ")
end

local function clearChildren(frame: Frame)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function rebuildUpgrades(state)
	clearChildren(upgradeList)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = upgradeList

	local yOrder = 1
	for _, upgradeId in DinerConfig.UpgradeOrder do
		local def = DinerConfig.Upgrades[upgradeId]
		local level = (state.upgrades and state.upgrades[upgradeId]) or 0
		local cost = DinerConfig.UpgradeCost(upgradeId, level)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 72)
		row.BackgroundColor3 = Color3.fromRGB(42, 46, 60)
		row.LayoutOrder = yOrder
		row.Parent = upgradeList
		corner(row, 10)
		yOrder += 1

		label(row, def.name .. "  Lv " .. level .. "/" .. def.maxLevel, UDim2.new(0.62, 0, 0, 28), UDim2.fromOffset(10, 6))
		local desc = label(row, def.description, UDim2.new(0.62, 0, 0, 24), UDim2.fromOffset(10, 36))
		desc.TextColor3 = Color3.fromRGB(210, 214, 224)
		desc.Font = Enum.Font.Gotham

		local buy = button(
			row,
			if cost then Format.Cash(cost) else "MAX",
			UDim2.fromOffset(110, 44),
			UDim2.new(1, -122, 0.5, -22),
			if cost then Color3.fromRGB(72, 176, 104) else Color3.fromRGB(90, 94, 110)
		)
		if cost then
			buy.MouseButton1Click:Connect(function()
				Net.Event("BuyUpgrade"):FireServer(upgradeId)
			end)
		end
	end

	local tierRow = Instance.new("Frame")
	tierRow.Size = UDim2.new(1, -8, 0, 80)
	tierRow.BackgroundColor3 = Color3.fromRGB(72, 52, 40)
	tierRow.LayoutOrder = yOrder
	tierRow.Parent = upgradeList
	corner(tierRow, 10)
	label(tierRow, DinerConfig.TierUp.name, UDim2.new(0.62, 0, 0, 28), UDim2.fromOffset(10, 8))
	local tierDesc = label(tierRow, DinerConfig.TierUp.description, UDim2.new(0.62, 0, 0, 28), UDim2.fromOffset(10, 40))
	tierDesc.Font = Enum.Font.Gotham
	tierDesc.TextColor3 = Color3.fromRGB(230, 214, 190)
	local unlocked = (state.tier or 1) >= 2
	local tierBuy = button(
		tierRow,
		if unlocked then "OPEN" else Format.Cash(DinerConfig.TierUp.cost),
		UDim2.fromOffset(110, 44),
		UDim2.new(1, -122, 0.5, -22),
		if unlocked then Color3.fromRGB(90, 94, 110) else Color3.fromRGB(232, 148, 64)
	)
	if not unlocked then
		tierBuy.MouseButton1Click:Connect(function()
			Net.Event("BuyTier"):FireServer()
		end)
	end
end

local function rebuildShop()
	local list = shopDrawer:FindFirstChild("List")
	if not (list and list:IsA("Frame")) then
		return
	end
	clearChildren(list)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = list

	local function addRow(entry, isPass: boolean)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 70)
		row.BackgroundColor3 = Color3.fromRGB(42, 46, 60)
		row.Parent = list
		corner(row, 10)
		label(row, entry.name, UDim2.new(0.62, 0, 0, 26), UDim2.fromOffset(10, 8))
		local desc = label(row, entry.description, UDim2.new(0.62, 0, 0, 24), UDim2.fromOffset(10, 36))
		desc.Font = Enum.Font.Gotham
		desc.TextColor3 = Color3.fromRGB(210, 214, 224)
		local buy = button(row, if entry.id == 0 then "SOON" else "BUY", UDim2.fromOffset(110, 42), UDim2.new(1, -122, 0.5, -21), Color3.fromRGB(88, 140, 220))
		buy.MouseButton1Click:Connect(function()
			if isPass then
				Net.Event("PromptPass"):FireServer(entry.key)
			else
				Net.Event("PromptProduct"):FireServer(entry.key)
			end
		end)
	end

	for _, pass in Monetization.Passes do
		addRow(pass, true)
	end
	for _, product in Monetization.Products do
		addRow(product, false)
	end
end

function Hud.Mount(playerGui: PlayerGui)
	gui = Instance.new("ScreenGui")
	gui.Name = "DinerHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = playerGui

	local top = Instance.new("Frame")
	top.Name = "TopBar"
	top.Size = UDim2.new(1, 0, 0, 64)
	top.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	top.BackgroundTransparency = 0.12
	top.Parent = gui

	cashLabel = label(top, "$30", UDim2.fromOffset(160, 40), UDim2.fromOffset(18, 12))
	cashLabel.TextColor3 = Color3.fromRGB(140, 255, 160)
	tierLabel = label(top, "Tier 1", UDim2.fromOffset(120, 40), UDim2.fromOffset(180, 12))
	heldLabel = label(top, "Hands empty", UDim2.new(0.4, 0, 0, 40), UDim2.fromOffset(310, 12))
	heldLabel.Font = Enum.Font.Gotham

	local upgradesBtn = button(top, "Upgrades", UDim2.fromOffset(130, 42), UDim2.new(1, -280, 0, 11), Color3.fromRGB(72, 176, 104))
	local shopBtn = button(top, "Shop", UDim2.fromOffset(110, 42), UDim2.new(1, -140, 0, 11), Color3.fromRGB(88, 140, 220))

	objectiveLabel = Instance.new("TextLabel")
	objectiveLabel.Name = "Objective"
	objectiveLabel.AnchorPoint = Vector2.new(0.5, 0)
	objectiveLabel.Position = UDim2.new(0.5, 0, 0, 74)
	objectiveLabel.Size = UDim2.fromOffset(520, 36)
	objectiveLabel.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	objectiveLabel.BackgroundTransparency = 0.2
	objectiveLabel.Font = Enum.Font.FredokaOne
	objectiveLabel.TextScaled = true
	objectiveLabel.TextColor3 = Color3.fromRGB(255, 230, 140)
	objectiveLabel.Text = "Grab a raw patty from the Supply Crate"
	objectiveLabel.Parent = gui
	corner(objectiveLabel, 10)

	upgradesDrawer = Instance.new("Frame")
	upgradesDrawer.Name = "UpgradesDrawer"
	upgradesDrawer.AnchorPoint = Vector2.new(1, 0)
	upgradesDrawer.Position = UDim2.new(1, -16, 0, 80)
	upgradesDrawer.Size = UDim2.fromOffset(360, 460)
	upgradesDrawer.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	upgradesDrawer.Visible = false
	upgradesDrawer.Parent = gui
	corner(upgradesDrawer, 14)
	label(upgradesDrawer, "Upgrades", UDim2.new(1, -20, 0, 32), UDim2.fromOffset(14, 10))

	upgradeList = Instance.new("ScrollingFrame")
	upgradeList.Name = "List"
	upgradeList.BackgroundTransparency = 1
	upgradeList.Position = UDim2.fromOffset(10, 50)
	upgradeList.Size = UDim2.new(1, -20, 1, -60)
	upgradeList.CanvasSize = UDim2.fromOffset(0, 720)
	upgradeList.ScrollBarThickness = 6
	upgradeList.Parent = upgradesDrawer

	shopDrawer = Instance.new("Frame")
	shopDrawer.Name = "ShopDrawer"
	shopDrawer.AnchorPoint = Vector2.new(1, 0)
	shopDrawer.Position = UDim2.new(1, -16, 0, 80)
	shopDrawer.Size = UDim2.fromOffset(360, 460)
	shopDrawer.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	shopDrawer.Visible = false
	shopDrawer.Parent = gui
	corner(shopDrawer, 14)
	label(shopDrawer, "Shop", UDim2.new(1, -20, 0, 32), UDim2.fromOffset(14, 10))
	local shopNote = label(shopDrawer, "Optional. Never required to play.", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(14, 40))
	shopNote.Font = Enum.Font.Gotham
	shopNote.TextColor3 = Color3.fromRGB(190, 196, 210)

	local shopList = Instance.new("ScrollingFrame")
	shopList.Name = "List"
	shopList.BackgroundTransparency = 1
	shopList.Position = UDim2.fromOffset(10, 68)
	shopList.Size = UDim2.new(1, -20, 1, -78)
	shopList.CanvasSize = UDim2.fromOffset(0, 520)
	shopList.ScrollBarThickness = 6
	shopList.Parent = shopDrawer

	upgradesBtn.MouseButton1Click:Connect(function()
		upgradesDrawer.Visible = not upgradesDrawer.Visible
		shopDrawer.Visible = false
		if latestState then
			rebuildUpgrades(latestState)
		end
	end)
	shopBtn.MouseButton1Click:Connect(function()
		shopDrawer.Visible = not shopDrawer.Visible
		upgradesDrawer.Visible = false
		rebuildShop()
	end)

	return gui
end

function Hud.OpenUpgrades()
	upgradesDrawer.Visible = true
	shopDrawer.Visible = false
	if latestState then
		rebuildUpgrades(latestState)
	end
end

function Hud.ApplyState(state)
	latestState = state
	cashLabel.Text = Format.Cash(state.cash or 0)
	tierLabel.Text = "Tier " .. tostring(state.tier or 1)
	heldLabel.Text = heldText(state.inventory or {})
	local info = DinerConfig.Onboarding[state.onboardingStep or 1]
	objectiveLabel.Text = if info then info.text else "Keep serving!"
	if upgradesDrawer.Visible then
		rebuildUpgrades(state)
	end
end

function Hud.GetGui(): ScreenGui
	return gui
end

return Hud

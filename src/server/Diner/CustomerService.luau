-- NPC customers, drive-thru cars, payouts, and NPC auto-grab from the Serving Counter plates.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CurrencyService = require(script.Parent.Parent.Core.CurrencyService)
local InventoryService = require(script.Parent.Parent.Core.InventoryService)
local UpgradeService = require(script.Parent.Parent.Core.UpgradeService)
local MonetizationService = require(script.Parent.Parent.Core.MonetizationService)
local DataManager = require(script.Parent.Parent.Core.DataManager)
local AnalyticsService = require(script.Parent.Parent.Core.AnalyticsService)
local PlotService = require(script.Parent.PlotService)
local PlotBuilder = require(script.Parent.PlotBuilder)
local NpcFactory = require(script.Parent.NpcFactory)

local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Net"))

local CustomerService = {}

local runtime: { [number]: any } = {}
local onServed: ((Player) -> ())? = nil

function CustomerService.OnServed(callback: (Player) -> ())
	onServed = callback
end

local function stateFor(plotId: number)
	local state = runtime[plotId]
	if not state then
		state = {
			customers = {},
			cars = {},
			running = false,
		}
		runtime[plotId] = state
	end
	return state
end

local function pickOrder(driveThru: boolean)
	local list = if driveThru then DinerConfig.DriveThruOrders else DinerConfig.Orders
	return list[math.random(1, #list)]
end

local function payoutFor(player: Player, consumed: { string }, driveThru: boolean): (number, boolean, number)
	local stats = UpgradeService.GetStats(player)
	local total = 0
	local perfect = false
	local burgers = 0
	local fries = 0
	for _, itemId in consumed do
		local item = DinerConfig.Items[itemId]
		if item then
			local value = item.sell
			if item.perfect then
				value = math.floor(value * (1 + DinerConfig.PerfectBonus) + 0.5)
				perfect = true
			end
			total += value
		end
		if DinerConfig.IsBurger(itemId) then
			burgers += 1
		elseif DinerConfig.IsFries(itemId) then
			fries += 1
		end
	end
	if burgers > 0 and fries > 0 then
		total += DinerConfig.ComboBonus
	end
	total = math.floor(total * stats.payoutMultiplier + 0.5)
	if driveThru then
		total = math.floor(total * DinerConfig.DriveThruPayoutMultiplier + 0.5)
	end
	if MonetizationService.Owns(player, "DoubleCash") then
		total *= 2
	end
	if MonetizationService.Owns(player, "VIP") then
		total = math.floor(total * DinerConfig.VipPayoutMultiplier + 0.5)
	end

	local tip = 0
	if math.random() < stats.tipChance then
		tip = stats.tipAmount
		total += tip
	end
	return total, tip > 0 or perfect, tip
end

local function recordSale(player: Player, amount: number)
	local profile = DataManager.GetProfile(player)
	if not profile then
		return
	end
	profile.stats.totalSales = (profile.stats.totalSales or 0) + 1
	profile.stats.totalEarned = (profile.stats.totalEarned or 0) + amount
	if not profile.stats.firstSale then
		profile.stats.firstSale = true
		AnalyticsService.Funnel(player, "FirstSale")
		AnalyticsService.Custom(player, "FirstSale", amount)
	end
	DataManager.MarkDirty(player)
	if onServed then
		onServed(player)
	end
end

local function waitingCustomer(state, driveThru: boolean)
	local list = if driveThru then state.cars else state.customers
	for _, entry in list do
		if entry.waiting and entry.model and entry.model.Parent then
			return entry
		end
	end
	return nil
end

function CustomerService.HasWaiting(player: Player, driveThru: boolean): boolean
	local plotId = PlotService.GetPlotId(player)
	if not plotId then
		return false
	end
	return waitingCustomer(stateFor(plotId), driveThru) ~= nil
end

-- Serves one waiting entry (NPC customer or drive-thru car) from the plated stock.
local function serveEntry(player: Player, plot: Model, state, entry, driveThru: boolean): boolean
	if not InventoryService.HasOrderStock(player, entry.order.needs) then
		return false
	end
	local consumed = InventoryService.ConsumeOrderStock(player, entry.order.needs)
	if not consumed then
		return false
	end

	local amount, _, tip = payoutFor(player, consumed, driveThru)
	CurrencyService.Add(player, amount, if driveThru then "DriveThruSale" else "Sale")
	recordSale(player, amount)

	entry.waiting = false
	NpcFactory.SetOrderText(entry.model, "Yum! +" .. tostring(amount))
	-- The grabbed meal disappears from its plate.
	PlotBuilder.RefreshStock(plot, InventoryService.GetStock(player))

	local who = if driveThru then "Drive-thru car" else "Customer"
	local text = who .. " grabbed " .. tostring(entry.order.label) .. "  +$" .. tostring(amount)
	if tip > 0 then
		text ..= " (incl. $" .. tostring(tip) .. " tip)"
	end
	Net.Event("Feedback"):FireClient(player, {
		kind = "Sale",
		text = text,
		perfect = false,
	})


	task.spawn(function()
		if driveThru then
			local exitMarker = PlotBuilder.GetMarker(plot, "DriveThruExit")
			if exitMarker and entry.model.PrimaryPart then
				local tween = TweenService:Create(entry.model.PrimaryPart, TweenInfo.new(2.2, Enum.EasingStyle.Quad), {
					CFrame = exitMarker.CFrame,
				})
				-- Cars are fully anchored; pivot the whole model along the lane.
				local start = entry.model:GetPivot()
				local goal = exitMarker.CFrame
				local t0 = os.clock()
				while os.clock() - t0 < 2.2 and entry.model.Parent do
					local alpha = (os.clock() - t0) / 2.2
					entry.model:PivotTo(start:Lerp(goal, alpha))
					task.wait()
				end
				tween:Cancel()
			end
		else
			local exitMarker = PlotBuilder.GetMarker(plot, "CustomerExit")
			if exitMarker then
				NpcFactory.MoveTo(entry.model, exitMarker.Position, 10)
			end
		end
		if entry.model then
			entry.model:Destroy()
		end
		local list = if driveThru then state.cars else state.customers
		for i, other in list do
			if other == entry then
				table.remove(list, i)
				break
			end
		end
	end)

	return true
end

function CustomerService.TryServe(player: Player, driveThru: boolean): (boolean, string)
	local plot = PlotService.GetPlot(player)
	local plotId = PlotService.GetPlotId(player)
	if not plot or not plotId then
		return false, "No diner assigned"
	end
	local state = stateFor(plotId)
	local entry = waitingCustomer(state, driveThru)
	if not entry then
		return false, if driveThru then "No car waiting" else "No customer waiting"
	end
	if not InventoryService.HasOrderStock(player, entry.order.needs) then
		return false, "Counter is missing that order"
	end
	if not serveEntry(player, plot, state, entry, driveThru) then
		return false, "Could not take food from the counter"
	end
	return true, "Served"
end

-- NPC auto-grab: every waiting walk-up customer whose order matches food on the
-- Serving Counter plates takes it, pays (cash + tip), and leaves happy.
-- Called when food is plated and whenever a customer reaches the counter.
function CustomerService.AutoGrabPlates(player: Player): number
	local plot = PlotService.GetPlot(player)
	local plotId = PlotService.GetPlotId(player)
	if not plot or not plotId or not player.Parent then
		return 0
	end
	local state = stateFor(plotId)
	local served = 0
	-- Copy so departures that remove entries don't disturb the iteration.
	for _, entry in table.clone(state.customers) do
		if entry.waiting and entry.model and entry.model.Parent then
			if serveEntry(player, plot, state, entry, false) then
				served += 1
			end
		end
	end
	return served
end

local function spawnCustomer(player: Player, plot: Model, state)
	local spawn = PlotBuilder.GetMarker(plot, "CustomerSpawn")
	local waitMarker = PlotBuilder.GetMarker(plot, "CustomerWait")
	local npcs = plot:FindFirstChild("Npcs")
	if not spawn or not waitMarker or not npcs then
		return
	end
	local order = pickOrder(false)
	local model = NpcFactory.CreateCustomer("Customer", spawn.CFrame + Vector3.new(0, 2, 0))
	model.Parent = npcs
	NpcFactory.ClaimServer(model)
	NpcFactory.SetOrderText(model, order.label)
	local entry = { model = model, order = order, waiting = false, arrived = false }
	table.insert(state.customers, entry)

	task.spawn(function()
		-- Walk in, but count the customer as "at the counter" as soon as they are
		-- close to the wait spot, even if MoveTo reports finished late.
		task.spawn(function()
			NpcFactory.MoveTo(model, waitMarker.Position, 14)
			entry.arrived = true
		end)
		local walkDeadline = os.clock() + 16
		while model.Parent and not entry.arrived and os.clock() < walkDeadline do
			local root = model.PrimaryPart
			if root and (root.Position - waitMarker.Position).Magnitude <= 4.5 then
				break
			end
			task.wait(0.15)
		end
		if not model.Parent or not state.running then
			return
		end
		entry.waiting = true
		-- Matching food already on a plate? Grab it right away.
		CustomerService.AutoGrabPlates(player)
		local patience = 50
		local t0 = os.clock()
		while entry.waiting and model.Parent and os.clock() - t0 < patience do
			task.wait(0.4)
		end
		if entry.waiting and model.Parent then
			entry.waiting = false
			NpcFactory.SetOrderText(model, "Maybe later")
			local exitMarker = PlotBuilder.GetMarker(plot, "CustomerExit")
			if exitMarker then
				NpcFactory.MoveTo(model, exitMarker.Position, 10)
			end
			model:Destroy()
			for i, other in state.customers do
				if other == entry then
					table.remove(state.customers, i)
					break
				end
			end
		end
	end)
end

local function spawnCar(player: Player, plot: Model, state)
	local spawn = PlotBuilder.GetMarker(plot, "DriveThruSpawn")
	local stop = PlotBuilder.GetMarker(plot, "DriveThruStop")
	local npcs = plot:FindFirstChild("Npcs")
	if not spawn or not stop or not npcs then
		return
	end
	local order = pickOrder(true)
	local car = NpcFactory.CreateCar(spawn.CFrame)
	car.Parent = npcs
	NpcFactory.SetOrderText(car, order.label)
	local entry = { model = car, order = order, waiting = false }
	table.insert(state.cars, entry)

	task.spawn(function()
		local start = car:GetPivot()
		local goal = stop.CFrame
		local t0 = os.clock()
		while os.clock() - t0 < 2.4 and car.Parent do
			car:PivotTo(start:Lerp(goal, (os.clock() - t0) / 2.4))
			task.wait()
		end
		if not car.Parent then
			return
		end
		entry.waiting = true
		local t1 = os.clock()
		while entry.waiting and car.Parent and os.clock() - t1 < 55 do
			task.wait(0.4)
		end
		if entry.waiting and car.Parent then
			entry.waiting = false
			car:Destroy()
			for i, other in state.cars do
				if other == entry then
					table.remove(state.cars, i)
					break
				end
			end
		end
	end)
end

function CustomerService.StartPlot(player: Player)
	local plot = PlotService.GetPlot(player)
	local plotId = PlotService.GetPlotId(player)
	if not plot or not plotId then
		return
	end
	local state = stateFor(plotId)
	if state.running then
		return
	end
	state.running = true

	task.spawn(function()
		-- First customer arrives quickly so the opening loop stays under ~45s.
		task.wait(2)
		if state.running and player.Parent then
			spawnCustomer(player, plot, state)
		end
		while state.running and player.Parent do
			local stats = UpgradeService.GetStats(player)
			-- Safety net: catch any plated match an event might have missed.
			CustomerService.AutoGrabPlates(player)
			if #state.customers < stats.maxCustomers then
				spawnCustomer(player, plot, state)
			end
			if stats.driveThruUnlocked and #state.cars < 1 then
				spawnCar(player, plot, state)
			end
			if stats.driveThruUnlocked and stats.expressCashier and CustomerService.HasWaiting(player, true) then
				-- Express Cashier also hands drive-thru orders out the window.
				CustomerService.TryServe(player, true)
			end
			-- Wait for the next arrival, re-checking plates every 0.25s so any match
			-- is grabbed almost immediately even if an event was missed.
			local waited = 0
			while state.running and player.Parent and waited < stats.customerInterval do
				task.wait(0.25)
				waited += 0.25
				CustomerService.AutoGrabPlates(player)
			end
		end
	end)
end

function CustomerService.StopPlot(player: Player)
	local plotId = PlotService.GetPlotId(player)
	if not plotId then
		return
	end
	local state = runtime[plotId]
	if not state then
		return
	end
	state.running = false
	for _, entry in state.customers do
		if entry.model then
			entry.model:Destroy()
		end
	end
	for _, entry in state.cars do
		if entry.model then
			entry.model:Destroy()
		end
	end
	runtime[plotId] = nil
end

return CustomerService

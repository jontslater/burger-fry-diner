-- Game 1 orchestrator: snapshots, remotes, plot lifecycle, offline earnings.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataManager = require(script.Parent.Parent.Core.DataManager)
local CurrencyService = require(script.Parent.Parent.Core.CurrencyService)
local InventoryService = require(script.Parent.Parent.Core.InventoryService)
local UpgradeService = require(script.Parent.Parent.Core.UpgradeService)
local MonetizationService = require(script.Parent.Parent.Core.MonetizationService)
local AntiExploit = require(script.Parent.Parent.Core.AntiExploit)
local AnalyticsService = require(script.Parent.Parent.Core.AnalyticsService)

local PlotService = require(script.Parent.PlotService)
local StationService = require(script.Parent.StationService)
local CookService = require(script.Parent.CookService)
local PrepService = require(script.Parent.PrepService)
local CustomerService = require(script.Parent.CustomerService)
local DropoffService = require(script.Parent.DropoffService)
local OnboardingService = require(script.Parent.OnboardingService)

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Net"))
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local DinerService = {}

local function snapshot(player: Player)
	local profile = DataManager.GetProfile(player)
	local stats = UpgradeService.GetStats(player)
	local passes = MonetizationService.GetPasses(player)
	return {
		cash = CurrencyService.Get(player),
		tier = if profile then (profile.tier or 1) else 1,
		inventory = InventoryService.GetInventory(player),
		stock = InventoryService.GetStock(player),
		upgrades = if profile then profile.upgrades else {},
		onboardingStep = OnboardingService.GetStep(player),
		plotId = PlotService.GetPlotId(player),
		carryUsed = InventoryService.CarryUsed(player),
		carryCapacity = stats.carryCapacity,
		stockCapacity = stats.stockCapacity,
		maxCustomers = stats.maxCustomers,
		driveThruUnlocked = stats.driveThruUnlocked,
		autoServe = stats.expressCashier, -- legacy snapshot name; now means Express Cashier active
		passes = passes,
		offlineEarnings = DataManager.GetOfflineEarnings(player),
		firstSale = if profile and profile.stats then profile.stats.firstSale == true else false,
	}
end

function DinerService.PushState(player: Player)
	if not player.Parent or not DataManager.IsLoaded(player) then
		return
	end
	StationService.RefreshPlot(player)
	Net.Event("PlayerState"):FireClient(player, snapshot(player))
end

local function feedback(player: Player, text: string, kind: string?)
	Net.Event("Feedback"):FireClient(player, { kind = kind or "Info", text = text })
end

function DinerService.OfflineEarnings(profile: any, elapsed: number): number
	if elapsed < DinerConfig.Offline.MinSeconds then
		return 0
	end
	local capped = math.min(elapsed, DinerConfig.Offline.MaxSeconds)
	local minutes = capped / 60
	local upgrades = profile.upgrades or {}
	local levelSum = 0
	for _, level in upgrades do
		levelSum += level
	end
	local rate = DinerConfig.Offline.RatePerMinuteBase + (profile.tier or 1) * 0.8 + levelSum * 0.35
	if (upgrades.AutoServerHelper or 0) >= 1 then
		rate += 1.5
	end
	local earned = math.floor(rate * minutes * 0.4 + 0.5)
	return math.clamp(earned, 0, DinerConfig.Offline.CashCap)
end

local function bindRemotes()
	Net.Event("BuyUpgrade").OnServerEvent:Connect(function(player, upgradeId)
		if not AntiExploit.Allow(player, "BuyUpgrade", 4, 6) then
			return
		end
		if not AntiExploit.IsString(upgradeId, 40) then
			AntiExploit.Reject(player, "bad upgrade id")
			return
		end
		local ok, message = UpgradeService.Buy(player, upgradeId)
		feedback(player, message, if ok then "Success" else "Info")
		if ok then
			OnboardingService.Advance(player, "Upgrade")
			DinerService.PushState(player)
		end
	end)

	Net.Event("BuyTier").OnServerEvent:Connect(function(player)
		if not AntiExploit.Allow(player, "BuyTier", 2, 3) then
			return
		end
		local ok, message = UpgradeService.BuyTier(player)
		feedback(player, message, if ok then "Success" else "Info")
		if ok then
			DinerService.PushState(player)
		end
	end)

	Net.Event("PromptPass").OnServerEvent:Connect(function(player, key)
		if not AntiExploit.Allow(player, "PromptPass", 2, 3) then
			return
		end
		if not AntiExploit.IsString(key, 40) then
			return
		end
		local _, message = MonetizationService.PromptPass(player, key)
		feedback(player, message)
	end)

	Net.Event("PromptProduct").OnServerEvent:Connect(function(player, key)
		if not AntiExploit.Allow(player, "PromptProduct", 2, 3) then
			return
		end
		if not AntiExploit.IsString(key, 40) then
			return
		end
		local _, message = MonetizationService.PromptProduct(player, key)
		feedback(player, message)
	end)

	Net.Event("RequestState").OnServerEvent:Connect(function(player)
		if not AntiExploit.Allow(player, "RequestState", 4, 8) then
			return
		end
		if DataManager.IsLoaded(player) then
			DinerService.PushState(player)
			return
		end
		task.spawn(function()
			for _ = 1, 25 do
				if not player.Parent then
					return
				end
				if DataManager.IsLoaded(player) then
					DinerService.PushState(player)
					return
				end
				task.wait(0.2)
			end
		end)
	end)
end

local function onCharacter(player: Player)
	task.defer(function()
		local character = player.Character or player.CharacterAdded:Wait()
		character:WaitForChild("HumanoidRootPart", 8)
		PlotService.Teleport(player)
	end)
end

function DinerService.Init()
	bindRemotes()
	StationService.BindWorld()

	StationService.OnChanged(function(player)
		DinerService.PushState(player)
	end)
	UpgradeService.OnChanged(function(player)
		DinerService.PushState(player)
	end)
	MonetizationService.OnChanged(function(player)
		DinerService.PushState(player)
	end)
	CookService.OnFinished(function(player, perfect, station)
		local where = if station == "Grill" then "Grill" else "Fryer"
		if perfect then
			feedback(player, "PERFECT! Ready on the " .. where .. " - grab it!", "Perfect")
		else
			feedback(player, "Ready on the " .. where .. " - grab it!", "Info")
		end
		DinerService.PushState(player)
	end)
	CookService.OnCollected(function(player, _station)
		DinerService.PushState(player)
	end)
	PrepService.OnChanged(function(player)
		DinerService.PushState(player)
	end)
	CustomerService.OnServed(function(player)
		DinerService.PushState(player)
	end)

	local function playerAdded(player: Player)
		DataManager.Load(player)
		if not player.Parent then
			return
		end
		CurrencyService.Setup(player)
		MonetizationService.Refresh(player)
		AnalyticsService.Funnel(player, "Joined")

		local plot = PlotService.Assign(player)
		if not plot then
			feedback(player, "All diner plots are taken. Hang out in the plaza!")
		else
			CustomerService.StartPlot(player)
			StationService.RefreshPlot(player)
		end

		player.CharacterAdded:Connect(function()
			onCharacter(player)
		end)
		if player.Character then
			onCharacter(player)
		end

		local offline = DataManager.GetOfflineEarnings(player)
		if offline > 0 then
			CurrencyService.Setup(player)
			feedback(player, "Welcome back! Offline earnings: $" .. tostring(offline), "Success")
		end

		DinerService.PushState(player)
	end

	Players.PlayerAdded:Connect(playerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(playerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		CookService.Clear(player)
		PrepService.Clear(player)
		DropoffService.Clear(player)
		CustomerService.StopPlot(player)
		PlotService.Release(player)
		AnalyticsService.Clear(player)
		DataManager.Release(player)
	end)
end

return DinerService

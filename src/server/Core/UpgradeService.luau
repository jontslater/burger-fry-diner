-- Config-driven upgrade purchasing and derived diner stats.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataManager = require(script.Parent.DataManager)
local CurrencyService = require(script.Parent.CurrencyService)
local AnalyticsService = require(script.Parent.AnalyticsService)

local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local UpgradeService = {}

local listeners: { (Player) -> () } = {}

function UpgradeService.OnChanged(callback: (Player) -> ())
	table.insert(listeners, callback)
end

local function notify(player: Player)
	for _, callback in listeners do
		callback(player)
	end
end

function UpgradeService.GetLevel(player: Player, upgradeId: string): number
	local profile = DataManager.GetProfile(player)
	if not profile or not profile.upgrades then
		return 0
	end
	return profile.upgrades[upgradeId] or 0
end

function UpgradeService.GetCost(player: Player, upgradeId: string): number?
	return DinerConfig.UpgradeCost(upgradeId, UpgradeService.GetLevel(player, upgradeId))
end

function UpgradeService.GetStats(player: Player)
	local grillLevel = UpgradeService.GetLevel(player, "FasterGrill")
	local fryerLevel = UpgradeService.GetLevel(player, "DoubleFryer")
	local counterLevel = UpgradeService.GetLevel(player, "BiggerCounter")
	local premiumLevel = UpgradeService.GetLevel(player, "PremiumIngredients")
	local tipLevel = UpgradeService.GetLevel(player, "TipJarBoost")
	local cashierLevel = UpgradeService.GetLevel(player, "AutoServerHelper")
	local decorLevel = UpgradeService.GetLevel(player, "CozyDecorBoost")
	local profile = DataManager.GetProfile(player)
	local tier = if profile then (profile.tier or 1) else 1

	return {
		grillTime = math.max(1.4, DinerConfig.Cook.GrillTime - grillLevel * 0.35),
		fryerTime = math.max(1.4, DinerConfig.Cook.FryerTime - fryerLevel * 0.2),
		fryerBatch = 1 + fryerLevel,
		carryCapacity = DinerConfig.BaseCarryCapacity + counterLevel,
		stockCapacity = DinerConfig.BaseStockCapacity + counterLevel * 2,
		maxCustomers = DinerConfig.BaseMaxCustomers + counterLevel,
		payoutMultiplier = 1 + premiumLevel * 0.15,
		tipChance = math.min(0.85, DinerConfig.BaseTipChance + tipLevel * 0.12),
		tipAmount = math.floor(
			(DinerConfig.BaseTipAmount + tipLevel * 2)
				* (if cashierLevel >= 1 or player:GetAttribute("Pass_AutoServe") == true
					then 1 + DinerConfig.ExpressCashierTipBonus
					else 1)
				+ 0.5
		),
		-- AutoServerHelper upgrade id is kept for save compatibility; it is now Express Cashier.
		expressCashier = cashierLevel >= 1 or player:GetAttribute("Pass_AutoServe") == true,
		customerInterval = math.max(
			2.4,
			(DinerConfig.BaseCustomerInterval - decorLevel * 1.1)
				* (if cashierLevel >= 1 or player:GetAttribute("Pass_AutoServe") == true
					then DinerConfig.ExpressCashierIntervalMultiplier
					else 1)
		),
		decorLevel = decorLevel,
		tier = tier,
		driveThruUnlocked = tier >= 2,
	}
end

function UpgradeService.Buy(player: Player, upgradeId: string): (boolean, string)
	local def = DinerConfig.Upgrades[upgradeId]
	if not def then
		return false, "Unknown upgrade"
	end
	local profile = DataManager.GetProfile(player)
	if not profile then
		return false, "Profile not loaded"
	end
	local level = UpgradeService.GetLevel(player, upgradeId)
	if level >= def.maxLevel then
		return false, "Already maxed"
	end
	local cost = DinerConfig.UpgradeCost(upgradeId, level)
	if not cost then
		return false, "Already maxed"
	end
	if not CurrencyService.Spend(player, cost, "Upgrade_" .. upgradeId) then
		return false, "Not enough cash"
	end
	profile.upgrades[upgradeId] = level + 1
	DataManager.MarkDirty(player)

	if not profile.stats.firstUpgrade then
		profile.stats.firstUpgrade = true
		AnalyticsService.Funnel(player, "FirstUpgrade")
		AnalyticsService.Custom(player, "FirstUpgrade", cost)
	else
		AnalyticsService.Custom(player, "UpgradeBuy", cost)
	end

	notify(player)
	return true, "Purchased " .. def.name
end

function UpgradeService.BuyTier(player: Player): (boolean, string)
	local profile = DataManager.GetProfile(player)
	if not profile then
		return false, "Profile not loaded"
	end
	if (profile.tier or 1) >= DinerConfig.TierUp.toTier then
		return false, "Drive-Thru already unlocked"
	end
	if not CurrencyService.Spend(player, DinerConfig.TierUp.cost, "TierUp") then
		return false, "Not enough cash"
	end
	profile.tier = DinerConfig.TierUp.toTier
	DataManager.MarkDirty(player)
	AnalyticsService.Funnel(player, "TierUp")
	AnalyticsService.Custom(player, "TierUp", DinerConfig.TierUp.cost)
	notify(player)
	return true, "Drive-Thru unlocked!"
end

return UpgradeService

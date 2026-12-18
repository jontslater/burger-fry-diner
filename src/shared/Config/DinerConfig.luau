-- Burger & Fry Diner balance, items, upgrades, and world constants.
local DinerConfig = {}

DinerConfig.GameName = "Burger & Fry Diner"
DinerConfig.StudioName = "Tehchno Studios"
DinerConfig.MaxPlots = 6
DinerConfig.StartingCash = 30
DinerConfig.ProfileVersion = 2
DinerConfig.StoreName = "Tehchno_BurgerFryDiner_v1"

DinerConfig.Items = {
	RawPatty = { id = "RawPatty", name = "Raw Patty", kind = "raw", buyCost = 5 },
	RawPotato = { id = "RawPotato", name = "Potato", kind = "raw", buyCost = 4 },
	CookedPatty = { id = "CookedPatty", name = "Cooked Patty", kind = "prep", perfect = false },
	PerfectPatty = { id = "PerfectPatty", name = "Perfect Patty", kind = "prep", perfect = true },
	Burger = { id = "Burger", name = "Burger", kind = "cooked", perfect = false, sell = 18 },
	PerfectBurger = { id = "PerfectBurger", name = "Perfect Burger", kind = "cooked", perfect = true, sell = 18 },
	Fries = { id = "Fries", name = "Fries", kind = "cooked", perfect = false, sell = 12 },
	PerfectFries = { id = "PerfectFries", name = "Perfect Fries", kind = "cooked", perfect = true, sell = 12 },
}

DinerConfig.PerfectBonus = 0.5
DinerConfig.ComboBonus = 4
DinerConfig.BaseCarryCapacity = 4
DinerConfig.BaseStockCapacity = 4
DinerConfig.BaseMaxCustomers = 2
DinerConfig.BaseCustomerInterval = 7
DinerConfig.BaseTipChance = 0.18
DinerConfig.BaseTipAmount = 3
DinerConfig.DriveThruPayoutMultiplier = 1.45
DinerConfig.VipPayoutMultiplier = 1.1
DinerConfig.InteractDistance = 14

DinerConfig.Prep = {
	AssembleTime = 1.8,
}

DinerConfig.Cook = {
	GrillTime = 3.4,
	FryerTime = 3.2,
	Period = 1.15,
	GreenMin = 0.42,
	GreenMax = 0.58,
	LatencyGrace = 0.08,
}

DinerConfig.Orders = {
	{ id = "Burger", label = "Burger", needs = { Burger = 1 } },
	{ id = "Fries", label = "Fries", needs = { Fries = 1 } },
	{ id = "Combo", label = "Combo", needs = { Burger = 1, Fries = 1 } },
}

DinerConfig.DriveThruOrders = {
	{ id = "Burger", label = "Burger", needs = { Burger = 1 } },
	{ id = "Combo", label = "Combo", needs = { Burger = 1, Fries = 1 } },
	{ id = "Fries", label = "Fries", needs = { Fries = 1 } },
}

DinerConfig.UpgradeOrder = {
	"FasterGrill",
	"DoubleFryer",
	"BiggerCounter",
	"PremiumIngredients",
	"TipJarBoost",
	"AutoServerHelper",
	"CozyDecorBoost",
}

DinerConfig.Upgrades = {
	FasterGrill = {
		id = "FasterGrill",
		name = "Faster Grill",
		description = "Burgers cook faster.",
		maxLevel = 5,
		baseCost = 40,
		costGrowth = 1.55,
		effect = "Cook time",
	},
	DoubleFryer = {
		id = "DoubleFryer",
		name = "Double Fryer",
		description = "Cook two fry baskets at once.",
		maxLevel = 3,
		baseCost = 55,
		costGrowth = 1.7,
		effect = "Batch size",
	},
	BiggerCounter = {
		id = "BiggerCounter",
		name = "Bigger Counter",
		description = "Stack more food and serve more customers.",
		maxLevel = 4,
		baseCost = 60,
		costGrowth = 1.6,
		effect = "Capacity",
	},
	PremiumIngredients = {
		id = "PremiumIngredients",
		name = "Premium Ingredients",
		description = "Every sale pays more.",
		maxLevel = 5,
		baseCost = 80,
		costGrowth = 1.65,
		effect = "Payout",
	},
	TipJarBoost = {
		id = "TipJarBoost",
		name = "Tip Jar Boost",
		description = "Customers tip more often, and tip bigger.",
		maxLevel = 4,
		baseCost = 45,
		costGrowth = 1.55,
		effect = "Tips",
	},
	AutoServerHelper = {
		id = "AutoServerHelper",
		name = "Auto-Server Helper",
		description = "A friendly helper serves waiting customers from stocked food.",
		maxLevel = 1,
		baseCost = 200,
		costGrowth = 1,
		effect = "Helper",
	},
	CozyDecorBoost = {
		id = "CozyDecorBoost",
		name = "Cozy Decor Boost",
		description = "Customers arrive faster. Extra plants and lights appear.",
		maxLevel = 3,
		baseCost = 90,
		costGrowth = 1.6,
		effect = "Traffic",
	},
}

DinerConfig.TierUp = {
	id = "DriveThru",
	name = "Drive-Thru Window",
	description = "Unlock a drive-thru lane and higher-paying car orders.",
	cost = 450,
	fromTier = 1,
	toTier = 2,
}

DinerConfig.Offline = {
	MinSeconds = 60,
	MaxSeconds = 8 * 60 * 60,
	CashCap = 2500,
	RatePerMinuteBase = 1.5,
}

DinerConfig.PlotColors = {
	Color3.fromRGB(255, 107, 107),
	Color3.fromRGB(78, 205, 196),
	Color3.fromRGB(255, 195, 67),
	Color3.fromRGB(162, 119, 255),
	Color3.fromRGB(255, 141, 92),
	Color3.fromRGB(88, 196, 120),
}

DinerConfig.OnboardingLast = 7
DinerConfig.Onboarding = {
	[1] = { id = "BuyIngredient", text = "Grab a raw patty from the Supply Crate", target = "SupplyCrate" },
	[2] = { id = "Cook", text = "Cook the patty on the Grill, then grab it", target = "Grill" },
	[3] = { id = "Prep", text = "Assemble the burger at the Prep Station", target = "PrepStation" },
	[4] = { id = "Stock", text = "Place the burger on a Serving Counter plate [E]", target = "ServingCounter" },
	[5] = { id = "Serve", text = "Serve a waiting customer [F]", target = "ServingCounter" },
	[6] = { id = "Upgrade", text = "Buy your first upgrade", target = "UpgradeBoard" },
	[7] = { id = "Done", text = "Keep serving and grow your diner!", target = nil },
}

function DinerConfig.MarkerAt(elapsed: number, period: number): number
	local cycle = (elapsed / period) % 2
	if cycle > 1 then
		cycle = 2 - cycle
	end
	return cycle
end

function DinerConfig.UpgradeCost(upgradeId: string, currentLevel: number): number?
	local def = DinerConfig.Upgrades[upgradeId]
	if not def then
		return nil
	end
	if currentLevel >= def.maxLevel then
		return nil
	end
	return math.floor(def.baseCost * (def.costGrowth ^ currentLevel) + 0.5)
end

function DinerConfig.IsBurger(itemId: string): boolean
	return itemId == "Burger" or itemId == "PerfectBurger"
end

function DinerConfig.IsFries(itemId: string): boolean
	return itemId == "Fries" or itemId == "PerfectFries"
end

function DinerConfig.IsCooked(itemId: string): boolean
	local item = DinerConfig.Items[itemId]
	return item ~= nil and item.kind == "cooked"
end

function DinerConfig.DefaultProfile()
	return {
		version = DinerConfig.ProfileVersion,
		cash = DinerConfig.StartingCash,
		tier = 1,
		inventory = {
			RawPatty = 0,
			RawPotato = 0,
			CookedPatty = 0,
			PerfectPatty = 0,
			Burger = 0,
			PerfectBurger = 0,
			Fries = 0,
			PerfectFries = 0,
		},
		stock = {
			Burger = 0,
			PerfectBurger = 0,
			Fries = 0,
			PerfectFries = 0,
		},
		upgrades = {
			FasterGrill = 0,
			DoubleFryer = 0,
			BiggerCounter = 0,
			PremiumIngredients = 0,
			TipJarBoost = 0,
			AutoServerHelper = 0,
			CozyDecorBoost = 0,
		},
		lastLogout = 0,
		processedReceipts = {},
		stats = {
			firstSale = false,
			firstUpgrade = false,
			totalSales = 0,
			totalEarned = 0,
			sessions = 0,
		},
		onboardingStep = 1,
	}
end

return DinerConfig

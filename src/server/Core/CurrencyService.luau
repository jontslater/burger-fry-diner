-- Server-authoritative cash with leaderstats and atomic add/spend.
local DataManager = require(script.Parent.DataManager)
local AnalyticsService = require(script.Parent.AnalyticsService)

local CurrencyService = {}

local function ensureLeaderstats(player: Player): IntValue
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end
	local cash = folder:FindFirstChild("Cash")
	if not cash then
		cash = Instance.new("IntValue")
		cash.Name = "Cash"
		cash.Parent = folder
	end
	return cash :: IntValue
end

local function sync(player: Player, amount: number)
	local cashValue = ensureLeaderstats(player)
	cashValue.Value = math.max(0, math.floor(amount + 0.5))
	player:SetAttribute("Cash", cashValue.Value)
end

function CurrencyService.Setup(player: Player)
	local profile = DataManager.GetProfile(player)
	local cash = if profile then (profile.cash or 0) else 0
	sync(player, cash)
end

function CurrencyService.Get(player: Player): number
	local profile = DataManager.GetProfile(player)
	if not profile then
		return 0
	end
	return profile.cash or 0
end

function CurrencyService.Add(player: Player, amount: number, reason: string?): number
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return CurrencyService.Get(player)
	end
	local profile = DataManager.GetProfile(player)
	if not profile then
		return 0
	end
	profile.cash = math.max(0, (profile.cash or 0) + math.floor(amount + 0.5))
	DataManager.MarkDirty(player)
	sync(player, profile.cash)
	AnalyticsService.Economy(player, "Source", amount, profile.cash, reason or "Add")
	return profile.cash
end

function CurrencyService.Spend(player: Player, amount: number, reason: string?): boolean
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return false
	end
	local profile = DataManager.GetProfile(player)
	if not profile then
		return false
	end
	local cost = math.floor(amount + 0.5)
	if (profile.cash or 0) < cost then
		return false
	end
	profile.cash -= cost
	DataManager.MarkDirty(player)
	sync(player, profile.cash)
	AnalyticsService.Economy(player, "Sink", cost, profile.cash, reason or "Spend")
	return true
end

function CurrencyService.Set(player: Player, amount: number)
	local profile = DataManager.GetProfile(player)
	if not profile then
		return
	end
	profile.cash = math.max(0, math.floor((amount or 0) + 0.5))
	DataManager.MarkDirty(player)
	sync(player, profile.cash)
end

return CurrencyService

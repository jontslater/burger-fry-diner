-- GamePass ownership cache + idempotent Developer Product receipts.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataManager = require(script.Parent.DataManager)
local CurrencyService = require(script.Parent.CurrencyService)
local InventoryService = require(script.Parent.InventoryService)
local UpgradeService = require(script.Parent.UpgradeService)

local MonetizationConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Monetization"))

local MonetizationService = {}

local ownership: { [number]: { [string]: boolean } } = {}
local changedListeners: { (Player) -> () } = {}
local started = false

function MonetizationService.OnChanged(callback: (Player) -> ())
	table.insert(changedListeners, callback)
end

local function notify(player: Player)
	for _, callback in changedListeners do
		callback(player)
	end
end

local function cacheFor(userId: number)
	local entry = ownership[userId]
	if not entry then
		entry = {
			DoubleCash = false,
			AutoServe = false,
			VIP = false,
		}
		ownership[userId] = entry
	end
	return entry
end

local function queryPass(player: Player, passId: number): boolean
	if passId == 0 then
		return false
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	return ok and owns == true
end

function MonetizationService.Refresh(player: Player)
	local cache = cacheFor(player.UserId)
	for key, pass in MonetizationConfig.Passes do
		cache[key] = queryPass(player, pass.id)
	end
	player:SetAttribute("Pass_DoubleCash", cache.DoubleCash)
	player:SetAttribute("Pass_AutoServe", cache.AutoServe)
	player:SetAttribute("Pass_VIP", cache.VIP)
	notify(player)
end

function MonetizationService.Owns(player: Player, key: string): boolean
	local cache = cacheFor(player.UserId)
	return cache[key] == true
end

function MonetizationService.GetPasses(player: Player)
	local cache = cacheFor(player.UserId)
	return {
		DoubleCash = cache.DoubleCash == true,
		AutoServe = cache.AutoServe == true,
		VIP = cache.VIP == true,
	}
end

function MonetizationService.PromptPass(player: Player, key: string): (boolean, string)
	local pass = MonetizationConfig.GetPass(key)
	if not pass then
		return false, "Unknown pass"
	end
	if pass.id == 0 then
		return false, pass.name .. " is a placeholder until a real Game Pass ID is set."
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.id)
	return true, "Prompted"
end

function MonetizationService.PromptProduct(player: Player, key: string): (boolean, string)
	local product = MonetizationConfig.GetProduct(key)
	if not product then
		return false, "Unknown product"
	end
	if product.id == 0 then
		return false, product.name .. " is a placeholder until a real Developer Product ID is set."
	end
	MarketplaceService:PromptProductPurchase(player, product.id)
	return true, "Prompted"
end

local function grantProduct(player: Player, product: any): boolean
	if product.cash then
		CurrencyService.Add(player, product.cash, "Product_" .. product.key)
	end
	if product.restock then
		local stats = UpgradeService.GetStats(player)
		InventoryService.FillStock(player, stats.stockCapacity)
	end
	return true
end

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = DataManager.GetProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	profile.processedReceipts = profile.processedReceipts or {}
	local purchaseId = tostring(receiptInfo.PurchaseId)
	if profile.processedReceipts[purchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local product = MonetizationConfig.GetProductById(receiptInfo.ProductId)
	if not product then
		warn("[MonetizationService] unknown product id " .. tostring(receiptInfo.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local ok, err = pcall(function()
		grantProduct(player, product)
	end)
	if not ok then
		warn("[MonetizationService] grant failed: " .. tostring(err))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	profile.processedReceipts[purchaseId] = true
	DataManager.MarkDirty(player)
	local saved = DataManager.Save(player)
	if not saved then
		profile.processedReceipts[purchaseId] = nil
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	notify(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.Init()
	if started then
		return
	end
	started = true

	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if wasPurchased then
			local pass = MonetizationConfig.GetPassById(passId)
			if pass then
				cacheFor(player.UserId)[pass.key] = true
				MonetizationService.Refresh(player)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		ownership[player.UserId] = nil
	end)
end

return MonetizationService

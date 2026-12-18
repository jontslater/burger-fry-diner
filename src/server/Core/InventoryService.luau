-- Per-player ingredient, cooked-item, and counter-stock stacks.
local DataManager = require(script.Parent.DataManager)

local InventoryService = {}

local RAW_ITEMS = {
	RawPatty = true,
	RawPotato = true,
}

local COOKED_ITEMS = {
	Burger = true,
	PerfectBurger = true,
	Fries = true,
	PerfectFries = true,
}

local function profileOf(player: Player)
	return DataManager.GetProfile(player)
end

local function ensureMaps(profile: any)
	profile.inventory = profile.inventory or {}
	profile.stock = profile.stock or {}
end

function InventoryService.GetInventory(player: Player): { [string]: number }
	local profile = profileOf(player)
	if not profile then
		return {}
	end
	ensureMaps(profile)
	return profile.inventory
end

function InventoryService.GetStock(player: Player): { [string]: number }
	local profile = profileOf(player)
	if not profile then
		return {}
	end
	ensureMaps(profile)
	return profile.stock
end

function InventoryService.Count(player: Player, itemId: string): number
	local inventory = InventoryService.GetInventory(player)
	return inventory[itemId] or 0
end

function InventoryService.StockCount(player: Player, itemId: string): number
	local stock = InventoryService.GetStock(player)
	return stock[itemId] or 0
end

function InventoryService.CarryUsed(player: Player): number
	local total = 0
	for _, count in InventoryService.GetInventory(player) do
		total += count
	end
	return total
end

function InventoryService.StockUsed(player: Player): number
	local total = 0
	for _, count in InventoryService.GetStock(player) do
		total += count
	end
	return total
end

function InventoryService.Add(player: Player, itemId: string, count: number, capacity: number?): boolean
	if typeof(itemId) ~= "string" or typeof(count) ~= "number" or count <= 0 then
		return false
	end
	local profile = profileOf(player)
	if not profile then
		return false
	end
	ensureMaps(profile)
	if capacity then
		local used = InventoryService.CarryUsed(player)
		if used + count > capacity then
			return false
		end
	end
	profile.inventory[itemId] = (profile.inventory[itemId] or 0) + count
	DataManager.MarkDirty(player)
	return true
end

function InventoryService.Remove(player: Player, itemId: string, count: number): boolean
	if typeof(itemId) ~= "string" or typeof(count) ~= "number" or count <= 0 then
		return false
	end
	local profile = profileOf(player)
	if not profile then
		return false
	end
	ensureMaps(profile)
	local have = profile.inventory[itemId] or 0
	if have < count then
		return false
	end
	profile.inventory[itemId] = have - count
	DataManager.MarkDirty(player)
	return true
end

function InventoryService.AddStock(player: Player, itemId: string, count: number, capacity: number?): boolean
	if not COOKED_ITEMS[itemId] or typeof(count) ~= "number" or count <= 0 then
		return false
	end
	local profile = profileOf(player)
	if not profile then
		return false
	end
	ensureMaps(profile)
	if capacity then
		local used = InventoryService.StockUsed(player)
		if used + count > capacity then
			return false
		end
	end
	profile.stock[itemId] = (profile.stock[itemId] or 0) + count
	DataManager.MarkDirty(player)
	return true
end

function InventoryService.RemoveStock(player: Player, itemId: string, count: number): boolean
	if typeof(count) ~= "number" or count <= 0 then
		return false
	end
	local profile = profileOf(player)
	if not profile then
		return false
	end
	ensureMaps(profile)
	local have = profile.stock[itemId] or 0
	if have < count then
		return false
	end
	profile.stock[itemId] = have - count
	DataManager.MarkDirty(player)
	return true
end

function InventoryService.FindStock(player: Player, cookedKind: string): string?
	-- Prefer perfect items so the player gets the bonus they earned.
	if cookedKind == "Burger" then
		if InventoryService.StockCount(player, "PerfectBurger") > 0 then
			return "PerfectBurger"
		end
		if InventoryService.StockCount(player, "Burger") > 0 then
			return "Burger"
		end
	elseif cookedKind == "Fries" then
		if InventoryService.StockCount(player, "PerfectFries") > 0 then
			return "PerfectFries"
		end
		if InventoryService.StockCount(player, "Fries") > 0 then
			return "Fries"
		end
	end
	return nil
end

function InventoryService.HasOrderStock(player: Player, needs: { [string]: number }): boolean
	for kind, count in needs do
		local available = 0
		if kind == "Burger" then
			available = InventoryService.StockCount(player, "Burger") + InventoryService.StockCount(player, "PerfectBurger")
		elseif kind == "Fries" then
			available = InventoryService.StockCount(player, "Fries") + InventoryService.StockCount(player, "PerfectFries")
		else
			available = InventoryService.StockCount(player, kind)
		end
		if available < count then
			return false
		end
	end
	return true
end

function InventoryService.ConsumeOrderStock(player: Player, needs: { [string]: number }): { string }?
	if not InventoryService.HasOrderStock(player, needs) then
		return nil
	end
	local consumed = {}
	for kind, count in needs do
		for _ = 1, count do
			local itemId = InventoryService.FindStock(player, kind)
			if not itemId or not InventoryService.RemoveStock(player, itemId, 1) then
				return nil
			end
			table.insert(consumed, itemId)
		end
	end
	return consumed
end

function InventoryService.MoveCookedToStock(player: Player, stockCapacity: number): number
	local moved = 0
	local inventory = InventoryService.GetInventory(player)
	local cookedIds = { "PerfectBurger", "Burger", "PerfectFries", "Fries" }
	for _, itemId in cookedIds do
		while (inventory[itemId] or 0) > 0 and InventoryService.StockUsed(player) < stockCapacity do
			if not InventoryService.Remove(player, itemId, 1) then
				break
			end
			if not InventoryService.AddStock(player, itemId, 1, stockCapacity) then
				InventoryService.Add(player, itemId, 1)
				break
			end
			moved += 1
		end
	end
	return moved
end

function InventoryService.IsRaw(itemId: string): boolean
	return RAW_ITEMS[itemId] == true
end

function InventoryService.IsCooked(itemId: string): boolean
	return COOKED_ITEMS[itemId] == true
end

function InventoryService.FillStock(player: Player, stockCapacity: number)
	local profile = profileOf(player)
	if not profile then
		return
	end
	ensureMaps(profile)
	local half = math.max(1, math.floor(stockCapacity / 2))
	profile.stock.Burger = half
	profile.stock.PerfectBurger = 0
	profile.stock.Fries = math.max(0, stockCapacity - half)
	profile.stock.PerfectFries = 0
	DataManager.MarkDirty(player)
end

return InventoryService

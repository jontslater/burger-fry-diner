-- Trash Can and Side Drop-Off Counter.
-- Trash Can: Trash Item [E] throws away one carried item, Clear All [F] empties your hands.
-- Drop-Off Counter: Set Down [E] puts one carried item on a free spot, Pick Up [F] takes
-- the most recently placed item back. Accepts every food item so full hands never deadlock.
-- Drop-off contents are per-player runtime state and are cleared when the player leaves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InventoryService = require(script.Parent.Parent.Core.InventoryService)
local UpgradeService = require(script.Parent.Parent.Core.UpgradeService)
local PlotService = require(script.Parent.PlotService)
local Visuals = require(script.Parent.Visuals)

local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local DropoffService = {}

DropoffService.Spots = 6

-- Order used when choosing which carried item to set down / trash first.
local ITEM_ORDER = {
	"Burger",
	"PerfectBurger",
	"Fries",
	"PerfectFries",
	"CookedPatty",
	"PerfectPatty",
	"RawPatty",
	"RawPotato",
}

local dropoffs: { [number]: { string } } = {}

local function itemsFor(player: Player): { string }
	local list = dropoffs[player.UserId]
	if not list then
		list = {}
		dropoffs[player.UserId] = list
	end
	return list
end

local function itemName(itemId: string): string
	local item = DinerConfig.Items[itemId]
	return if item then item.name else itemId
end

local function firstCarried(player: Player): string?
	for _, itemId in ITEM_ORDER do
		if InventoryService.Count(player, itemId) > 0 then
			return itemId
		end
	end
	-- Anything else that might be carried in the future.
	for itemId, count in InventoryService.GetInventory(player) do
		if count > 0 then
			return itemId
		end
	end
	return nil
end

local function itemModel(itemId: string): Model
	local perfect = string.find(itemId, "Perfect") ~= nil
	if itemId == "RawPatty" then
		return Visuals.PattyModel()
	elseif itemId == "RawPotato" then
		return Visuals.PotatoModel()
	elseif string.find(itemId, "Patty") then
		return Visuals.CookedPattyModel(perfect)
	elseif string.find(itemId, "Fries") then
		return Visuals.FriesModel(perfect)
	end
	return Visuals.BurgerModel(perfect)
end

local function stationPart(player: Player, name: string): BasePart?
	local plot = PlotService.GetPlot(player)
	if not plot then
		return nil
	end
	local part = plot:FindFirstChild(name, true)
	return if part and part:IsA("BasePart") then part else nil
end

local function setPromptText(part: BasePart?, promptName: string, text: string, enabled: boolean?)
	if not part then
		return
	end
	local prompt = part:FindFirstChild(promptName)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ActionText = text
		if enabled ~= nil then
			prompt.Enabled = enabled
		end
	end
end

local function refreshDropoffVisual(player: Player)
	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end
	local folder = plot:FindFirstChild("DropoffVisuals")
	local counter = stationPart(player, "DropoffCounter")
	if not folder or not counter then
		return
	end
	folder:ClearAllChildren()
	local list = itemsFor(player)
	local top = counter.Size.Y / 2
	for index, itemId in list do
		local col = (index - 1) % 3
		local row = math.floor((index - 1) / 3)
		local model = itemModel(itemId)
		model.Parent = folder
		local x = (col - 1) * 2.0
		local z = (row - 0.5) * 1.5
		local lift = if string.find(itemId, "Fries") then 0.45 elseif itemId == "RawPotato" then 0.4 else 0.35
		Visuals.SetModelCFrame(model, counter.CFrame * CFrame.new(x, top + lift, z))
	end
end

-- Updates prompt labels and item visuals for this player's Trash Can and Drop-Off Counter.
function DropoffService.Refresh(player: Player)
	local carried = InventoryService.CarryUsed(player)
	local nextItem = firstCarried(player)
	local list = itemsFor(player)

	local trash = stationPart(player, "TrashCan")
	if nextItem then
		setPromptText(trash, "TrashItem", "Trash " .. itemName(nextItem))
	else
		setPromptText(trash, "TrashItem", "Trash Item")
	end
	setPromptText(trash, "ClearAll", "Clear All (" .. tostring(carried) .. ")", carried > 1)

	local counter = stationPart(player, "DropoffCounter")
	if nextItem then
		setPromptText(counter, "DropoffSetDown", "Set Down " .. itemName(nextItem))
	else
		setPromptText(counter, "DropoffSetDown", "Set Down")
	end
	local topItem = list[#list]
	if topItem then
		setPromptText(counter, "DropoffPickUp", "Pick Up " .. itemName(topItem), true)
	else
		setPromptText(counter, "DropoffPickUp", "Pick Up", false)
	end

	refreshDropoffVisual(player)
end

function DropoffService.TrashOne(player: Player): (boolean, string)
	local itemId = firstCarried(player)
	if not itemId then
		DropoffService.Refresh(player)
		return false, "Hands are empty"
	end
	InventoryService.Remove(player, itemId, 1)
	DropoffService.Refresh(player)
	return true, "Trashed " .. itemName(itemId) .. "  ·  carrying " .. tostring(InventoryService.CarryUsed(player))
end

function DropoffService.TrashAll(player: Player): (boolean, string)
	local carried = InventoryService.CarryUsed(player)
	if carried <= 0 then
		DropoffService.Refresh(player)
		return false, "Hands are empty"
	end
	local inventory = InventoryService.GetInventory(player)
	local ids = {}
	for itemId, count in inventory do
		if count > 0 then
			table.insert(ids, itemId)
		end
	end
	for _, itemId in ids do
		InventoryService.Remove(player, itemId, inventory[itemId])
	end
	DropoffService.Refresh(player)
	return true, "Trashed everything (" .. tostring(carried) .. " item(s))  ·  hands empty"
end

function DropoffService.SetDown(player: Player): (boolean, string)
	local itemId = firstCarried(player)
	if not itemId then
		DropoffService.Refresh(player)
		return false, "Hands are empty"
	end
	local list = itemsFor(player)
	if #list >= DropoffService.Spots then
		return false, "Drop-off counter is full! Pick something up [F] first"
	end
	InventoryService.Remove(player, itemId, 1)
	table.insert(list, itemId)
	DropoffService.Refresh(player)
	return true,
		"Set down "
			.. itemName(itemId)
			.. "  ·  drop-off "
			.. tostring(#list)
			.. "/"
			.. tostring(DropoffService.Spots)
end

function DropoffService.PickUp(player: Player): (boolean, string)
	local list = itemsFor(player)
	local itemId = list[#list]
	if not itemId then
		DropoffService.Refresh(player)
		return false, "Nothing on the drop-off counter"
	end
	local stats = UpgradeService.GetStats(player)
	if InventoryService.CarryUsed(player) >= stats.carryCapacity then
		return false, "Hands full! Use something or trash it first"
	end
	if not InventoryService.Add(player, itemId, 1, stats.carryCapacity) then
		return false, "Hands full! Use something or trash it first"
	end
	table.remove(list, #list)
	DropoffService.Refresh(player)
	return true, "Picked up " .. itemName(itemId)
end

-- Player leaving: drop their drop-off contents and clear the counter visuals.
function DropoffService.Clear(player: Player)
	local plot = PlotService.GetPlot(player)
	if plot then
		local folder = plot:FindFirstChild("DropoffVisuals")
		if folder then
			folder:ClearAllChildren()
		end
	end
	dropoffs[player.UserId] = nil
end

return DropoffService

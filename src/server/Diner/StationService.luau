-- Binds plot ProximityPrompts to server-authoritative diner actions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CurrencyService = require(script.Parent.Parent.Core.CurrencyService)
local InventoryService = require(script.Parent.Parent.Core.InventoryService)
local UpgradeService = require(script.Parent.Parent.Core.UpgradeService)
local AntiExploit = require(script.Parent.Parent.Core.AntiExploit)
local PlotService = require(script.Parent.PlotService)
local PlotBuilder = require(script.Parent.PlotBuilder)
local CookService = require(script.Parent.CookService)
local PrepService = require(script.Parent.PrepService)
local CustomerService = require(script.Parent.CustomerService)
local OnboardingService = require(script.Parent.OnboardingService)
local DropoffService = require(script.Parent.DropoffService)

local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Net"))

local StationService = {}

local onChanged: ((Player) -> ())? = nil

function StationService.OnChanged(callback: (Player) -> ())
	onChanged = callback
end

local function notify(player: Player)
	if onChanged then
		onChanged(player)
	end
end

local function feedback(player: Player, text: string, kind: string?)
	Net.Event("Feedback"):FireClient(player, {
		kind = kind or "Info",
		text = text,
	})
end

local function plotFromPrompt(prompt: ProximityPrompt): Model?
	local current: Instance? = prompt.Parent
	while current and current ~= Workspace do
		if current:IsA("Model") and current:GetAttribute("PlotId") ~= nil then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function guard(player: Player, plot: Model, station: BasePart?): boolean
	if not PlotService.OwnsPlot(player, plot) then
		feedback(player, "That's not your diner!")
		return false
	end
	if station and not AntiExploit.IsNearPart(player, station, DinerConfig.InteractDistance) then
		AntiExploit.Reject(player, "too far from station")
		return false
	end
	return true
end

local function buyIngredient(player: Player, itemId: string)
	local item = DinerConfig.Items[itemId]
	if not item then
		return
	end
	local stats = UpgradeService.GetStats(player)
	if InventoryService.CarryUsed(player) >= stats.carryCapacity then
		feedback(player, "Hands full!")
		return
	end
	if not CurrencyService.Spend(player, item.buyCost, "Buy_" .. itemId) then
		feedback(player, "Not enough cash")
		return
	end
	if not InventoryService.Add(player, itemId, 1, stats.carryCapacity) then
		CurrencyService.Add(player, item.buyCost, "Refund")
		feedback(player, "Hands full!")
		return
	end
	OnboardingService.Advance(player, "BuyIngredient")
	feedback(player, "Got " .. item.name)
	notify(player)
end

local function heldFinished(player: Player): number
	local total = 0
	for _, itemId in { "Burger", "PerfectBurger", "Fries", "PerfectFries" } do
		total += InventoryService.Count(player, itemId)
	end
	return total
end

local function stockFood(player: Player, plot: Model)
	local stats = UpgradeService.GetStats(player)
	local capacity = stats.stockCapacity
	local usedBefore = InventoryService.StockUsed(player)
	local heldBefore = heldFinished(player)
	local moved = InventoryService.MoveCookedToStock(player, capacity)
	if moved <= 0 then
		if heldBefore <= 0 then
			if InventoryService.Count(player, "CookedPatty") + InventoryService.Count(player, "PerfectPatty") > 0 then
				feedback(player, "Assemble your cooked patty at the Prep Station first")
			elseif InventoryService.Count(player, "RawPatty") + InventoryService.Count(player, "RawPotato") > 0 then
				feedback(player, "Raw ingredients need cooking first")
			else
				feedback(player, "No finished food in your hands")
			end
		elseif usedBefore >= capacity then
			feedback(player, "All plates are full! Customers grab plated food automatically")
		else
			feedback(player, "Couldn't plate that food")
		end
		return
	end
	PlotBuilder.RefreshStock(plot, InventoryService.GetStock(player))
	OnboardingService.Advance(player, "Stock")
	-- Waiting NPC customers grab matching plated meals right away.
	local grabbed = CustomerService.AutoGrabPlates(player)
	local used = InventoryService.StockUsed(player)
	local left = heldFinished(player)
	if grabbed > 0 and used == 0 and left == 0 then
		-- The sale toast ("Customer grabbed ... +$X") already covers this; don't stack another popup.
		notify(player)
		return
	end
	local text = "Plated " .. tostring(moved) .. " meal(s)  ·  plates " .. tostring(used) .. "/" .. tostring(capacity)
	if left > 0 then
		text ..= "  ·  plates full, " .. tostring(left) .. " still in hand"
	end
	feedback(player, text, "Success")
	notify(player)
end

local function handlePrompt(prompt: ProximityPrompt, player: Player)
	if not AntiExploit.Allow(player, "Prompt", 8, 12) then
		return
	end
	local plot = plotFromPrompt(prompt)
	if not plot then
		return
	end
	local station = if prompt.Parent and prompt.Parent:IsA("BasePart") then prompt.Parent else nil
	if not guard(player, plot, station) then
		return
	end

	local name = prompt.Name
	if name == "BuyPatty" then
		buyIngredient(player, "RawPatty")
	elseif name == "BuyPotato" then
		buyIngredient(player, "RawPotato")
	elseif name == "CookBurger" or name == "CookFries" then
		local cookStation = if name == "CookBurger" then "Grill" else "Fryer"
		local wasReady = CookService.HasReady(player, cookStation)
		local ok, message = CookService.Start(player, cookStation)
		if wasReady then
			-- Grabbing finished food off the station: always tell the player the result.
			feedback(player, message, if ok then "Success" else "Info")
			if ok then
				notify(player)
			end
		elseif not ok then
			feedback(player, message)
		end
	elseif name == "PrepBurger" then
		local ok, message = PrepService.Interact(player)
		feedback(player, message, if ok then "Success" else "Info")
		if ok then
			notify(player)
		end
	elseif name == "StockFood" then
		stockFood(player, plot)
	elseif name == "ServeDriveThru" then
		local ok, message = CustomerService.TryServe(player, true)
		if not ok then
			feedback(player, message)
		else
			notify(player)
		end
	elseif name == "OpenUpgrades" then
		Net.Event("OpenUpgrades"):FireClient(player)
	elseif name == "TrashItem" or name == "ClearAll" then
		local ok, message
		if name == "TrashItem" then
			ok, message = DropoffService.TrashOne(player)
		else
			ok, message = DropoffService.TrashAll(player)
		end
		feedback(player, message, if ok then "Success" else "Info")
		if ok then
			notify(player)
		end
	elseif name == "DropoffSetDown" or name == "DropoffPickUp" then
		local ok, message
		if name == "DropoffSetDown" then
			ok, message = DropoffService.SetDown(player)
		else
			ok, message = DropoffService.PickUp(player)
		end
		feedback(player, message, if ok then "Success" else "Info")
		if ok then
			notify(player)
		end
	end
end

function StationService.BindWorld()
	local world = Workspace:WaitForChild("DinerWorld")
	local plots = world:WaitForChild("Plots")
	for _, plot in plots:GetChildren() do
		if plot:IsA("Model") then
			for _, inst in plot:GetDescendants() do
				-- Manual counter serving is gone; drop any stale prompt left in a saved place.
				if inst:IsA("ProximityPrompt") and inst.Name == "ServeCustomer" then
					inst:Destroy()
				elseif inst:IsA("ProximityPrompt") then
					inst.Triggered:Connect(function(player)
						handlePrompt(inst, player)
					end)
				end
			end
		end
	end
end

function StationService.RefreshPlot(player: Player)
	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end
	local stats = UpgradeService.GetStats(player)
	PlotBuilder.SetDriveThruVisible(plot, stats.driveThruUnlocked)
	PlotBuilder.SetDecorLevel(plot, stats.decorLevel)
	PlotBuilder.RefreshStock(plot, InventoryService.GetStock(player))
	PlotBuilder.SetOwnerLabel(plot, player.DisplayName .. "'s Diner", player:GetAttribute("Pass_VIP") == true)
	DropoffService.Refresh(player)
end

return StationService

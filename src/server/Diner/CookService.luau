-- Server-authoritative cook sessions with timing-bar validation.
-- Flow: start cook -> timing bar -> food finishes and stays ON the station as
-- "ready" -> player grabs it off the station into their hands (inventory).
-- Grill: RawPatty -> CookedPatty / PerfectPatty (assembled into a burger at the Prep Station).
-- Fryer: RawPotato -> Fries / PerfectFries (goes straight onto the Serving Counter plates).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataManager = require(script.Parent.Parent.Core.DataManager)
local InventoryService = require(script.Parent.Parent.Core.InventoryService)
local UpgradeService = require(script.Parent.Parent.Core.UpgradeService)
local AntiExploit = require(script.Parent.Parent.Core.AntiExploit)
local OnboardingService = require(script.Parent.OnboardingService)
local PlotService = require(script.Parent.PlotService)
local PlotBuilder = require(script.Parent.PlotBuilder)
local Visuals = require(script.Parent.Visuals)

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Net"))
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local CookService = {}

local STATIONS = { "Grill", "Fryer" }

local sessions: { [number]: any } = {}
-- ready[userId][station] = { items = { [itemId] = count }, batch = number }
local ready: { [number]: { [string]: any } } = {}
local onFinished: ((Player, boolean, string) -> ())? = nil
local onCollected: ((Player, string) -> ())? = nil

function CookService.OnFinished(callback: (Player, boolean, string) -> ())
	onFinished = callback
end

function CookService.OnCollected(callback: (Player, string) -> ())
	onCollected = callback
end

local function stationLabel(station: string): string
	return if station == "Grill" then "Grill" else "Fryer"
end

local function readyName(station: string, items: { [string]: number }): string
	if station == "Grill" then
		return if (items.PerfectPatty or 0) > 0 then "Perfect Patty" else "Patty"
	end
	return if (items.PerfectFries or 0) > 0 then "Perfect Fries" else "Fries"
end

local function readyCount(entry: any): number
	local total = 0
	for _, count in entry.items do
		total += count
	end
	return total
end

local function getReady(player: Player, station: string): any?
	local byStation = ready[player.UserId]
	return if byStation then byStation[station] else nil
end

local function stationPart(player: Player, station: string): BasePart?
	local plot = PlotService.GetPlot(player)
	if not plot then
		return nil
	end
	return PlotBuilder.GetStation(plot, station)
end

-- Prompt text mirrors the station state so players always know what E does.
local function refreshPrompt(player: Player, station: string)
	local part = stationPart(player, station)
	if not part then
		return
	end
	local promptName = if station == "Grill" then "CookBurger" else "CookFries"
	local prompt = part:FindFirstChild(promptName)
	if not (prompt and prompt:IsA("ProximityPrompt")) then
		return
	end
	local entry = getReady(player, station)
	local session = sessions[player.UserId]
	if entry then
		prompt.ActionText = "READY! Grab " .. readyName(station, entry.items)
	elseif session and session.station == station then
		prompt.ActionText = "Cooking..."
	else
		prompt.ActionText = if station == "Grill" then "Cook Patty" else "Cook Fries"
	end
end

local function setTimer(player: Player, station: string, mode: string, text: string, progress: number?)
	local part = stationPart(player, station)
	if part then
		Visuals.SetCookTimer(part, mode, text, progress)
	end
end

local function showReadyFood(player: Player, station: string, entry: any?)
	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end
	local folder = plot:FindFirstChild("ReadyFood")
	if not folder then
		return
	end
	local existing = folder:FindFirstChild(station)
	if existing then
		existing:Destroy()
	end
	if not entry then
		return
	end
	local part = PlotBuilder.GetStation(plot, station)
	if not part then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = station
	holder.Parent = folder
	local top = part.Position.Y + part.Size.Y / 2
	local index = 0
	for itemId, count in entry.items do
		for _ = 1, count do
			local perfect = string.find(itemId, "Perfect") ~= nil
			local model: Model
			if string.find(itemId, "Fries") then
				model = Visuals.FriesModel(perfect)
			elseif string.find(itemId, "Patty") then
				model = Visuals.CookedPattyModel(perfect)
			else
				model = Visuals.BurgerModel(perfect)
			end
			model.Parent = holder
			local spread = (index - (readyCount(entry) - 1) / 2) * 1.1
			local pos = Vector3.new(part.Position.X + spread, top + 0.35, part.Position.Z)
			Visuals.SetModelCFrame(model, CFrame.new(pos) * (part.CFrame - part.CFrame.Position))
			index += 1
		end
	end
end

local function refreshStation(player: Player, station: string)
	local entry = getReady(player, station)
	local session = sessions[player.UserId]
	if entry then
		setTimer(player, station, "ready", "READY! Grab " .. readyName(station, entry.items), 1)
	elseif session and session.station == station then
		local remaining = math.max(0, session.timeout - (os.clock() - session.startedAt))
		local progress = math.clamp((os.clock() - session.startedAt) / session.timeout, 0, 1)
		setTimer(player, station, "cooking", string.format("Cooking %.1fs", remaining), progress)
	else
		setTimer(player, station, "idle", "", 0)
	end
	refreshPrompt(player, station)
end

local function finish(player: Player, perfect: boolean)
	local session = sessions[player.UserId]
	if not session then
		return
	end
	sessions[player.UserId] = nil

	local station = session.station
	local items: { [string]: number } = {}
	if station == "Grill" then
		items[if perfect then "PerfectPatty" else "CookedPatty"] = 1
	else
		items[if perfect then "PerfectFries" else "Fries"] = session.batch
	end

	-- Food stays on the station until the player grabs it.
	local byStation = ready[player.UserId]
	if not byStation then
		byStation = {}
		ready[player.UserId] = byStation
	end
	local entry = { items = items, batch = session.batch }
	byStation[station] = entry

	showReadyFood(player, station, entry)
	refreshStation(player, station)

	if onFinished then
		onFinished(player, perfect, station)
	end
end

function CookService.Cancel(player: Player, refund: boolean)
	local session = sessions[player.UserId]
	if not session then
		return
	end
	sessions[player.UserId] = nil
	if refund then
		local stats = UpgradeService.GetStats(player)
		if session.station == "Grill" then
			InventoryService.Add(player, "RawPatty", 1, stats.carryCapacity + 2)
		else
			InventoryService.Add(player, "RawPotato", session.batch, stats.carryCapacity + 2)
		end
	end
	Net.Event("CookCancelled"):FireClient(player)
	refreshStation(player, session.station)
end

function CookService.IsCooking(player: Player): boolean
	return sessions[player.UserId] ~= nil
end

function CookService.HasReady(player: Player, station: string): boolean
	return getReady(player, station) ~= nil
end

function CookService.IsCookingAt(player: Player, station: string): boolean
	local session = sessions[player.UserId]
	return session ~= nil and session.station == station
end

function CookService.RemainingText(player: Player): string
	local session = sessions[player.UserId]
	if not session then
		return ""
	end
	local remaining = math.max(0, session.timeout - (os.clock() - session.startedAt))
	return string.format("%s is cooking: %.1fs left", stationLabel(session.station), remaining)
end

-- Grab finished food off the station into the player's hands.
function CookService.Collect(player: Player, station: string): (boolean, string)
	local entry = getReady(player, station)
	if not entry then
		return false, "Nothing ready"
	end
	local stats = UpgradeService.GetStats(player)
	local picked = 0
	-- Prefer perfect items first.
	local order = if station == "Grill" then { "PerfectPatty", "CookedPatty" } else { "PerfectFries", "Fries" }
	for _, itemId in order do
		while (entry.items[itemId] or 0) > 0 and InventoryService.CarryUsed(player) < stats.carryCapacity do
			if not InventoryService.Add(player, itemId, 1, stats.carryCapacity) then
				break
			end
			entry.items[itemId] -= 1
			picked += 1
		end
	end

	if picked == 0 then
		return false, if station == "Grill"
			then "Hands full! Assemble a patty at the Prep Station first"
			else "Hands full! Plate some food on the Serving Counter first"
	end

	OnboardingService.Advance(player, "Cook")

	local left = readyCount(entry)
	if left <= 0 then
		local byStation = ready[player.UserId]
		if byStation then
			byStation[station] = nil
		end
		showReadyFood(player, station, nil)
	else
		showReadyFood(player, station, entry)
	end
	refreshStation(player, station)

	if onCollected then
		onCollected(player, station)
	end

	local name = if station == "Grill" then "patty" else "fries"
	if left > 0 then
		return true, "Grabbed " .. picked .. " " .. name .. ", hands full (" .. left .. " still on the " .. stationLabel(station) .. ")"
	end
	if picked > 1 then
		return true, "Grabbed " .. tostring(picked) .. " " .. name
	end
	return true, "Grabbed the " .. name
end

function CookService.Start(player: Player, station: string): (boolean, string)
	if getReady(player, station) then
		return CookService.Collect(player, station)
	end
	if sessions[player.UserId] then
		return false, CookService.RemainingText(player)
	end
	if not DataManager.IsLoaded(player) then
		return false, "Not ready"
	end

	local stats = UpgradeService.GetStats(player)
	local batch = 1
	local timeout = stats.grillTime
	if station == "Grill" then
		if InventoryService.Count(player, "RawPatty") < 1 then
			return false, "Need a raw patty"
		end
		if InventoryService.CarryUsed(player) >= stats.carryCapacity then
			-- cooking replaces the raw item, so allow if we will remove one first
		end
		InventoryService.Remove(player, "RawPatty", 1)
	elseif station == "Fryer" then
		batch = math.min(stats.fryerBatch, InventoryService.Count(player, "RawPotato"))
		if batch < 1 then
			return false, "Need a potato"
		end
		timeout = stats.fryerTime
		InventoryService.Remove(player, "RawPotato", batch)
	else
		return false, "Unknown station"
	end

	local session = {
		id = HttpService:GenerateGUID(false),
		station = station,
		startedAt = os.clock(),
		timeout = timeout + 1.6,
		period = DinerConfig.Cook.Period,
		batch = batch,
	}
	sessions[player.UserId] = session

	Net.Event("CookStarted"):FireClient(player, {
		sessionId = session.id,
		station = station,
		period = session.period,
		greenMin = DinerConfig.Cook.GreenMin,
		greenMax = DinerConfig.Cook.GreenMax,
		timeout = session.timeout,
		batch = batch,
	})

	refreshStation(player, station)

	task.delay(session.timeout, function()
		local current = sessions[player.UserId]
		if current and current.id == session.id then
			finish(player, false)
		end
	end)

	return true, "Cooking"
end

function CookService.HandleHit(player: Player, sessionId: any)
	if not AntiExploit.Allow(player, "CookHit", 6, 8) then
		return
	end
	if not AntiExploit.IsString(sessionId, 64) then
		AntiExploit.Reject(player, "bad cook session id")
		return
	end
	local session = sessions[player.UserId]
	if not session or session.id ~= sessionId then
		return
	end

	local elapsed = os.clock() - session.startedAt
	if elapsed < 0.15 or elapsed > session.timeout then
		finish(player, false)
		return
	end

	local marker = DinerConfig.MarkerAt(elapsed, session.period)
	local grace = DinerConfig.Cook.LatencyGrace
	local perfect = marker >= (DinerConfig.Cook.GreenMin - grace) and marker <= (DinerConfig.Cook.GreenMax + grace)
	finish(player, perfect)
end

-- Player leaving: refund in-progress raw items and bank ready food into inventory
-- so nothing is lost, and clear the station visuals for the next owner.
function CookService.Clear(player: Player)
	CookService.Cancel(player, true)
	local byStation = ready[player.UserId]
	if byStation then
		for _, station in STATIONS do
			local entry = byStation[station]
			if entry then
				for itemId, count in entry.items do
					if count > 0 then
						InventoryService.Add(player, itemId, count)
					end
				end
			end
			showReadyFood(player, station, nil)
		end
		ready[player.UserId] = nil
	end
	for _, station in STATIONS do
		local part = stationPart(player, station)
		if part then
			Visuals.SetCookTimer(part, "idle", "", 0)
			local promptName = if station == "Grill" then "CookBurger" else "CookFries"
			local prompt = part:FindFirstChild(promptName)
			if prompt and prompt:IsA("ProximityPrompt") then
				prompt.ActionText = if station == "Grill" then "Cook Patty" else "Cook Fries"
			end
		end
		showReadyFood(player, station, nil)
	end
end

-- Live countdown on every cooking station.
local accum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.1 then
		return
	end
	accum = 0
	for userId, session in sessions do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			local remaining = math.max(0, session.timeout - (os.clock() - session.startedAt))
			local progress = math.clamp((os.clock() - session.startedAt) / session.timeout, 0, 1)
			setTimer(player, session.station, "cooking", string.format("Cooking %.1fs", remaining), progress)
		end
	end
end)

return CookService

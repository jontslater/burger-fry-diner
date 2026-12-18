-- Server-authoritative cook sessions with timing-bar validation.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataManager = require(script.Parent.Parent.Core.DataManager)
local InventoryService = require(script.Parent.Parent.Core.InventoryService)
local UpgradeService = require(script.Parent.Parent.Core.UpgradeService)
local AntiExploit = require(script.Parent.Parent.Core.AntiExploit)
local OnboardingService = require(script.Parent.OnboardingService)

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Net"))
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local CookService = {}

local sessions: { [number]: any } = {}
local onFinished: ((Player, boolean, string) -> ())? = nil

function CookService.OnFinished(callback: (Player, boolean, string) -> ())
	onFinished = callback
end

local function finish(player: Player, perfect: boolean)
	local session = sessions[player.UserId]
	if not session then
		return
	end
	sessions[player.UserId] = nil

	local awarded = 0
	if session.station == "Grill" then
		local itemId = if perfect then "PerfectBurger" else "Burger"
		-- Cooking already consumed the raw item, so award the result even if hands are full.
		if InventoryService.Add(player, itemId, 1) then
			awarded = 1
		end
	else
		local itemId = if perfect then "PerfectFries" else "Fries"
		for _ = 1, session.batch do
			if InventoryService.Add(player, itemId, 1) then
				awarded += 1
			end
		end
	end

	if awarded > 0 then
		OnboardingService.Advance(player, "Cook")
	end

	if onFinished then
		onFinished(player, perfect and awarded > 0, session.station)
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
end

function CookService.IsCooking(player: Player): boolean
	return sessions[player.UserId] ~= nil
end

function CookService.Start(player: Player, station: string): (boolean, string)
	if sessions[player.UserId] then
		return false, "Already cooking"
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

function CookService.Clear(player: Player)
	CookService.Cancel(player, true)
end

return CookService

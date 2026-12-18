-- Lightweight AnalyticsService wrapper. Studio and unpublished places often
-- cannot emit analytics, so every call is pcall-guarded.
local Analytics = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local AnalyticsService = {}

local onboardingSeen: { [number]: { [string]: boolean } } = {}

local FUNNEL = {
	Joined = 1,
	BoughtIngredient = 2,
	Cooked = 3,
	Stocked = 4,
	FirstSale = 5,
	FirstUpgrade = 6,
	TierUp = 7,
}

local function safe(label: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok and not RunService:IsStudio() then
		warn("[AnalyticsService] " .. label .. " failed: " .. tostring(err))
	end
end

function AnalyticsService.Funnel(player: Player, stepName: string)
	local step = FUNNEL[stepName]
	if not step then
		return
	end
	local seen = onboardingSeen[player.UserId]
	if not seen then
		seen = {}
		onboardingSeen[player.UserId] = seen
	end
	if seen[stepName] then
		return
	end
	seen[stepName] = true

	safe("funnel", function()
		Analytics:LogOnboardingFunnelStepEvent(player, step, stepName)
	end)
end

function AnalyticsService.Custom(player: Player, eventName: string, value: number?)
	safe("custom", function()
		Analytics:LogCustomEvent(player, eventName, value or 1)
	end)
end

function AnalyticsService.Economy(player: Player, flow: string, amount: number, endingBalance: number, sku: string)
	safe("economy", function()
		local flowType = if flow == "Sink"
			then Enum.AnalyticsEconomyFlowType.Sink
			else Enum.AnalyticsEconomyFlowType.Source
		Analytics:LogEconomyEvent(
			player,
			flowType,
			"Cash",
			amount,
			endingBalance,
			Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
			sku
		)
	end)
end

function AnalyticsService.Clear(player: Player)
	onboardingSeen[player.UserId] = nil
end

return AnalyticsService

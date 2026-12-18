-- Tracks the first-session objective steps for each player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataManager = require(script.Parent.Parent.Core.DataManager)
local AnalyticsService = require(script.Parent.Parent.Core.AnalyticsService)
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local OnboardingService = {}

local STEP_BY_ACTION = {
	BuyIngredient = 1,
	Cook = 2,
	Stock = 3,
	Serve = 4,
	Upgrade = 5,
}

function OnboardingService.GetStep(player: Player): number
	local profile = DataManager.GetProfile(player)
	if not profile then
		return 1
	end
	return profile.onboardingStep or 1
end

function OnboardingService.Advance(player: Player, action: string)
	local profile = DataManager.GetProfile(player)
	if not profile then
		return
	end
	local needed = STEP_BY_ACTION[action]
	if not needed then
		return
	end
	local current = profile.onboardingStep or 1
	if current == needed then
		profile.onboardingStep = math.min(6, current + 1)
		DataManager.MarkDirty(player)
	end

	if action == "BuyIngredient" then
		AnalyticsService.Funnel(player, "BoughtIngredient")
	elseif action == "Cook" then
		AnalyticsService.Funnel(player, "Cooked")
	elseif action == "Stock" then
		AnalyticsService.Funnel(player, "Stocked")
	elseif action == "Serve" then
		AnalyticsService.Funnel(player, "FirstSale")
	elseif action == "Upgrade" then
		AnalyticsService.Funnel(player, "FirstUpgrade")
	end
end

function OnboardingService.GetInfo(player: Player)
	local step = OnboardingService.GetStep(player)
	return DinerConfig.Onboarding[step] or DinerConfig.Onboarding[6]
end

return OnboardingService

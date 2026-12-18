-- Burger & Fry Diner server bootstrap.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Core"):WaitForChild("Net"))
local DinerConfig = require(Shared:WaitForChild("Config"):WaitForChild("DinerConfig"))

local DataManager = require(script.Parent.Core.DataManager)
local MonetizationService = require(script.Parent.Core.MonetizationService)
local WorldBuilder = require(script.Parent.Diner.WorldBuilder)
local DinerService = require(script.Parent.Diner.DinerService)

Net.Init()

DataManager.Init({
	storeName = DinerConfig.StoreName,
	template = DinerConfig.DefaultProfile,
	migrate = function(data)
		if (data.version or 1) < 2 then
			-- v2 inserted the Prep Station step, shifting Stock/Serve/Upgrade/Done up by one.
			if typeof(data.onboardingStep) == "number" and data.onboardingStep >= 3 then
				data.onboardingStep = math.min(7, data.onboardingStep + 1)
			end
		end
		if (data.version or 1) < 3 then
			-- v3 removed the manual "Serve [F]" step (customers now grab plated food
			-- themselves). Old: 5 Serve, 6 Upgrade, 7 Done -> new: 5 Upgrade, 6 Done.
			if typeof(data.onboardingStep) == "number" and data.onboardingStep >= 5 then
				data.onboardingStep = math.min(6, data.onboardingStep - 1)
			end
		end
		data.version = DinerConfig.ProfileVersion
		return data
	end,
	offlineEarnings = DinerService.OfflineEarnings,
})

MonetizationService.Init()
WorldBuilder.Build()
DinerService.Init()

print("[Tehchno Studios] Burger & Fry Diner server ready")

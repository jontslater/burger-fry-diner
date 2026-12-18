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
		data.version = DinerConfig.ProfileVersion
		return data
	end,
	offlineEarnings = DinerService.OfflineEarnings,
})

MonetizationService.Init()
WorldBuilder.Build()
DinerService.Init()

print("[Tehchno Studios] Burger & Fry Diner server ready")

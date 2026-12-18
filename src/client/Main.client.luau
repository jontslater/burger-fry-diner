-- Burger & Fry Diner client bootstrap.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Core"):WaitForChild("Net"))

local Hud = require(script.Parent.Diner.Hud)
local TimingBar = require(script.Parent.Diner.TimingBar)
local Onboarding = require(script.Parent.Diner.Onboarding)
local Feedback = require(script.Parent.Diner.Feedback)

Net.Wait()

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = Hud.Mount(playerGui)
TimingBar.Mount(gui)
Feedback.Mount(gui)
Onboarding.Start()

Net.Event("PlayerState").OnClientEvent:Connect(function(state)
	if typeof(state) ~= "table" then
		return
	end
	Hud.ApplyState(state)
	Onboarding.SetStep(state.onboardingStep or 1)
end)

Net.Event("CookStarted").OnClientEvent:Connect(function(payload)
	if typeof(payload) == "table" then
		TimingBar.Start(payload)
	end
end)

Net.Event("CookCancelled").OnClientEvent:Connect(function()
	TimingBar.Cancel()
end)

Net.Event("Feedback").OnClientEvent:Connect(function(payload)
	if typeof(payload) == "table" then
		Feedback.Show(tostring(payload.text or ""), payload.kind)
	end
end)

Net.Event("OpenUpgrades").OnClientEvent:Connect(function()
	Hud.OpenUpgrades()
end)

-- The first snapshot can race profile load, so retry until the server answers.
local gotState = false
Net.Event("PlayerState").OnClientEvent:Connect(function()
	gotState = true
end)

task.spawn(function()
	for _ = 1, 20 do
		if gotState then
			return
		end
		Net.Event("RequestState"):FireServer()
		task.wait(0.4)
	end
end)

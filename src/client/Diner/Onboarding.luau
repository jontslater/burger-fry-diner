-- Client-only glowing beam and arrow that walk new players through the first sale.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local Onboarding = {}

local beam: Beam? = nil
local a0: Attachment? = nil
local a1: Attachment? = nil
local arrow: Part? = nil
local targetPart: BasePart? = nil
local step = 1
local conn: RBXScriptConnection? = nil

local function localPlot(): Model?
	local plotId = Players.LocalPlayer:GetAttribute("PlotId")
	if typeof(plotId) ~= "number" then
		return nil
	end
	local world = Workspace:FindFirstChild("DinerWorld")
	if not world then
		return nil
	end
	local plots = world:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	local plot = plots:FindFirstChild("Plot_" .. plotId)
	if plot and plot:IsA("Model") then
		return plot
	end
	return nil
end

local function findTarget(name: string?): BasePart?
	if not name then
		return nil
	end
	local plot = localPlot()
	if not plot then
		return nil
	end
	local found = plot:FindFirstChild(name, true)
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

local function ensureVisuals()
	local character = Players.LocalPlayer.Character
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end

	if not a0 or a0.Parent ~= root then
		if a0 then
			a0:Destroy()
		end
		a0 = Instance.new("Attachment")
		a0.Name = "OnboardA0"
		a0.Parent = root
	end

	if not arrow then
		arrow = Instance.new("Part")
		arrow.Name = "OnboardArrow"
		arrow.Anchored = true
		arrow.CanCollide = false
		arrow.Material = Enum.Material.Neon
		arrow.Color = Color3.fromRGB(255, 220, 70)
		arrow.Size = Vector3.new(1.4, 1.4, 1.4)
		arrow.Shape = Enum.PartType.Ball
		arrow.Parent = Workspace
		a1 = Instance.new("Attachment")
		a1.Parent = arrow
	end

	if not beam and a0 and a1 then
		beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = 0.35
		beam.Width1 = 0.35
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90))
		beam.LightEmission = 1
		beam.Parent = arrow
	end
end

function Onboarding.SetStep(nextStep: number)
	step = nextStep
	local info = DinerConfig.Onboarding[step]
	targetPart = if info then findTarget(info.target) else nil
	local visible = targetPart ~= nil and step < (DinerConfig.OnboardingLast or 7)
	if arrow then
		arrow.Transparency = if visible then 0 else 1
	end
	if beam then
		beam.Enabled = visible
	end
end

function Onboarding.Start()
	if conn then
		return
	end
	conn = RunService.RenderStepped:Connect(function()
		ensureVisuals()
		if not targetPart or not targetPart.Parent then
			local info = DinerConfig.Onboarding[step]
			targetPart = if info then findTarget(info.target) else nil
		end
		if arrow and targetPart then
			local bob = math.sin(os.clock() * 4) * 0.4
			arrow.CFrame = CFrame.new(targetPart.Position + Vector3.new(0, targetPart.Size.Y / 2 + 2.4 + bob, 0))
			arrow.Transparency = if step < (DinerConfig.OnboardingLast or 7) then 0 else 1
		elseif arrow then
			arrow.Transparency = 1
		end
	end)
end

return Onboarding

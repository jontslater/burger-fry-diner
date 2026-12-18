-- Floating sale / perfect / info popups.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Feedback = {}

local gui: ScreenGui? = nil

function Feedback.Mount(parent: ScreenGui)
	gui = parent
end

function Feedback.Show(text: string, kind: string?)
	if not gui then
		return
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.38)
	label.Size = UDim2.fromOffset(420, 54)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextStrokeTransparency = 0.3
	if kind == "Perfect" then
		label.TextColor3 = Color3.fromRGB(255, 220, 70)
	elseif kind == "Sale" or kind == "Success" then
		label.TextColor3 = Color3.fromRGB(120, 255, 150)
	else
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
	label.Parent = gui

	local tween = TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.28),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		label:Destroy()
	end)
end

function Feedback.PlayerGui(): PlayerGui
	return Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
end

return Feedback

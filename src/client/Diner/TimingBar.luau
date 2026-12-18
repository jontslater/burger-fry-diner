-- Snappy cooking timing bar. Server recomputes the marker from elapsed time.
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Core"):WaitForChild("Net"))
local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local TimingBar = {}

local root: Frame? = nil
local marker: Frame? = nil
local active = false
local sessionId: string? = nil
local startedAt = 0
local period = 1.15
local timeout = 4
local conn: RBXScriptConnection? = nil
local inputConn: RBXScriptConnection? = nil

local function stop()
	active = false
	sessionId = nil
	if root then
		root.Visible = false
	end
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if inputConn then
		inputConn:Disconnect()
		inputConn = nil
	end
end

local function hit()
	if not active or not sessionId then
		return
	end
	local id = sessionId
	stop()
	Net.Event("CookHit"):FireServer(id)
end

function TimingBar.Mount(parent: ScreenGui)
	local frame = Instance.new("Frame")
	frame.Name = "TimingBar"
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0.5, 0, 1, -28)
	frame.Size = UDim2.fromOffset(420, 78)
	frame.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	frame.BackgroundTransparency = 0.08
	frame.Visible = false
	frame.Parent = parent
	root = frame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(12, 6)
	title.Size = UDim2.new(1, -24, 0, 22)
	title.Font = Enum.Font.FredokaOne
	title.Text = "Tap the green zone!"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextScaled = true
	title.Parent = frame

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.fromOffset(16, 38)
	bar.Size = UDim2.new(1, -32, 0, 24)
	bar.BackgroundColor3 = Color3.fromRGB(60, 64, 78)
	bar.Parent = frame
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 8)
	barCorner.Parent = bar

	local green = Instance.new("Frame")
	green.Name = "Green"
	green.BackgroundColor3 = Color3.fromRGB(80, 210, 110)
	green.BorderSizePixel = 0
	green.Parent = bar
	local greenCorner = Instance.new("UICorner")
	greenCorner.CornerRadius = UDim.new(0, 8)
	greenCorner.Parent = green

	local needle = Instance.new("Frame")
	needle.Name = "Marker"
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Size = UDim2.fromOffset(8, 32)
	needle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	needle.Parent = bar
	marker = needle

	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			hit()
		end
	end)

	TimingBar._green = green
end

function TimingBar.Start(payload)
	if not root or not marker then
		return
	end
	stop()
	active = true
	sessionId = payload.sessionId
	startedAt = os.clock()
	period = payload.period or DinerConfig.Cook.Period
	timeout = payload.timeout or 5
	root.Visible = true

	local green = TimingBar._green
	if green then
		green.Position = UDim2.fromScale(payload.greenMin or DinerConfig.Cook.GreenMin, 0)
		green.Size = UDim2.fromScale((payload.greenMax or DinerConfig.Cook.GreenMax) - (payload.greenMin or DinerConfig.Cook.GreenMin), 1)
	end

	conn = RunService.RenderStepped:Connect(function()
		if not active or not marker then
			return
		end
		local elapsed = os.clock() - startedAt
		if elapsed >= timeout then
			stop()
			return
		end
		local x = DinerConfig.MarkerAt(elapsed, period)
		marker.Position = UDim2.fromScale(x, 0.5)
	end)

	inputConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			hit()
		end
	end)
end

function TimingBar.Cancel()
	stop()
end

return TimingBar

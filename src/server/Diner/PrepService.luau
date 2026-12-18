-- Prep Station: assemble a cooked patty into a full burger.
-- Flow: hold CookedPatty / PerfectPatty -> Assemble (short timer with the shared
-- floating progress bar, burger builds up layer by layer on the cutting board)
-- -> burger stays on the board with a green "READY! Grab Burger" prompt until
-- the player grabs it. Buns and toppings are always stocked here.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local InventoryService = require(script.Parent.Parent.Core.InventoryService)
local UpgradeService = require(script.Parent.Parent.Core.UpgradeService)
local OnboardingService = require(script.Parent.OnboardingService)
local PlotService = require(script.Parent.PlotService)
local PlotBuilder = require(script.Parent.PlotBuilder)
local Visuals = require(script.Parent.Visuals)

local DinerConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DinerConfig"))

local PrepService = {}

local ASSEMBLE_TIME = DinerConfig.Prep.AssembleTime

type PrepState = {
	phase: string, -- "assembling" | "ready"
	perfect: boolean,
	startedAt: number,
	id: string,
	layers: number,
}

local states: { [number]: PrepState } = {}
local onChanged: ((Player) -> ())? = nil

function PrepService.OnChanged(callback: (Player) -> ())
	onChanged = callback
end

local function changed(player: Player)
	if onChanged then
		onChanged(player)
	end
end

local function stationPart(player: Player): BasePart?
	local plot = PlotService.GetPlot(player)
	if not plot then
		return nil
	end
	return PlotBuilder.GetStation(plot, "PrepStation")
end

local function burgerName(perfect: boolean): string
	return if perfect then "Perfect Burger" else "Burger"
end

local function setTimer(player: Player, mode: string, text: string, progress: number?)
	local part = stationPart(player)
	if part then
		Visuals.SetCookTimer(part, mode, text, progress)
	end
end

local function setPrompt(player: Player, text: string)
	local part = stationPart(player)
	if not part then
		return
	end
	local prompt = part:FindFirstChild("PrepBurger")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ActionText = text
	end
end

local function foodFolder(player: Player): Folder?
	local plot = PlotService.GetPlot(player)
	if not plot then
		return nil
	end
	local folder = plot:FindFirstChild("ReadyFood")
	return if folder and folder:IsA("Folder") then folder else nil
end

local function clearFood(player: Player)
	local folder = foodFolder(player)
	local existing = folder and folder:FindFirstChild("Prep")
	if existing then
		existing:Destroy()
	end
end

-- Board top: station top + steel top (0.12) + board (0.16).
local function boardCFrame(part: BasePart): CFrame
	return part.CFrame * CFrame.new(0, part.Size.Y / 2 + 0.28, -0.1)
end

local function place(model: Model, part: BasePart, lift: number)
	Visuals.SetModelCFrame(model, boardCFrame(part) * CFrame.new(0, lift, 0))
end

-- layers: 1 = patty on bottom bun, 2 = + cheese/lettuce, 3 = + tomato, 4 = full burger
local function showBuild(player: Player, state: PrepState, layers: number)
	local folder = foodFolder(player)
	local part = stationPart(player)
	if not folder or not part then
		return
	end
	clearFood(player)
	local holder = Instance.new("Model")
	holder.Name = "Prep"
	holder.Parent = folder

	if layers >= 4 then
		local burger = Visuals.BurgerModel(state.perfect)
		burger.Parent = holder
		place(burger, part, 0.4)
		return
	end

	local base = Visuals.CookedPattyModel(state.perfect, true)
	base.Parent = holder
	place(base, part, 0.32)
	if layers >= 2 then
		local cheese = Visuals.Part({
			Name = "Cheese",
			Size = Vector3.new(1.15, 0.06, 1.15),
			Color = Color3.fromRGB(255, 196, 48),
			CFrame = boardCFrame(part) * CFrame.new(0, 0.62, 0) * CFrame.Angles(0, math.rad(20), 0),
			Parent = holder,
			CanCollide = false,
		})
		cheese.CanQuery = false
		local lettuce = Visuals.Part({
			Name = "Lettuce",
			Size = Vector3.new(0.1, 1.42, 1.42),
			Color = Color3.fromRGB(92, 186, 78),
			Parent = holder,
			CanCollide = false,
		})
		lettuce.Shape = Enum.PartType.Cylinder
		lettuce.CFrame = boardCFrame(part) * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(90))
	end
	if layers >= 3 then
		for i = 1, 3 do
			local tomato = Visuals.Part({
				Name = "Tomato",
				Size = Vector3.new(0.42, 0.1, 0.42),
				Color = Color3.fromRGB(222, 64, 58),
				Parent = holder,
				CanCollide = false,
			})
			tomato.Shape = Enum.PartType.Cylinder
			local angle = (i - 1) * math.pi * 2 / 3
			tomato.CFrame = boardCFrame(part)
				* CFrame.new(math.cos(angle) * 0.32, 0.8, math.sin(angle) * 0.32)
				* CFrame.Angles(0, 0, math.rad(90))
		end
	end
end

local function refresh(player: Player)
	local state = states[player.UserId]
	if not state then
		setTimer(player, "idle", "", 0)
		setPrompt(player, "Assemble Burger")
	elseif state.phase == "ready" then
		setTimer(player, "ready", "READY! Grab " .. burgerName(state.perfect), 1)
		setPrompt(player, "READY! Grab " .. burgerName(state.perfect))
	else
		local elapsed = os.clock() - state.startedAt
		local remaining = math.max(0, ASSEMBLE_TIME - elapsed)
		setTimer(player, "cooking", string.format("Assembling %.1fs", remaining), math.clamp(elapsed / ASSEMBLE_TIME, 0, 1))
		setPrompt(player, "Assembling...")
	end
end

local function finishAssembly(player: Player, id: string)
	local state = states[player.UserId]
	if not state or state.id ~= id or state.phase ~= "assembling" then
		return
	end
	state.phase = "ready"
	showBuild(player, state, 4)
	refresh(player)
	changed(player)
end

local function collect(player: Player, state: PrepState): (boolean, string)
	local stats = UpgradeService.GetStats(player)
	if InventoryService.CarryUsed(player) >= stats.carryCapacity then
		return false, "Hands full! Plate a burger on the Serving Counter first"
	end
	local itemId = if state.perfect then "PerfectBurger" else "Burger"
	if not InventoryService.Add(player, itemId, 1, stats.carryCapacity) then
		return false, "Hands full! Plate a burger on the Serving Counter first"
	end
	states[player.UserId] = nil
	clearFood(player)
	refresh(player)
	OnboardingService.Advance(player, "Prep")
	return true, "Grabbed the " .. string.lower(burgerName(state.perfect)) .. "! Plate it on the Serving Counter"
end

function PrepService.Interact(player: Player): (boolean, string)
	local state = states[player.UserId]
	if state then
		if state.phase == "ready" then
			return collect(player, state)
		end
		local remaining = math.max(0, ASSEMBLE_TIME - (os.clock() - state.startedAt))
		return false, string.format("Assembling: %.1fs left", remaining)
	end

	local perfect = InventoryService.Count(player, "PerfectPatty") > 0
	local pattyId = if perfect then "PerfectPatty" elseif InventoryService.Count(player, "CookedPatty") > 0 then "CookedPatty" else nil
	if not pattyId then
		if InventoryService.Count(player, "RawPatty") > 0 then
			return false, "Cook the raw patty on the Grill first"
		end
		if InventoryService.Count(player, "Burger") + InventoryService.Count(player, "PerfectBurger") > 0 then
			return false, "That burger is done! Plate it on the Serving Counter"
		end
		return false, "Bring a cooked patty from the Grill"
	end

	InventoryService.Remove(player, pattyId, 1)
	local newState: PrepState = {
		phase = "assembling",
		perfect = perfect,
		startedAt = os.clock(),
		id = HttpService:GenerateGUID(false),
		layers = 1,
	}
	states[player.UserId] = newState
	showBuild(player, newState, 1)
	refresh(player)

	local id = newState.id
	task.delay(ASSEMBLE_TIME, function()
		if player.Parent then
			finishAssembly(player, id)
		end
	end)
	return true, "Assembling the " .. string.lower(burgerName(perfect)) .. "..."
end

function PrepService.IsBusy(player: Player): boolean
	return states[player.UserId] ~= nil
end

-- Player leaving: bank whatever is on the prep station (assembled burger, or the
-- patty being assembled, finished into its burger) so nothing is lost.
function PrepService.Clear(player: Player)
	local state = states[player.UserId]
	if state then
		InventoryService.Add(player, if state.perfect then "PerfectBurger" else "Burger", 1)
		states[player.UserId] = nil
	end
	clearFood(player)
	local part = stationPart(player)
	if part then
		Visuals.SetCookTimer(part, "idle", "", 0)
		local prompt = part:FindFirstChild("PrepBurger")
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.ActionText = "Assemble Burger"
		end
	end
end

-- Live countdown + layer-by-layer build while assembling.
local accum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.1 then
		return
	end
	accum = 0
	for userId, state in states do
		if state.phase == "assembling" then
			local player = Players:GetPlayerByUserId(userId)
			if player then
				local elapsed = os.clock() - state.startedAt
				local remaining = math.max(0, ASSEMBLE_TIME - elapsed)
				setTimer(player, "cooking", string.format("Assembling %.1fs", remaining), math.clamp(elapsed / ASSEMBLE_TIME, 0, 1))
				local layers = math.clamp(1 + math.floor(elapsed / ASSEMBLE_TIME * 3), 1, 3)
				if layers ~= state.layers then
					state.layers = layers
					showBuild(player, state, layers)
				end
			end
		end
	end
end)

return PrepService

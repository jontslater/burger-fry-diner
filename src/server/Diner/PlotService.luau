-- Assigns joining players to one of 6 diner plots and frees them on leave.
local Players = game:GetService("Players")

local WorldBuilder = require(script.Parent.WorldBuilder)
local PlotBuilder = require(script.Parent.PlotBuilder)

local PlotService = {}

local ownerByPlot: { [number]: number } = {}
local plotByUser: { [number]: number } = {}

function PlotService.GetPlotId(player: Player): number?
	return plotByUser[player.UserId]
end

function PlotService.GetPlot(player: Player): Model?
	local plotId = plotByUser[player.UserId]
	if not plotId then
		return nil
	end
	return WorldBuilder.GetPlot(plotId)
end

function PlotService.GetOwner(plotId: number): Player?
	local userId = ownerByPlot[plotId]
	if not userId then
		return nil
	end
	return Players:GetPlayerByUserId(userId)
end

function PlotService.OwnsPlot(player: Player, plot: Model): boolean
	return plot:GetAttribute("OwnerUserId") == player.UserId
end

function PlotService.Teleport(player: Player)
	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end
	local spawn = PlotBuilder.GetMarker(plot, "PlayerSpawn")
	local character = player.Character
	if not spawn or not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		character:PivotTo(spawn.CFrame + Vector3.new(0, 3, 0))
	end
end

function PlotService.Assign(player: Player): Model?
	if plotByUser[player.UserId] then
		return PlotService.GetPlot(player)
	end
	for plotId = 1, 6 do
		if not ownerByPlot[plotId] then
			ownerByPlot[plotId] = player.UserId
			plotByUser[player.UserId] = plotId
			local plot = WorldBuilder.GetPlot(plotId)
			if plot then
				plot:SetAttribute("OwnerUserId", player.UserId)
				PlotBuilder.SetOwnerLabel(plot, player.DisplayName .. "'s Diner", false)
			end
			player:SetAttribute("PlotId", plotId)
			return plot
		end
	end
	return nil
end

function PlotService.Release(player: Player)
	local plotId = plotByUser[player.UserId]
	if not plotId then
		return
	end
	local plot = WorldBuilder.GetPlot(plotId)
	if plot then
		plot:SetAttribute("OwnerUserId", 0)
		PlotBuilder.SetOwnerLabel(plot, "Open Diner", false)
		PlotBuilder.SetDriveThruVisible(plot, false)
		PlotBuilder.SetDecorLevel(plot, 0)
		PlotBuilder.RefreshStock(plot, {})
		local npcs = plot:FindFirstChild("Npcs")
		if npcs then
			npcs:ClearAllChildren()
		end
	end
	ownerByPlot[plotId] = nil
	plotByUser[player.UserId] = nil
	player:SetAttribute("PlotId", nil)
end

return PlotService

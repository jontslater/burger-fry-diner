-- Central RemoteEvent / RemoteFunction registry.
-- Server creates the folder; clients wait for it. Names stay in one place so
-- future Tehchno Studios games can extend the same list.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

Net.FolderName = "Remotes"

Net.Events = {
	"PlayerState",
	"CookStarted",
	"CookHit",
	"CookCancelled",
	"Feedback",
	"BuyUpgrade",
	"BuyTier",
	"PromptPass",
	"PromptProduct",
	"OpenUpgrades",
	"RequestState",
}

Net.Functions = {}

local folder: Folder? = nil

local function getShared(): Instance
	return ReplicatedStorage:WaitForChild("Shared")
end

function Net.Init()
	assert(RunService:IsServer(), "Net.Init must run on the server")
	local shared = getShared()
	local existing = shared:FindFirstChild(Net.FolderName)
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		local created = Instance.new("Folder")
		created.Name = Net.FolderName
		created.Parent = shared
		folder = created
	end

	for _, name in Net.Events do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end

	for _, name in Net.Functions do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.Parent = folder
		end
	end
end

function Net.Wait()
	local shared = getShared()
	folder = shared:WaitForChild(Net.FolderName) :: Folder
	for _, name in Net.Events do
		(folder :: Folder):WaitForChild(name)
	end
	for _, name in Net.Functions do
		(folder :: Folder):WaitForChild(name)
	end
end

local function resolveFolder(): Folder
	if folder then
		return folder
	end
	local shared = getShared()
	folder = shared:WaitForChild(Net.FolderName) :: Folder
	return folder :: Folder
end

function Net.Event(name: string): RemoteEvent
	local remote = resolveFolder():WaitForChild(name)
	assert(remote:IsA("RemoteEvent"), name .. " is not a RemoteEvent")
	return remote
end

function Net.Function(name: string): RemoteFunction
	local remote = resolveFolder():WaitForChild(name)
	assert(remote:IsA("RemoteFunction"), name .. " is not a RemoteFunction")
	return remote
end

return Net

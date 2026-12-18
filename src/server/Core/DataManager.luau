-- Session-locked DataStore wrapper with retries, Studio/API-disabled fallback,
-- BindToClose flush, schema versioning, and capped offline earnings.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataManager = {}

local LOCK_TIMEOUT = 45
local AUTOSAVE_INTERVAL = 60
local MAX_RETRIES = 5

local storeName = "Tehchno_Default_v1"
local templateFactory: () -> any = function()
	return { version = 1 }
end
local migrateFn: ((any) -> any)? = nil
local offlineFn: ((any, number) -> number)? = nil

local store: DataStore? = nil
local apiAvailable: boolean? = nil
local sessions: { [number]: any } = {}
local memoryStore: { [number]: any } = {}
local started = false
local sessionNonce = HttpService:GenerateGUID(false)

local function deepCopy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function reconcile(target: any, template: any)
	for key, value in template do
		if target[key] == nil then
			target[key] = deepCopy(value)
		elseif typeof(value) == "table" and typeof(target[key]) == "table" then
			reconcile(target[key], value)
		end
	end
end

local function keyFor(userId: number): string
	return "player_" .. tostring(userId)
end

local function retry<T>(label: string, fn: () -> T): (boolean, T | string)
	local delaySeconds = 0.4
	local lastError = "unknown"
	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = tostring(result)
		warn(string.format("[DataManager] %s attempt %d failed: %s", label, attempt, lastError))
		task.wait(delaySeconds)
		delaySeconds *= 2
	end
	return false, lastError
end

local function probeApi(): boolean
	if apiAvailable ~= nil then
		return apiAvailable
	end
	local ok, dataStoreOrErr = pcall(function()
		return DataStoreService:GetDataStore(storeName)
	end)
	if not ok then
		apiAvailable = false
		warn("[DataManager] DataStore unavailable, using in-memory profiles: " .. tostring(dataStoreOrErr))
		return false
	end
	store = dataStoreOrErr
	local probeOk, probeErr = pcall(function()
		store:GetAsync("__tehchno_probe")
	end)
	if not probeOk then
		apiAvailable = false
		warn("[DataManager] DataStore API disabled or unreachable, using in-memory profiles: " .. tostring(probeErr))
		return false
	end
	apiAvailable = true
	return true
end

local function defaultRecord()
	return {
		data = templateFactory(),
		meta = {
			sessionId = nil,
			lockedAt = 0,
			version = 1,
		},
	}
end

local function applyMigrations(data: any): any
	if migrateFn then
		data = migrateFn(data)
	end
	reconcile(data, templateFactory())
	return data
end

function DataManager.ComputeOfflineEarnings(profile: any, now: number?): number
	if not offlineFn then
		return 0
	end
	local lastLogout = profile.lastLogout or 0
	if lastLogout <= 0 then
		return 0
	end
	local elapsed = math.max(0, (now or os.time()) - lastLogout)
	return offlineFn(profile, elapsed)
end

function DataManager.Init(options: {
	storeName: string,
	template: () -> any,
	migrate: ((any) -> any)?,
	offlineEarnings: ((any, number) -> number)?,
})
	storeName = options.storeName
	templateFactory = options.template
	migrateFn = options.migrate
	offlineFn = options.offlineEarnings
	probeApi()

	if started then
		return
	end
	started = true

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for _, player in Players:GetPlayers() do
				local session = sessions[player.UserId]
				if session and session.dirty then
					DataManager.Save(player)
				elseif session then
					DataManager.RefreshLock(player)
				end
			end
		end
	end)

	game:BindToClose(function()
		local remaining = 0
		for _, player in Players:GetPlayers() do
			remaining += 1
			task.spawn(function()
				DataManager.Release(player)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + (if RunService:IsStudio() then 3 else 25)
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

function DataManager.IsLoaded(player: Player): boolean
	return sessions[player.UserId] ~= nil
end

function DataManager.GetProfile(player: Player): any?
	local session = sessions[player.UserId]
	if not session then
		return nil
	end
	return session.profile
end

function DataManager.MarkDirty(player: Player)
	local session = sessions[player.UserId]
	if session then
		session.dirty = true
	end
end

function DataManager.Load(player: Player): any?
	if sessions[player.UserId] then
		return sessions[player.UserId].profile
	end

	local userId = player.UserId
	local profile
	local ephemeral = false
	local sessionId = sessionNonce .. "_" .. tostring(userId)

	if not probeApi() or not store then
		local cached = memoryStore[userId]
		profile = applyMigrations(deepCopy(cached or templateFactory()))
		ephemeral = true
	else
		local claimed = false
		local loadedRecord = nil
		for _ = 1, MAX_RETRIES do
			local ok, result = retry("claim " .. userId, function()
				return store:UpdateAsync(keyFor(userId), function(old)
					local record = old
					if typeof(record) ~= "table" or typeof(record.data) ~= "table" then
						record = defaultRecord()
						if typeof(old) == "table" and old.cash ~= nil then
							-- Legacy flat profile support.
							record.data = old
						end
					end
					record.meta = record.meta or {}
					local lockedBy = record.meta.sessionId
					local lockedAt = record.meta.lockedAt or 0
					if lockedBy and lockedBy ~= sessionId and (os.time() - lockedAt) < LOCK_TIMEOUT then
						return nil
					end
					record.data = applyMigrations(record.data or templateFactory())
					record.meta.sessionId = sessionId
					record.meta.lockedAt = os.time()
					record.meta.version = (record.meta.version or 0) + 1
					return record
				end)
			end)

			if ok and typeof(result) == "table" and result.meta and result.meta.sessionId == sessionId then
				claimed = true
				loadedRecord = result
				break
			end
			task.wait(0.6)
		end

		if claimed and loadedRecord then
			profile = applyMigrations(loadedRecord.data)
		else
			warn("[DataManager] could not claim session for " .. player.Name .. ", using ephemeral profile")
			profile = applyMigrations(deepCopy(memoryStore[userId] or templateFactory()))
			ephemeral = true
		end
	end

	profile.stats = profile.stats or {}
	profile.stats.sessions = (profile.stats.sessions or 0) + 1

	local offlineCash = 0
	if offlineFn then
		offlineCash = DataManager.ComputeOfflineEarnings(profile)
		if offlineCash > 0 then
			profile.cash = (profile.cash or 0) + offlineCash
		end
	end
	profile.lastLogout = os.time()

	sessions[userId] = {
		profile = profile,
		sessionId = sessionId,
		dirty = true,
		ephemeral = ephemeral,
		offlineEarnings = offlineCash,
	}

	return profile
end

function DataManager.GetOfflineEarnings(player: Player): number
	local session = sessions[player.UserId]
	if not session then
		return 0
	end
	return session.offlineEarnings or 0
end

function DataManager.RefreshLock(player: Player)
	local session = sessions[player.UserId]
	if not session or session.ephemeral or not store or not apiAvailable then
		return
	end
	pcall(function()
		store:UpdateAsync(keyFor(player.UserId), function(old)
			if typeof(old) ~= "table" or typeof(old.meta) ~= "table" then
				return nil
			end
			if old.meta.sessionId ~= session.sessionId then
				return nil
			end
			old.meta.lockedAt = os.time()
			return old
		end)
	end)
end

function DataManager.Save(player: Player): boolean
	local session = sessions[player.UserId]
	if not session then
		return false
	end
	local profile = session.profile
	profile.lastLogout = os.time()
	memoryStore[player.UserId] = deepCopy(profile)

	if session.ephemeral or not store or not apiAvailable then
		session.dirty = false
		return true
	end

	local ok = retry("save " .. player.UserId, function()
		return store:UpdateAsync(keyFor(player.UserId), function(old)
			if typeof(old) == "table" and typeof(old.meta) == "table" then
				if old.meta.sessionId and old.meta.sessionId ~= session.sessionId then
					return nil
				end
			end
			return {
				data = deepCopy(profile),
				meta = {
					sessionId = session.sessionId,
					lockedAt = os.time(),
					version = ((old and old.meta and old.meta.version) or 0) + 1,
				},
			}
		end)
	end)

	if ok then
		session.dirty = false
		return true
	end
	return false
end

function DataManager.Release(player: Player)
	local session = sessions[player.UserId]
	if not session then
		return
	end
	session.profile.lastLogout = os.time()
	DataManager.Save(player)

	if not session.ephemeral and store and apiAvailable then
		pcall(function()
			store:UpdateAsync(keyFor(player.UserId), function(old)
				if typeof(old) ~= "table" or typeof(old.meta) ~= "table" then
					return old
				end
				if old.meta.sessionId ~= session.sessionId then
					return nil
				end
				old.data = deepCopy(session.profile)
				old.meta.sessionId = nil
				old.meta.lockedAt = 0
				return old
			end)
		end)
	end

	sessions[player.UserId] = nil
end

return DataManager

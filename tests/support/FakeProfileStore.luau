-- Fake ProfileStore. It reproduces the parts of the real API that DataService
-- relies on: StartSessionAsync with a Cancel callback, session locking per key,
-- Data, Save, EndSession, IsActive, and OnSessionEnd.
--
-- Behaviour knobs:
--   store.existing[key]             -- data returned for that key (nil = {})
--   store.failuresBeforeSuccess     -- StartSessionAsync returns nil N times
--   store.alwaysFail                -- StartSessionAsync always returns nil
--
-- Inspection:
--   store.startCount, store.startCalls, store.profiles, store.activeProfiles

local Signal = require("./Signal")

local FakeProfileStore = {}

local Store = {}
Store.__index = Store

local function deepCopy(value)
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = deepCopy(item)
	end
	return copy
end

function FakeProfileStore.new()
	local factory = {
		stores = {},
	}

	function factory.New(storeName)
		local store = setmetatable({}, Store)
		store.name = storeName
		store.existing = {}
		store.failuresBeforeSuccess = 0
		store.alwaysFail = false
		store.startCount = 0
		store.startCalls = {}
		store.profiles = {}
		store.activeProfiles = {}
		factory.stores[storeName] = store
		return store
	end

	return factory
end

function Store:StartSessionAsync(key, options)
	local store = self
	store.startCount += 1
	table.insert(store.startCalls, key)

	if options ~= nil and options.Cancel ~= nil and options.Cancel() then
		return nil
	end
	if store.alwaysFail then
		return nil
	end
	if store.failuresBeforeSuccess > 0 then
		store.failuresBeforeSuccess -= 1
		return nil
	end
	-- Session locking: a key already held by a live session cannot load twice.
	if store.activeProfiles[key] ~= nil then
		return nil
	end

	local profile = {
		Key = key,
		Data = deepCopy(store.existing[key] or {}),
		OnSessionEnd = Signal.new(),
		_active = true,
		saveCount = 0,
		endSessionCount = 0,
		savedData = nil,
	}

	function profile:IsActive()
		return self._active
	end

	function profile:Save()
		if not self._active then
			return false
		end
		self.saveCount += 1
		self.savedData = deepCopy(self.Data)
		return true
	end

	function profile:EndSession()
		if not self._active then
			return
		end
		self:Save()
		self._active = false
		self.endSessionCount += 1
		store.activeProfiles[key] = nil
		self.OnSessionEnd:Fire()
	end

	store.activeProfiles[key] = profile
	table.insert(store.profiles, profile)
	return profile
end

function Store:lastProfile()
	return self.profiles[#self.profiles]
end

return FakeProfileStore

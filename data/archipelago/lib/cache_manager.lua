local Object = dofile("data/archipelago/lib/classic/classic.lua") ---@type Object
local JSON = dofile("data/archipelago/lib/json.lua")
local Log = dofile("data/archipelago/scripts/logger.lua") ---@type Logger

-- TODO: We should consider the following edge cases
--	1. We don't have write access or some other program took hold of the file
--	2. The file gets corrupted or the game crashes mid-write (for this we can maybe solve it with backups)

--- @class Cache : Object
--- @field cache_name string
--- @field cache_id string
--- @field dirty_id string
local Cache = Object:extend()

function Cache:new(cache_name)
	self.cache_name = cache_name
	self.cache_id = "AP_CACHE_" .. cache_name
	self.dirty_id = self.cache_id .. "_dirty"
	_G[self.dirty_id] = true
	_G[self.cache_id] = {}
end

---@return string
function Cache:get_filename()
	return "archipelago_cache/" .. self.cache_name .. ".json"
end

function Cache:reset()
	_G[self.cache_id] = {}
	self:write()
end

---@private
function Cache:clearDirty()
	_G[self.dirty_id] = false
end

function Cache:restore()
	local filename = self:get_filename()
	local f, err = io.open(filename, "r")
	if f == nil then
		f, err = io.open(filename, "a")
		if f == nil then
			Log.Error("Failed to open cache for read: " .. filename .. "\n" .. tostring(err))
			return
		end

		f:write("{}")
		f:close()
		return
	end

	_G[self.cache_id] = JSON:decode(f:read("*a")) or {}
	f:close()
	self:clearDirty()
end

function Cache:write()
	if not os.create_dir("archipelago_cache") then
		Log.Error("Failed to find or create cache directory 'archipelago_cache' in Noita folder")
	end

	local filename = self:get_filename()
	local f, err = io.open(filename, "w")
	if f == nil then
		Log.Error("Failed to open cache for write: " .. filename .. "\n" .. tostring(err))
		return
	end

	f:write(JSON:encode(_G[self.cache_id]))
	f:close()
	self:clearDirty()
end

function Cache:check_dirty()
	if _G[self.dirty_id] then
		self:restore()
	end
end

---@param key any
---@param value any
function Cache:set(key, value)
	self:check_dirty()
	_G[self.cache_id][tostring(key)] = (value or true)
	self:write()
end

---@param key any
---@param default_value any
---@return any
function Cache:get(key, default_value)
	self:check_dirty()
	return _G[self.cache_id][tostring(key)] or default_value
end

---@param key any
---@return boolean
function Cache:is_set(key)
	self:check_dirty()
	return _G[self.cache_id][tostring(key)] ~= nil
end

---@return boolean
function Cache:is_empty()
	self:check_dirty()
	return rawequal(next(_G[self.cache_id]), nil)
end

---@return table
function Cache:reference()
	self:check_dirty()
	return _G[self.cache_id]
end

return Cache

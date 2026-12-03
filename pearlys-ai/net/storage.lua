local json = require("json")
local M = {}
local FILE = "session.json"

function M.load()
  if not love.filesystem.getInfo(FILE) then return nil end
  local raw = love.filesystem.read(FILE)
  if not raw then return nil end
  local ok, value = pcall(json.decode, raw)
  if ok and type(value) == "table" and value.access_token then return value end
  return nil
end

function M.save(session)
  local ok, err = love.filesystem.write(FILE, json.encode(session))
  if not ok then return nil, err end
  return true
end

function M.clear()
  if love.filesystem.getInfo(FILE) then love.filesystem.remove(FILE) end
  return true
end

return M
local json = require("json")
local config = require("net.config")
local M = {}

local okHttps, https = pcall(require, "ssl.https")
local okLtn, ltn12 = pcall(require, "ltn12")
local okNative, nativeHttps = pcall(require, "https")

local function encodePath(path)
  return config.url .. path
end

function M.available()
  return (okHttps and okLtn) or okNative
end

function M.request(method, path, token, body, extraHeaders)
  if not M.available() then
    return nil, "HTTPS недоступен. Нужен LÖVE runtime с LuaSec + LuaSocket (ssl.https, ltn12) либо модуль https."
  end

  local headers = {
    apikey = config.publishable_key,
    Accept = "application/json",
    ["Content-Type"] = "application/json"
  }
  if token and token ~= "" then headers.Authorization = "Bearer " .. token end
  for k, v in pairs(extraHeaders or {}) do headers[k] = v end
  local rawBody = body and json.encode(body) or nil

  if okNative then
    local status, response, responseHeaders = nativeHttps.request(encodePath(path), {
      method = method, headers = headers, data = rawBody
    })
    local code = tonumber(status)
    if not code or code < 200 or code >= 300 then
      return nil, "HTTP " .. tostring(status) .. ": " .. tostring(response or "")
    end
    if not response or response == "" then return {}, nil, code, responseHeaders end
    local ok, parsed = pcall(json.decode, response)
    if not ok then return nil, "Некорректный JSON: " .. tostring(parsed) end
    return parsed, nil, code, responseHeaders
  end

  local response = {}
  local reqHeaders = {}
  for k, v in pairs(headers) do reqHeaders[k] = v end
  local request = {
    url = encodePath(path),
    method = method,
    headers = reqHeaders,
    sink = ltn12.sink.table(response)
  }
  if rawBody then
    request.source = ltn12.source.string(rawBody)
    request.headers["Content-Length"] = tostring(#rawBody)
  end

  local ok, code, responseHeaders, statusText = https.request(request)
  local raw = table.concat(response)
  code = tonumber(code)
  if not ok or not code or code < 200 or code >= 300 then
    local message = raw
    local parsedOk, parsed = pcall(json.decode, raw)
    if parsedOk and type(parsed) == "table" then
      message = parsed.msg or parsed.message or parsed.error_description or parsed.error or raw
    end
    return nil, "HTTP " .. tostring(code or statusText or "network error") .. ": " .. tostring(message)
  end
  if raw == "" then return {}, nil, code, responseHeaders end
  local parsedOk, parsed = pcall(json.decode, raw)
  if not parsedOk then return nil, "Некорректный JSON: " .. tostring(parsed) end
  return parsed, nil, code, responseHeaders
end

return M
-- MultiCompiler Supabase client.
-- Prefer LÖVE 12's native HTTPS module; retain LuaSec fallback for older runtimes.
local Cloud = {}

local okNative, nativeHttps = pcall(require, "https")
local legacyHttps, ltn12
if not okNative then
  local okLegacy, legacy = pcall(require, "ssl.https")
  if okLegacy then
    legacyHttps = legacy
    local okLtn12, module = pcall(require, "ltn12")
    if okLtn12 then ltn12 = module end
  end
end

if not okNative and (not legacyHttps or not ltn12) then
  error("HTTPS unavailable: this app needs LÖVE 12 (require 'https') or LuaSec + LuaSocket.")
end

local okJson, json = pcall(require, "json")
if not okJson then
  okJson, json = pcall(require, "dkjson")
end
if not okJson then
  error("JSON module unavailable. Keep client/json.lua beside main.lua.")
end

local config = require("cloud_config")
local session

local function decode(raw)
  if not raw or raw == "" then return {} end
  local ok, value = pcall(json.decode, raw)
  if not ok then return nil, "Invalid JSON response: " .. tostring(value) end
  if value == nil then return nil, "Server returned an empty JSON value." end
  return value
end

local function request(method, url, headers, body)
  local reqHeaders = {}
  for k, v in pairs(headers or {}) do reqHeaders[k] = v end
  reqHeaders["Content-Type"] = "application/json"
  reqHeaders["Accept"] = "application/json"
  reqHeaders["apikey"] = config.anon_key

  local raw, code, responseHeaders
  if okNative then
    -- LÖVE lua-https returns status, body, headers.
    code, raw, responseHeaders = nativeHttps.request(url, {
      method = method,
      headers = reqHeaders,
      data = body,
    })
    if not code or tonumber(code) == 0 then
      return nil, "Network/TLS error: " .. tostring(raw or "HTTPS request failed")
    end
  else
    local response = {}
    local req = {
      url = url,
      method = method,
      headers = reqHeaders,
      sink = ltn12.sink.table(response),
    }
    if body ~= nil then
      req.source = ltn12.source.string(body)
      req.headers["Content-Length"] = tostring(#body)
    end
    local ok, statusCode, responseHeaderValues, statusText = legacyHttps.request(req)
    if not ok then
      return nil, "Network/TLS error: " .. tostring(statusCode or responseHeaderValues or statusText or "HTTPS request failed")
    end
    code = tonumber(statusCode)
    raw = table.concat(response)
    responseHeaders = responseHeaderValues
  end

  local httpCode = tonumber(code)
  if not httpCode then
    return nil, "HTTPS returned an invalid HTTP status: " .. tostring(code)
  end

  local parsed, parseError = decode(raw)
  if httpCode < 200 or httpCode >= 300 then
    local message
    if type(parsed) == "table" then
      message = parsed.msg or parsed.message or parsed.error_description or parsed.error
    end
    return nil, tostring(message or parseError or raw or ("HTTP " .. tostring(httpCode))), httpCode
  end

  if not parsed then return nil, parseError, httpCode end
  return parsed, nil, httpCode, responseHeaders
end

local function auth(path, body)
  return request("POST", config.url .. "/auth/v1/" .. path, {}, json.encode(body))
end

local function setSession(data)
  if not data or not data.access_token then return end
  session = {
    access_token = data.access_token,
    refresh_token = data.refresh_token,
    expires_at = os.time() + (tonumber(data.expires_in) or 3600),
  }
end

function Cloud.signUp(email, password)
  local data, err = auth("signup", { email = email, password = password })
  if not data then return nil, err end
  setSession(data)
  return data
end

function Cloud.signIn(email, password)
  local data, err = auth("token?grant_type=password", { email = email, password = password })
  if not data then return nil, err end
  if not data.access_token then return nil, "Auth response did not contain an access token." end
  setSession(data)
  return data
end

local function ensure()
  if not session then return nil, "Sign in first." end
  if os.time() < (session.expires_at or 0) - 60 then return true end
  if not session.refresh_token then
    session = nil
    return nil, "Session expired. Sign in again."
  end
  local data, err = auth("token?grant_type=refresh_token", { refresh_token = session.refresh_token })
  if not data then
    session = nil
    return nil, err
  end
  setSession(data)
  if not session then return nil, "Refresh response did not contain an access token." end
  return true
end

function Cloud.isSignedIn()
  return session ~= nil and session.access_token ~= nil
end

function Cloud.signOut()
  if session then
    request("POST", config.url .. "/auth/v1/logout", {
      Authorization = "Bearer " .. session.access_token,
    }, "{}")
  end
  session = nil
  return true
end

function Cloud.listProjects()
  local ok, err = ensure()
  if not ok then return nil, err end
  return request("GET", config.url .. "/functions/v1/project-sync", {
    Authorization = "Bearer " .. session.access_token,
  })
end

function Cloud.saveProject(project)
  local ok, err = ensure()
  if not ok then return nil, err end
  return request("POST", config.url .. "/functions/v1/project-sync", {
    Authorization = "Bearer " .. session.access_token,
  }, json.encode(project))
end

function Cloud.enqueueBuild(projectId, language)
  local ok, err = ensure()
  if not ok then return nil, err end
  return request("POST", config.url .. "/functions/v1/enqueue-build", {
    Authorization = "Bearer " .. session.access_token,
  }, json.encode({ project_id = projectId, language = language }))
end

function Cloud.getBuild(buildId)
  local ok, err = ensure()
  if not ok then return nil, err end
  local url = config.url .. "/rest/v1/mc_build_jobs?id=eq."
    .. tostring(buildId)
    .. "&select=id,status,error_message,created_at,finished_at"
  return request("GET", url, {
    Authorization = "Bearer " .. session.access_token,
    Prefer = "return=representation",
  })
end

function Cloud.getBuildDownload(buildId)
  local ok, err = ensure()
  if not ok then return nil, err end
  return request("POST", config.url .. "/functions/v1/get-build-download", {
    Authorization = "Bearer " .. session.access_token,
  }, json.encode({ build_id = buildId }))
end

function Cloud.deleteProject(id)
  local ok, err = ensure()
  if not ok then return nil, err end
  return request("DELETE", config.url .. "/functions/v1/project-sync", {
    Authorization = "Bearer " .. session.access_token,
  }, json.encode({ id = id }))
end

return Cloud

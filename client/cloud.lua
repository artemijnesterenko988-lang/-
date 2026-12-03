-- MultiCompiler Supabase client.
-- Runtime requirements on Android: LuaSec (ssl.https), LuaSocket (ltn12), dkjson.
local Cloud = {}

local okHttps, https = pcall(require, "ssl.https")
if not okHttps then
  error("Missing LuaSec module ssl.https: " .. tostring(https))
end

local okLtn12, ltn12 = pcall(require, "ltn12")
if not okLtn12 then
  error("Missing LuaSocket module ltn12: " .. tostring(ltn12))
end

local okJson, json = pcall(require, "dkjson")
if not okJson then
  error("Missing dkjson module: " .. tostring(json))
end

local config = require("cloud_config")
local session

local function decode(raw)
  if not raw or raw == "" then return {} end
  local value, _, err = json.decode(raw, 1, nil)
  if err then return nil, "Invalid JSON response: " .. tostring(err) end
  return value
end

local function request(method, url, headers, body)
  local response = {}
  local reqHeaders = {}
  for k, v in pairs(headers or {}) do reqHeaders[k] = v end
  reqHeaders["Content-Type"] = "application/json"
  reqHeaders["Accept"] = "application/json"
  reqHeaders["apikey"] = config.anon_key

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

  local ok, code, responseHeaders, status = https.request(req)
  if not ok then
    local networkError = code or responseHeaders or status or "HTTPS request failed"
    return nil, "Network/TLS error: " .. tostring(networkError)
  end

  local httpCode = tonumber(code)
  if not httpCode then
    return nil, "HTTPS returned an invalid HTTP status: " .. tostring(code)
  end

  local raw = table.concat(response)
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

  local data, err = auth("token?grant_type=refresh_token", {
    refresh_token = session.refresh_token,
  })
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

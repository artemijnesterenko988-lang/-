-- MultiCompiler Supabase client. Requires LuaSocket, LuaSec and dkjson in the LÖVE runtime.
local Cloud={}
local https=require("ssl.https")
local ltn12=require("ltn12")
local json=require("dkjson")
local config=require("cloud_config")
local session=nil
local function request(method,url,headers,body)
  local response={}
  local req={url=url,method=method,headers=headers or {},sink=ltn12.sink.table(response)}
  req.headers["Content-Type"]="application/json"
  req.headers["apikey"]=config.anon_key
  if body then req.source=ltn12.source.string(body); req.headers["Content-Length"]=tostring(#body) end
  local _,code,respHeaders,status=https.request(req)
  if not code then return nil,tostring(respHeaders or status or "HTTPS request failed") end
  local raw=table.concat(response)
  local parsed=json.decode(raw)
  if tonumber(code)<200 or tonumber(code)>=300 then
    local msg=type(parsed)=="table" and (parsed.msg or parsed.message or parsed.error_description or parsed.error)
    return nil,tostring(msg or raw),tonumber(code)
  end
  return parsed or {},nil,tonumber(code),respHeaders
end
local function auth(path,body) return request("POST",config.url.."/auth/v1/"..path,{},json.encode(body)) end
function Cloud.signUp(email,password)
  local d,e=auth("signup",{email=email,password=password}); if not d then return nil,e end
  if d.access_token then session={access_token=d.access_token,refresh_token=d.refresh_token,expires_at=os.time()+(d.expires_in or 3600)} end
  return d
end
function Cloud.signIn(email,password)
  local d,e=auth("token?grant_type=password",{email=email,password=password}); if not d then return nil,e end
  session={access_token=d.access_token,refresh_token=d.refresh_token,expires_at=os.time()+(d.expires_in or 3600)}
  return d
end
local function ensure()
  if not session then return nil,"Sign in first." end
  if os.time()<(session.expires_at or 0)-60 then return true end
  if not session.refresh_token then session=nil; return nil,"Session expired. Sign in again." end
  local d,e=auth("token?grant_type=refresh_token",{refresh_token=session.refresh_token})
  if not d then session=nil; return nil,e end
  session={access_token=d.access_token,refresh_token=d.refresh_token or session.refresh_token,expires_at=os.time()+(d.expires_in or 3600)}
  return true
end
function Cloud.isSignedIn() return session~=nil end
function Cloud.signOut()
  if session then request("POST",config.url.."/auth/v1/logout",{Authorization="Bearer "..session.access_token},"{}") end
  session=nil; return true
end
function Cloud.listProjects()
  local ok,e=ensure(); if not ok then return nil,e end
  return request("GET",config.url.."/functions/v1/project-sync",{Authorization="Bearer "..session.access_token})
end
function Cloud.saveProject(project)
  local ok,e=ensure(); if not ok then return nil,e end
  return request("POST",config.url.."/functions/v1/project-sync",{Authorization="Bearer "..session.access_token},json.encode(project))
end
function Cloud.enqueueBuild(projectId,language)\n  local ok,e=ensure(); if not ok then return nil,e end\n  return request("POST",config.url.."/functions/v1/enqueue-build",{Authorization="Bearer "..session.access_token},json.encode({project_id=projectId,language=language}))\nend\nfunction Cloud.getBuild(buildId)\n  local ok,e=ensure(); if not ok then return nil,e end\n  local url=config.url.."/rest/v1/mc_build_jobs?id=eq."..buildId.."&select=id,status,error_message,created_at,finished_at"\n  return request("GET",url,{Authorization="Bearer "..session.access_token,Prefer="return=representation"})\nend\nfunction Cloud.getBuildDownload(buildId)\n  local ok,e=ensure(); if not ok then return nil,e end\n  return request("POST",config.url.."/functions/v1/get-build-download",{Authorization="Bearer "..session.access_token},json.encode({build_id=buildId}))\nend\nfunction Cloud.deleteProject(id)
  local ok,e=ensure(); if not ok then return nil,e end
  return request("DELETE",config.url.."/functions/v1/project-sync",{Authorization="Bearer "..session.access_token},json.encode({id=id}))
end
return Cloud

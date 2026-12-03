local Http = require("net.http")
local Auth = require("net.auth")
local M = {}

local function token()
  local ok, err = Auth.ensure()
  if not ok then return nil, err end
  return Auth.token()
end

local function query(s)
  return (s:gsub("([^A-Za-z0-9_%.%-])", function(c) return string.format("%%%02X", c:byte()) end))
end

function M.getChats()
  local t, err = token(); if not t then return nil, err end
  return Http.request("GET", "/rest/v1/chats?select=id,title,updated_at,archived&archived=eq.false&order=updated_at.desc", t)
end

function M.createChat(title)
  local t, err = token(); if not t then return nil, err end
  return Http.request("POST", "/rest/v1/chats?select=id,title,updated_at", t,
    {title=title or "Новый чат"}, {Prefer="return=representation"})
end

function M.getMessages(chatId)
  local t, err = token(); if not t then return nil, err end
  return Http.request("GET", "/rest/v1/messages?select=id,role,content,created_at,metadata&chat_id=eq." .. query(chatId) .. "&order=created_at.asc&limit=100", t)
end

function M.sendMessage(chatId, message, settings)
  local t, err = token(); if not t then return nil, err end
  local payload = {
    message=message, chat_id=chatId,
    model=settings and settings.model or nil,
    temperature=settings and settings.temperature or nil,
    system_prompt=settings and settings.system_prompt or nil,
    code_mode=settings and settings.code_mode or false,
    stream=false
  }
  return Http.request("POST", "/functions/v1/ai-chat", t, payload)
end

function M.getMemories()
  local t, err = token(); if not t then return nil, err end
  return Http.request("GET", "/rest/v1/memories?select=id,content,importance,source,created_at&order=importance.desc,created_at.desc", t)
end

function M.addMemory(content)
  local t, err = token(); if not t then return nil, err end
  return Http.request("POST", "/rest/v1/memories?select=id,content,importance", t,
    {content=content, source="user", importance=3}, {Prefer="return=representation"})
end

function M.deleteMemory(id)
  local t, err = token(); if not t then return nil, err end
  return Http.request("DELETE", "/rest/v1/memories?id=eq." .. query(id), t)
end

function M.getDocuments()
  local t, err = token(); if not t then return nil, err end
  local rows, e = Http.request("GET", "/rest/v1/documents?select=document_id,title,created_at&order=created_at.desc", t)
  if not rows then return nil, e end
  local seen, result = {}, {}
  for _, row in ipairs(rows) do
    if not seen[row.document_id] then
      seen[row.document_id] = true
      result[#result+1] = row
    end
  end
  return result
end

function M.addDocument(title, content)
  local t, err = token(); if not t then return nil, err end
  return Http.request("POST", "/functions/v1/ai-chat", t,
    {action="add_document", title=title, content=content})
end

function M.deleteDocument(documentId)
  local t, err = token(); if not t then return nil, err end
  return Http.request("DELETE", "/rest/v1/documents?document_id=eq." .. query(documentId), t)
end

function M.getProfile()
  local t, err = token(); if not t then return nil, err end
  local rows, e = Http.request("GET", "/rest/v1/profiles?select=display_name,system_prompt,preferences&limit=1", t)
  if not rows then return nil, e end
  return rows[1] or {}
end

function M.saveProfile(profile)
  local t, err = token(); if not t then return nil, err end
  profile.id = profile.id or nil
  return Http.request("POST", "/rest/v1/profiles?on_conflict=id", t, profile,
    {Prefer="resolution=merge-duplicates,return=representation"})
end

return M
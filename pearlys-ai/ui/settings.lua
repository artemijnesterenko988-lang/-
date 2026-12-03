local C=require("ui.common")
local T=require("ui.theme")
local M={}
function M.draw(s,w,h)
  C.header("Настройки","Параметры генерации и стиль ответа",w)
  C.field("Модель",s.model or "gpt-4o-mini",18,100,w-36,58,s.focus=="model")
  C.button("−",18,172,46,38,"temp_down")
  C.label("Температура: "..string.format("%.1f",s.temperature or 0.7),74,182,w-148,"small",T.text,"center")
  C.button("+",w-64,172,46,38,"temp_up")
  C.round(18,224,w-36,170,T.panel,10)
  C.label("Системный промпт",30,234,w-60,"small",T.muted)
  C.label(s.systemPrompt or "",30,258,w-60,"small",T.text)
  C.button("Редактировать промпт",18,404,w-36,38,"edit_prompt")
  C.button("Сохранить настройки",18,452,w-36,42,"save_settings",true)
  C.button("Выйти из аккаунта",18,508,w-36,38,"logout",false,true)
  C.nav(w,h,"settings")
end
return M
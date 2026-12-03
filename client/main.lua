local font, smallFont
local tabs={"Lua","Java","C#"}
local defaults={
 [1]='print("Hello from MultiCompiler!")\n\nfunction love.load()\n    print("LÖVE app started")\nend',
 [2]='public class Main {\n    public static void main(String[] args) {\n        System.out.println("Hello!");\n    }\n}',
 [3]='using System;\n\nclass Program {\n    static void Main() {\n        Console.WriteLine("Hello!");\n    }\n}'
}
local code={}
local activeTab=1
local projectName="MyProject"
local status="Локальный режим"
local output={"MultiCompiler — mobile IDE"}
local buttons={}
local screen="editor"
local email,password="", ""
local focus="code"
local Cloud,cloudError
local cloudReady=false
local cloudProjectId=nil
local currentBuildId=nil
local function log(s) table.insert(output,tostring(s)); if #output>50 then table.remove(output,1) end end
local function resetCode() code={[1]=defaults[1],[2]=defaults[2],[3]=defaults[3]} end
local function path(i) return "projects/"..projectName.."/"..({"main.lua","Main.java","Program.cs"})[i] end
local function saveLocal()
 love.filesystem.createDirectory("projects/"..projectName)
 for i=1,3 do local ok,err=love.filesystem.write(path(i),code[i]); if not ok then status="Ошибка сохранения";log(err);return false end end
 love.filesystem.write("projects/"..projectName.."/project.txt","MultiCompiler v1\n"..projectName)
 status="Сохранено на телефоне"; return true
end
local function openLocal()
 local loaded={}
 for i=1,3 do local data=love.filesystem.read(path(i)); if not data then status="Локальный проект не найден";return false end;loaded[i]=data end
 code=loaded;status="Проект открыт";return true
end
local function cloudInit()
 local ok,res=pcall(require,"cloud")
 if ok then Cloud=res;cloudReady=true else cloudError=tostring(res);cloudReady=false end
end
local function cloudSave()
 if not cloudReady then status="Облако недоступно: нет HTTPS-модулей";log(cloudError or "Проверь LuaSec/LuaSocket/dkjson");return end
 saveLocal()
 local lang=({"lua","java","csharp"})[activeTab]
 local file=({ "main.lua","Main.java","Program.cs" })[activeTab]
 local payload={name=projectName,language=lang,source_files={["main.lua"]=code[1],["Main.java"]=code[2],["Program.cs"]=code[3]}}
 if cloudProjectId then payload.id=cloudProjectId end
 local result,err=Cloud.saveProject(payload)
 if not result then status="Ошибка облака";log(err);return end
 cloudProjectId=result.project and result.project.id or cloudProjectId
 status="Проект отправлен в облако";log("Cloud save OK • "..tostring(cloudProjectId));return true
end
local function cloudList()
 if not cloudReady then status="HTTPS-модули не установлены";return end
 local result,err=Cloud.listProjects()
 if not result then status="Не удалось загрузить облако";log(err);return end
 local n=result.projects and #result.projects or 0
 status="Облако: проектов "..n
 for i,p in ipairs(result.projects or {}) do log(p.name.." ["..p.language.."]") end
end
function love.load()
 love.graphics.setDefaultFilter("nearest","nearest")
 font=love.graphics.newFont(15);smallFont=love.graphics.newFont(11);love.graphics.setFont(font)
 resetCode();if not openLocal() then saveLocal() end
 cloudInit()
 if not cloudReady then log("Cloud unavailable: "..(cloudError or "missing dependencies")) end
end
local function btn(x,y,w,h,label,action,active)
 love.graphics.setColor(active and .12 or .13,active and .38 or .16,active and .62 or .20,1)
 love.graphics.rectangle("fill",x,y,w,h,7,7)
 love.graphics.setColor(1,1,1,1);love.graphics.printf(label,x,y+h/2-7,w,"center")
 buttons[#buttons+1]={x=x,y=y,w=w,h=h,action=action}
end
local function inside(x,y,b) return x>=b.x and x<=b.x+b.w and y>=b.y and y<=b.y+b.h end
function love.draw()
 local w,h=love.graphics.getDimensions();love.graphics.clear(.045,.055,.075,1)
 love.graphics.setColor(.10,.12,.16,1);love.graphics.rectangle("fill",0,0,w,52)
 love.graphics.setColor(1,1,1,1);love.graphics.print("MultiCompiler",14,15)
 love.graphics.setFont(smallFont);love.graphics.setColor(.6,.75,1,1)
 love.graphics.printf(cloudReady and "CLOUD READY" or "LOCAL MODE",w-130,20,116,"right")
 love.graphics.setFont(font);buttons={}
 if screen=="login" then
  love.graphics.setColor(1,1,1,1);love.graphics.print("Supabase account",20,80)
  love.graphics.setColor(.12,.14,.18,1);love.graphics.rectangle("fill",18,120,w-36,42,6,6)
  love.graphics.rectangle("fill",18,176,w-36,42,6,6)
  love.graphics.setColor(.85,.88,.95,1);love.graphics.print(email=="" and "Email" or email,28,132)
  love.graphics.print(password=="" and "Password" or string.rep("*",#password),28,188)
  btn(18,238,(w-44)/2,42,"SIGN IN","signin")
  btn(26+(w-44)/2,238,(w-44)/2,42,"REGISTER","signup")
  btn(18,290,w-36,38,"BACK","back")
  love.graphics.setFont(smallFont);love.graphics.setColor(.7,.73,.8,1);love.graphics.printf(status,18,350,w-36,"left")
 else
  local tabW=math.min(70,(w-148)/3)
  for i,n in ipairs(tabs) do btn(14+(i-1)*(tabW+5),64,tabW,34,n,"tab"..i,activeTab==i) end
  btn(w-106,64,92,34,"BUILD","build")
  local gap=5;local aw=(w-28-gap*4)/5
  btn(14,106,aw,32,"SAVE","save")
  btn(19+aw,106,aw,32,"OPEN","open")
  btn(24+aw*2,106,aw,32,"NEW","new")
  btn(29+aw*3,106,aw,32,"CLOUD","cloud")
  btn(34+aw*4,106,aw,32,"STATUS","status")
  local ey=148;local eh=math.max(100,h-278)
  love.graphics.setColor(.075,.085,.11,1);love.graphics.rectangle("fill",14,ey,w-28,eh,7,7)
  love.graphics.setFont(smallFont);love.graphics.setColor(.55,.75,1,1)
  love.graphics.print(({"main.lua","Main.java","Program.cs"})[activeTab],24,ey+8)
  love.graphics.setColor(.88,.9,.95,1);love.graphics.setScissor(22,ey+26,w-44,eh-32)
  love.graphics.printf(code[activeTab],24,ey+30,w-48,"left")
  love.graphics.setScissor()
  love.graphics.setColor(.12,.14,.18,1);love.graphics.rectangle("fill",14,h-118,w-28,100,7,7)
  love.graphics.setColor(.55,.8,1,1);love.graphics.print("CONSOLE • "..status,22,h-110)
  love.graphics.setColor(.8,.83,.88,1)
  for i=math.max(1,#output-3),#output do love.graphics.print("> "..output[i],22,h-88+(i-math.max(1,#output-3))*16) end
  love.graphics.setFont(smallFont);love.graphics.setColor(.55,.6,.68,1)
  love.graphics.printf("Tap code to type • Account menu for cloud sign-in",14,h-14,w-28,"left")
  btn(w-106,14,92,30,"ACCOUNT","account")
 end
end
local function doBuild()
 saveLocal()
 if activeTab==1 then
  local fn=loadstring or load;local chunk,err=fn(code[1])
  if chunk then status="Lua syntax OK; Android packaging not configured" else status="Lua syntax error";log(err) end
  return
 end
 if not cloudReady or not Cloud.isSignedIn() then
  status="Войди в аккаунт для облачной сборки";screen="login";focus="email";love.keyboard.setTextInput(true);return
 end
 if not cloudSave() then return end
 local lang=({"lua","java","csharp"})[activeTab]
 local result,err=Cloud.enqueueBuild(cloudProjectId,lang)
 if not result then status="Не удалось поставить сборку";log(err);return end
 currentBuildId=result.build and result.build.id or nil
 status="Сборка в очереди";log("Build queued: "..tostring(currentBuildId))
end
local function checkBuild()
 if not currentBuildId then status="Нет активной сборки";return end
 local rows,err=Cloud.getBuild(currentBuildId)
 if not rows then status="Ошибка проверки сборки";log(err);return end
 local b=rows[1]
 if not b then status="Сборка не найдена";return end
 status="Build: "..tostring(b.status)
 if b.error_message then log(b.error_message) end
 if b.status=="succeeded" then
  local file,e=Cloud.getBuildDownload(currentBuildId)
  if file and file.download_url then love.system.openURL(file.download_url);status="Ссылка на APK открыта в браузере" else log(e or "APK download link unavailable") end
 end
end
local function doAuth(kind)
 if not cloudReady then
  status="Облако не подключено: HTTPS-модули недоступны"
  log(cloudError or "Установи совместимые LuaSec, LuaSocket и dkjson для Android.")
  return
 end
 email=email:match("^%s*(.-)%s*$") or ""
 if email=="" or not email:find("@",1,true) then status="Введи корректный email";return end
 if #password<6 then status="Пароль должен содержать минимум 6 символов";return end
 local data,err
 if kind=="signup" then data,err=Cloud.signUp(email,password) else data,err=Cloud.signIn(email,password) end
 if not data then status="Ошибка авторизации";log(err);return end
 if not Cloud.isSignedIn() then
  status="Аккаунт создан. Подтверди email, затем выполни вход."
  log("Supabase требует подтверждение почты. Проверь папку Спам.")
  return
 end
 status="Вход выполнен";screen="editor";focus="code";love.keyboard.setTextInput(false)
 log("Supabase sign-in successful");cloudList()
end
function love.textinput(t)
 if screen=="login" then
  if focus=="email" then email=email..t elseif focus=="password" then password=password..t end
 elseif focus=="code" then code[activeTab]=code[activeTab]..t end
end
function love.keypressed(key)
 if key=="escape" then if screen=="login" then screen="editor" else focus="none" end;love.keyboard.setTextInput(false);return end
 if key=="backspace" then
  if screen=="login" then if focus=="email" then email=email:sub(1,-2) elseif focus=="password" then password=password:sub(1,-2) end
  elseif focus=="code" then code[activeTab]=code[activeTab]:sub(1,-2) end
 elseif key=="return" then
  if screen=="login" and focus=="email" then focus="password"
  elseif screen=="editor" and focus=="code" then code[activeTab]=code[activeTab].."\n" end
 end
end
local function press(x,y)
 for _,b in ipairs(buttons) do if inside(x,y,b) then
  local a=b.action
  if a:match("^tab") then activeTab=tonumber(a:sub(4));focus="none"
  elseif a=="save" then saveLocal();log("Local save")
  elseif a=="open" then openLocal()
  elseif a=="new" then resetCode();projectName="MyProject";cloudProjectId=nil;currentBuildId=nil;status="Новый проект"
  elseif a=="cloud" then cloudSave()
  elseif a=="status" then if cloudReady and Cloud.isSignedIn() then checkBuild() else status="Сначала войди в аккаунт" end
  elseif a=="account" then screen="login";focus="email";love.keyboard.setTextInput(true)
  elseif a=="signin" or a=="signup" then doAuth(a)
  elseif a=="back" then screen="editor";focus="none";love.keyboard.setTextInput(false)
  elseif a=="build" then doBuild()
  end
  return
 end end
 if screen=="login" then
  if y>=120 and y<=162 then focus="email" elseif y>=176 and y<=218 then focus="password" end
  love.keyboard.setTextInput(true)
 elseif y>=148 and y<love.graphics.getHeight()-120 then focus="code";love.keyboard.setTextInput(true) end
end
function love.touchpressed(id,x,y) press(x,y) end
function love.mousepressed(x,y,b) if b==1 then press(x,y) end end
function love.quit() saveLocal() end

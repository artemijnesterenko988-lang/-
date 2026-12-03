local font, smallFont
local tabs = {"Lua", "Java", "C#"}
local activeTab = 1
local defaults = {
    [1] = 'print("Hello from MultiCompiler!")\n\nfunction love.load()\n    print("LÖVE app started")\nend',
    [2] = 'public class Main {\n    public static void main(String[] args) {\n        System.out.println("Hello!");\n    }\n}',
    [3] = 'using System;\n\nclass Program {\n    static void Main() {\n        Console.WriteLine("Hello!");\n    }\n}'
}
local code = {}
local projectName = "MyProject"
local status = "Готово. Проект хранится на устройстве."
local output = {"MultiCompiler 0.2 — local projects"}
local scrollY = 0
local editorFocused = false
local buttons = {}

local function log(s)
    table.insert(output, tostring(s))
    if #output > 80 then table.remove(output, 1) end
end

local function dims()
    return love.graphics.getDimensions()
end

local function resetCode()
    code = {[1]=defaults[1], [2]=defaults[2], [3]=defaults[3]}
end

local function projectPath(tab)
    local names = {"main.lua", "Main.java", "Program.cs"}
    return "projects/" .. projectName .. "/" .. names[tab]
end

local function saveProject()
    love.filesystem.createDirectory("projects/" .. projectName)
    local files = {
        {projectPath(1), code[1]},
        {projectPath(2), code[2]},
        {projectPath(3), code[3]}
    }
    for _, item in ipairs(files) do
        local ok, err = love.filesystem.write(item[1], item[2])
        if not ok then
            status = "Ошибка сохранения"
            log(err or "Не удалось записать файл")
            return false
        end
    end
    love.filesystem.write("projects/" .. projectName .. "/project.txt", "MultiCompiler project v1\n" .. projectName)
    status = "Проект сохранён локально"
    log("Сохранено: " .. projectName)
    return true
end

local function openProject()
    local names = {"main.lua", "Main.java", "Program.cs"}
    local loaded = {}
    for i, name in ipairs(names) do
        local path = "projects/" .. projectName .. "/" .. name
        if not love.filesystem.getInfo(path) then
            status = "Проект не найден"
            log("Нет файла " .. path .. ". Сначала нажми SAVE.")
            return false
        end
        local data, err = love.filesystem.read(path)
        if not data then
            status = "Ошибка открытия"
            log(err or path)
            return false
        end
        loaded[i] = data
    end
    code = loaded
    status = "Проект открыт: " .. projectName
    log("Открыт проект " .. projectName)
    return true
end

local function newProject()
    projectName = "MyProject"
    resetCode()
    activeTab = 1
    scrollY = 0
    status = "Создан новый проект"
    log("Новый проект создан")
end

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    font = love.graphics.newFont(16)
    smallFont = love.graphics.newFont(12)
    love.graphics.setFont(font)
    resetCode()
    if love.filesystem.getInfo("projects/" .. projectName .. "/main.lua") then
        openProject()
    else
        saveProject()
    end
end

local function drawButton(x,y,w,h,label,active)
    love.graphics.setColor(active and .20 or .13, active and .48 or .16, active and .72 or .20, 1)
    love.graphics.rectangle("fill",x,y,w,h,8,8)
    love.graphics.setColor(1,1,1,1)
    love.graphics.printf(label,x,y+h/2-8,w,"center")
end

local function hit(x,y,b)
    return x>=b.x and x<=b.x+b.w and y>=b.y and y<=b.y+b.h
end

function love.draw()
    local w,h = dims()
    love.graphics.clear(.055,.065,.085,1)
    love.graphics.setColor(.10,.12,.16,1)
    love.graphics.rectangle("fill",0,0,w,58)
    love.graphics.setColor(1,1,1,1)
    love.graphics.print("MultiCompiler",16,17)
    love.graphics.setFont(smallFont)
    love.graphics.setColor(.55,.75,1,1)
    love.graphics.printf(projectName, w-150, 22, 134, "right")
    love.graphics.setFont(font)

    buttons = {}
    local top = 70
    local tabW = math.min(72, (w-150)/3)
    for i,name in ipairs(tabs) do
        local x = 16+(i-1)*(tabW+6)
        drawButton(x,top,tabW,36,name,activeTab==i)
        buttons[#buttons+1] = {x=x,y=top,w=tabW,h=36,tab=i}
    end
    local buildW = 92
    local buildX = w-buildW-16
    drawButton(buildX,top,buildW,36,"BUILD APK",false)
    buttons[#buttons+1] = {x=buildX,y=top,w=buildW,h=36,action="build"}

    local actionsY = 114
    local gap = 8
    local actionW = (w-32-gap*2)/3
    local actions = {{"SAVE","save"},{"OPEN","open"},{"NEW","new"}}
    for i,a in ipairs(actions) do
        local x=16+(i-1)*(actionW+gap)
        drawButton(x,actionsY,actionW,32,a[1],false)
        buttons[#buttons+1]={x=x,y=actionsY,w=actionW,h=32,action=a[2]}
    end

    local editorY, editorH = 158, math.max(130,h-282)
    love.graphics.setColor(.075,.085,.11,1)
    love.graphics.rectangle("fill",16,editorY,w-32,editorH,8,8)
    love.graphics.setFont(smallFont)
    love.graphics.setColor(.55,.75,1,1)
    love.graphics.print(({ "main.lua", "Main.java", "Program.cs" })[activeTab],26,editorY+8)
    love.graphics.setScissor(24,editorY+28,w-48,editorH-36)
    love.graphics.setColor(.86,.90,.96,1)
    love.graphics.printf(code[activeTab],28,editorY+34-scrollY,w-56,"left")
    love.graphics.setScissor()

    love.graphics.setColor(.12,.14,.18,1)
    love.graphics.rectangle("fill",16,h-112,w-32,96,8,8)
    love.graphics.setFont(smallFont)
    love.graphics.setColor(.50,.80,1,1)
    love.graphics.print("CONSOLE  •  "..status,26,h-104)
    love.graphics.setColor(.78,.82,.88,1)
    local first=math.max(1,#output-3)
    for i=first,#output do
        love.graphics.print("> "..output[i],26,h-82+(i-first)*17)
    end
    love.graphics.setFont(smallFont)
    love.graphics.setColor(.55,.60,.68,1)
    love.graphics.printf("Тапни по коду для ввода • SAVE сохраняет на телефоне",16,h-14,w-32,"left")
end

function love.textinput(t)
    if editorFocused then
        code[activeTab] = code[activeTab] .. t
    end
end

function love.keypressed(key)
    if key=="backspace" and editorFocused then
        code[activeTab] = code[activeTab]:sub(1,-2)
    elseif key=="return" and editorFocused then
        code[activeTab] = code[activeTab] .. "\n"
    elseif key=="escape" then
        editorFocused = false
        love.keyboard.setTextInput(false)
    end
end

local function build()
    saveProject()
    if activeTab==1 then
        local compiler = loadstring or load
        local chunk,err = compiler(code[1])
        if chunk then
            status = "Lua: синтаксис OK (пока не APK)"
            log("Lua syntax check: OK")
        else
            status = "Ошибка Lua"
            log(err)
        end
    elseif activeTab==2 then
        status = "Java: ожидает облачную сборку"
        log("Java source saved. Cloud build connection pending.")
    else
        status = "C#: ожидает облачную сборку"
        log("C# source saved. Cloud build connection pending.")
    end
end

local function handlePress(x,y)
    local w,h=dims()
    for _,b in ipairs(buttons) do
        if hit(x,y,b) then
            if b.tab then
                activeTab=b.tab
                editorFocused=false
                love.keyboard.setTextInput(false)
            elseif b.action=="build" then
                editorFocused=false
                love.keyboard.setTextInput(false)
                build()
            elseif b.action=="save" then
                editorFocused=false
                love.keyboard.setTextInput(false)
                saveProject()
            elseif b.action=="open" then
                editorFocused=false
                love.keyboard.setTextInput(false)
                openProject()
            elseif b.action=="new" then
                editorFocused=false
                love.keyboard.setTextInput(false)
                newProject()
            end
            return
        end
    end
    if y>=158 and y<h-120 then
        editorFocused=true
        love.keyboard.setTextInput(true)
    end
end

function love.touchpressed(id,x,y,dx,dy,pressure)
    handlePress(x,y)
end

function love.mousepressed(x,y,button)
    if button==1 then handlePress(x,y) end
end

function love.quit()
    saveProject()
end

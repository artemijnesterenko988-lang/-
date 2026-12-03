local font, smallFont
local tabs = {"Lua", "Java", "C#"}
local activeTab = 1
local code = {
    [1] = 'print("Hello from MultiCompiler!")\n\nfunction love.load()\n    print("LÖVE app started")\nend',
    [2] = 'public class Main {\n    public static void main(String[] args) {\n        System.out.println("Hello!");\n    }\n}',
    [3] = 'using System;\n\nclass Program {\n    static void Main() {\n        Console.WriteLine("Hello!");\n    }\n}'
}
local status = "Готово. Выбери язык и открой редактор."
local output = {"MultiCompiler 0.1 — mobile workspace"}
local scrollY = 0
local editorFocused = false
local keyboard = ""
local buttons = {}
local function log(s)
    table.insert(output, tostring(s))
    if #output > 80 then table.remove(output, 1) end
end
local function dims()
    return love.graphics.getDimensions()
end
function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    font = love.graphics.newFont(16)
    smallFont = love.graphics.newFont(12)
    love.graphics.setFont(font)
end
local function drawButton(x,y,w,h,label,active)
    love.graphics.setColor(active and .20 or .13, active and .48 or .16, active and .72 or .20, 1)
    love.graphics.rectangle("fill",x,y,w,h,8,8)
    love.graphics.setColor(1,1,1,1)
    love.graphics.printf(label,x,y+h/2-9,w,"center")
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
    love.graphics.print("HYBRID MOBILE IDE",w-160,22)
    love.graphics.setFont(font)
    buttons = {}
    local top = 72
    for i,name in ipairs(tabs) do
        local x = 16+(i-1)*92
        drawButton(x,top,82,38,name,activeTab==i)
        buttons[#buttons+1] = {x=x,y=top,w=82,h=38,tab=i}
    end
    local buildX = w-126
    drawButton(buildX,top,110,38,"BUILD APK",false)
    buttons[#buttons+1] = {x=buildX,y=top,w=110,h=38,action="build"}
    local editorY, editorH = 124, math.max(180,h-250)
    love.graphics.setColor(.075,.085,.11,1)
    love.graphics.rectangle("fill",16,editorY,w-32,editorH,8,8)
    love.graphics.setScissor(24,editorY+8,w-48,editorH-16)
    love.graphics.setColor(.86,.90,.96,1)
    love.graphics.printf(code[activeTab],28,editorY+12-scrollY,w-56,"left")
    love.graphics.setScissor()
    love.graphics.setColor(.12,.14,.18,1)
    love.graphics.rectangle("fill",16,h-112,w-32,96,8,8)
    love.graphics.setFont(smallFont)
    love.graphics.setColor(.50,.80,1,1)
    love.graphics.print("CONSOLE  •  "..status,26,h-104)
    love.graphics.setColor(.78,.82,.88,1)
    local first = math.max(1,#output-3)
    for i=first,#output do
        love.graphics.print("> "..output[i],26,h-82+(i-first)*17)
    end
    love.graphics.setFont(font)
    love.graphics.setColor(.55,.60,.68,1)
    love.graphics.print("Редактор: нажми на область кода, чтобы открыть клавиатуру",18,h-14)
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
    end
end
local function build()
    if activeTab==1 then
        local chunk,err = loadstring(code[1])
        if chunk then
            status = "Lua: синтаксис OK (это ещё не APK)"
            log("Lua syntax check: OK")
        else
            status = "Ошибка Lua"
            log(err)
        end
    elseif activeTab==2 then
        status = "Java: нужна облачная сборка"
        log("Java APK build ещё не подключена. Исходник сохранён в редакторе.")
    else
        status = "C#: нужна облачная сборка"
        log("C# APK build ещё не подключена. Исходник сохранён в редакторе.")
    end
end
function love.touchpressed(id,x,y,dx,dy,pressure)
    local w,h = dims()
    for _,b in ipairs(buttons) do
        if hit(x,y,b) then
            if b.tab then activeTab=b.tab; editorFocused=false
            elseif b.action=="build" then build() end
            return
        end
    end
    if y>=124 and y<h-120 then
        editorFocused=true
        love.keyboard.setTextInput(true)
    end
end
function love.mousepressed(x,y,button)
    if button~=1 then return end
    local w,h = dims()
    for _,b in ipairs(buttons) do
        if hit(x,y,b) then
            if b.tab then activeTab=b.tab; editorFocused=false
            elseif b.action=="build" then build() end
            return
        end
    end
    if y>=124 and y<h-120 then
        editorFocused=true
        love.keyboard.setTextInput(true)
    end
end

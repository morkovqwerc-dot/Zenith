--[[
    Test16 — исполнитель Lua-кода для Roblox Studio (dev-инструмент)

    Что делает:
      * запускает введённый Lua-код внутри Roblox Studio (контекст плагина: Edit / Play),
      * показывает print / warn / ошибки / возвращаемое значение в собственном логе,
      * умеет вставлять код как LocalScript (StarterPlayerScripts) или Script (ServerScriptService)
        для проверки в Play-режиме,
      * запоминает последний введённый код в настройках плагина.

    Важно: это инструмент ТОЛЬКО для Roblox Studio. Он не инжектится в клиент Roblox
    и не обходит защиту — обычный плагин для разработки и тестирования.
]]

local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local ServerScriptService = game:GetService("ServerScriptService")

local COLORS = {
    bg       = Color3.fromRGB(17, 19, 26),
    panel    = Color3.fromRGB(26, 29, 39),
    panel2   = Color3.fromRGB(33, 37, 51),
    stroke   = Color3.fromRGB(45, 50, 68),
    text     = Color3.fromRGB(235, 238, 245),
    dim      = Color3.fromRGB(138, 146, 166),
    accent   = Color3.fromRGB(108, 99, 255),
    green    = Color3.fromRGB(40, 170, 100),
    greenHov = Color3.fromRGB(48, 196, 116),
    red      = Color3.fromRGB(200, 60, 50),
    redHov   = Color3.fromRGB(224, 74, 62),
    gray     = Color3.fromRGB(54, 60, 78),
    grayHov  = Color3.fromRGB(68, 76, 98),
    yellow   = Color3.fromRGB(241, 196, 15),
    btnText  = Color3.fromRGB(245, 247, 250),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function stringify(v)
    local ok, res = pcall(tostring, v)
    if ok then return res end
    return "<" .. typeof(v) .. ">"
end

local function joinArgs(...)
    local packed = table.pack(...)
    local out = {}
    for i = 1, packed.n do
        out[i] = stringify(packed[i])
    end
    return table.concat(out, " ")
end

------------------------------------------------------------------------------
-- Окно плагина
------------------------------------------------------------------------------
local toolbar = plugin:CreateToolbar("Test16")
local toolbarButton = toolbar:CreateButton(
    "Test16 Executor",
    "Открыть Test16 — исполнитель кода для Studio",
    "rbxassetid://4458901886"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Right,
    false,
    false,
    430,
    560,
    360,
    420
)
local widget = plugin:CreateDockWidgetPluginGui("Test16StudioExecutor", widgetInfo)
widget.Title = "Test16 — Studio Executor"

local root = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = COLORS.bg,
    BorderSizePixel = 0,
}, widget)

-- Заголовок
local header = new("Frame", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundTransparency = 1,
}, root)

new("TextLabel", {
    Position = UDim2.fromOffset(12, 0),
    Size = UDim2.new(1, -170, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "Test16",
    TextColor3 = COLORS.text,
    TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

new("TextLabel", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(160, 22),
    BackgroundTransparency = 1,
    Font = Enum.Font.Code,
    Text = "STUDIO EXECUTOR",
    TextColor3 = COLORS.dim,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
}, header)

-- Редактор кода
local editorFrame = new("Frame", {
    Position = UDim2.fromOffset(10, 44),
    Size = UDim2.new(1, -20, 0, 190),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, root)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, editorFrame)
new("UIStroke", { Color = COLORS.stroke, Thickness = 1 }, editorFrame)

local editor = new("TextBox", {
    Position = UDim2.fromOffset(10, 8),
    Size = UDim2.new(1, -20, 1, -16),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "-- Введи Lua-код и нажми «Запустить»...",
    PlaceholderColor3 = COLORS.dim,
    MultiLine = true,
    ClearTextOnFocus = false,
    TextWrapped = false,
    ClipsDescendants = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Font = Enum.Font.Code,
    TextColor3 = COLORS.text,
    TextSize = 14,
}, editorFrame)

-- Кнопки
local function makeButton(parent, text, position, size, color, hoverColor, textSize)
    local btn = new("TextButton", {
        Position = position,
        Size = size,
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = COLORS.btnText,
        TextSize = textSize or 13,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(0, 7) }, btn)
    btn.MouseEnter:Connect(function() btn.BackgroundColor3 = hoverColor end)
    btn.MouseLeave:Connect(function() btn.BackgroundColor3 = color end)
    return btn
end

local runBtn = makeButton(root, "▶  Запустить", UDim2.fromOffset(10, 244), UDim2.new(0, 130, 0, 32), COLORS.green, COLORS.greenHov)
local stopBtn = makeButton(root, "Стоп", UDim2.fromOffset(146, 244), UDim2.new(0, 72, 0, 32), COLORS.red, COLORS.redHov)
local clearBtn = makeButton(root, "Очистить", UDim2.fromOffset(224, 244), UDim2.new(0, 92, 0, 32), COLORS.gray, COLORS.grayHov)
local exampleBtn = makeButton(root, "Пример", UDim2.new(1, -10, 0, 244), UDim2.new(0, 100, 0, 32), COLORS.panel2, COLORS.grayHov)
exampleBtn.AnchorPoint = Vector2.new(1, 0)

local insertLocalBtn = makeButton(
    root, "→ LocalScript (клиент)", UDim2.fromOffset(10, 282), UDim2.new(0, 160, 0, 28),
    COLORS.panel2, COLORS.grayHov, 12
)
local insertServerBtn = makeButton(
    root, "→ Script (сервер)", UDim2.fromOffset(176, 282), UDim2.new(0, 140, 0, 28),
    COLORS.panel2, COLORS.grayHov, 12
)
local modeLabel = new("TextLabel", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -10, 0, 296),
    Size = UDim2.fromOffset(140, 20),
    BackgroundTransparency = 1,
    Font = Enum.Font.Code,
    Text = "",
    TextColor3 = COLORS.dim,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
}, root)

-- Область вывода
new("TextLabel", {
    Position = UDim2.fromOffset(12, 318),
    Size = UDim2.new(0, 100, 0, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "Вывод",
    TextColor3 = COLORS.text,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root)

new("TextLabel", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 318),
    Size = UDim2.fromOffset(260, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "print / warn / ошибки / возврат",
    TextColor3 = COLORS.dim,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
}, root)

local outputFrame = new("Frame", {
    Position = UDim2.fromOffset(10, 340),
    Size = UDim2.new(1, -20, 1, -350),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, root)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, outputFrame)
new("UIStroke", { Color = COLORS.stroke, Thickness = 1 }, outputFrame)

local logScroll = new("ScrollingFrame", {
    Position = UDim2.fromOffset(8, 8),
    Size = UDim2.new(1, -16, 1, -16),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = COLORS.gray,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, outputFrame)
new("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, logScroll)
new("UIPadding", {
    PaddingTop = UDim.new(0, 2),
    PaddingBottom = UDim.new(0, 2),
    PaddingLeft = UDim.new(0, 4),
    PaddingRight = UDim.new(0, 4),
}, logScroll)

------------------------------------------------------------------------------
-- Лог
------------------------------------------------------------------------------
local logOrder = 0

local function scrollLogToBottom()
    task.defer(function()
        if logScroll.Parent then
            local canvasY = logScroll.AbsoluteCanvasSize.Y
            local windowY = logScroll.AbsoluteWindowSize.Y
            logScroll.CanvasPosition = Vector2.new(0, math.max(0, canvasY - windowY))
        end
    end)
end

local function addLog(kind, message)
    logOrder = logOrder + 1

    local color = COLORS.text
    local tag = "LOG"
    if kind == "print" then
        tag = "PRINT"
    elseif kind == "warn" then
        tag = "WARN"
        color = COLORS.yellow
    elseif kind == "error" then
        tag = "ERROR"
        color = COLORS.red
    elseif kind == "info" then
        tag = "TEST16"
        color = COLORS.accent
    end

    new("TextLabel", {
        LayoutOrder = logOrder,
        Size = UDim2.new(1, -8, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Font = Enum.Font.Code,
        Text = ("[%s] %s"):format(tag, stringify(message)),
        TextColor3 = color,
        TextSize = 13,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
    }, logScroll)

    scrollLogToBottom()
end

local function clearLog()
    for _, child in ipairs(logScroll:GetChildren()) do
        if child:IsA("TextLabel") then
            child:Destroy()
        end
    end
    logOrder = 0
end

------------------------------------------------------------------------------
-- Выполнение кода
------------------------------------------------------------------------------
local basePrint = print
local baseWarn = warn
local runningThread = nil

local function saveCode()
    pcall(function()
        plugin:SetSetting("Test16_LastCode", editor.Text)
    end)
end

local function runCode()
    if runningThread then
        addLog("info", "Код уже выполняется — сначала нажми «Стоп»")
        return
    end

    local src = editor.Text
    if not src or src:match("^%s*$") then
        addLog("info", "Пустой код — нечего запускать")
        return
    end
    saveCode()

    local mode = RunService:IsRunning() and "Play/Test" or "Edit"
    addLog("info", "Запуск кода в контексте Studio (" .. mode .. ")")

    local chunk, err = loadstring(src, "Test16Code")
    if not chunk then
        addLog("error", "Ошибка компиляции: " .. tostring(err))
        return
    end

    -- Своё окружение, чтобы перехватывать print/warn (они всё равно дублируются в Output Studio)
    local okEnv, baseEnv = pcall(getfenv)
    if okEnv and type(baseEnv) == "table" then
        local env = setmetatable({
            plugin = plugin,
            print = function(...)
                basePrint(...)
                addLog("print", joinArgs(...))
            end,
            warn = function(...)
                baseWarn(...)
                addLog("warn", joinArgs(...))
            end,
        }, { __index = baseEnv })
        pcall(setfenv, chunk, env)
    end

    runningThread = task.spawn(function()
        local result = table.pack(pcall(chunk))
        if not result[1] then
            addLog("error", tostring(result[2]))
        elseif result.n > 1 then
            local values = {}
            for i = 2, result.n do
                values[#values + 1] = stringify(result[i])
            end
            addLog("info", "Возврат: " .. table.concat(values, ", "))
        else
            addLog("info", "Выполнено без ошибок")
        end
        runningThread = nil
    end)
end

local function stopCode()
    if not runningThread then
        addLog("info", "Сейчас ничего не выполняется")
        return
    end
    local ok = pcall(task.cancel, runningThread)
    runningThread = nil
    if ok then
        addLog("info", "Выполнение остановлено")
    else
        addLog("warn", "Не удалось остановить поток")
    end
end

local function insertScriptAs(className, name, parent)
    local src = editor.Text
    if not src or src:match("^%s*$") then
        addLog("info", "Пустой код — нечего вставлять")
        return
    end
    if not parent then
        addLog("error", "Не найден контейнер для " .. className)
        return
    end
    saveCode()

    local old = parent:FindFirstChild(name)
    if old then old:Destroy() end

    local s = Instance.new(className)
    s.Name = name
    s.Source = src
    s.Parent = parent

    addLog("info", ("Создан %s «%s» в %s — нажми Play, чтобы выполнить"):format(className, name, parent:GetFullName()))
end

local EXAMPLE = [==[
-- Пример для Test16 Studio Executor
local squares = {}
for i = 1, 8 do
    squares[#squares + 1] = i * i
end

print("Квадраты 1..8:", table.concat(squares, ", "))
print("PlaceId:", game.PlaceId, "| Studio:", game:GetService("RunService"):IsStudio())
print("Объектов в Workspace:", #workspace:GetChildren())

local cfg = { Version = "5.0", ESP = { Enabled = true } }
cfg.ESP.Enabled = not cfg.ESP.Enabled
return cfg
]==]

runBtn.MouseButton1Click:Connect(runCode)
stopBtn.MouseButton1Click:Connect(stopCode)
clearBtn.MouseButton1Click:Connect(clearLog)
exampleBtn.MouseButton1Click:Connect(function()
    editor.Text = EXAMPLE
    addLog("info", "Загружен пример — нажми «Запустить»")
end)
insertLocalBtn.MouseButton1Click:Connect(function()
    insertScriptAs("LocalScript", "Test16_Client", StarterPlayer:FindFirstChild("StarterPlayerScripts"))
end)
insertServerBtn.MouseButton1Click:Connect(function()
    insertScriptAs("Script", "Test16_Server", ServerScriptService)
end)
toolbarButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)

------------------------------------------------------------------------------
-- Старт
------------------------------------------------------------------------------
local okSaved, saved = pcall(function()
    return plugin:GetSetting("Test16_LastCode")
end)
if okSaved and type(saved) == "string" and #saved > 0 then
    editor.Text = saved
else
    editor.Text = EXAMPLE
end

local function updateModeLabel()
    modeLabel.Text = RunService:IsRunning() and "Режим: Play/Test" or "Режим: Edit"
end
updateModeLabel()
RunService.Changed:Connect(updateModeLabel)

pcall(function()
    plugin.Unloading:Connect(function()
        saveCode()
    end)
end)

widget.Enabled = true
addLog("info", "Test16 готов. Код выполняется внутри Roblox Studio (контекст плагина).")

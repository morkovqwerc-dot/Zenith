local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local UI = {
    Screen = nil,
    Frame = nil,
    Visible = false,
    Destroyed = false,
    Connections = {},
    Refreshers = {},
}

local C = {
    Bg        = Color3.fromRGB(17, 19, 26),
    Row       = Color3.fromRGB(31, 35, 48),
    RowHover  = Color3.fromRGB(39, 44, 60),
    Accent    = Color3.fromRGB(108, 99, 255),
    Off       = Color3.fromRGB(54, 60, 78),
    Text      = Color3.fromRGB(235, 238, 245),
    Dim       = Color3.fromRGB(138, 146, 166),
    Red       = Color3.fromRGB(225, 66, 66),
    RedHover  = Color3.fromRGB(245, 84, 84),
    Stroke    = Color3.fromRGB(45, 50, 68),
    White     = Color3.fromRGB(255, 255, 255),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(obj, r)
    return new("UICorner", {CornerRadius = UDim.new(0, r or 6)}, obj)
end

local function stroke(obj, color, thickness)
    return new("UIStroke", {Color = color, Thickness = thickness or 1}, obj)
end

local function getGuiParent()
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(UI.Connections, c)
    return c
end

-- Строка с переключателем: label слева, свитч справа
local function makeToggle(parent, labelText, get, set, order)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = C.Row,
        BorderSizePixel = 0,
        LayoutOrder = order,
    }, parent)
    corner(row, 6)

    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -64, 1, 0),
        Font = Enum.Font.Gotham,
        Text = labelText,
        TextColor3 = C.Text,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)

    local sw = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(36, 18),
        BackgroundColor3 = C.Off,
        BorderSizePixel = 0,
    }, row)
    corner(sw, 9)

    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = C.White,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, sw)
    corner(knob, 7)

    local function refresh()
        local on = get() and true or false
        sw.BackgroundColor3 = on and C.Accent or C.Off
        knob.Position = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
    end

    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, row)

    connect(btn.MouseEnter, function() row.BackgroundColor3 = C.RowHover end)
    connect(btn.MouseLeave, function() row.BackgroundColor3 = C.Row end)
    connect(btn.MouseButton1Click, function()
        set(not get())
        UI.Refresh()
    end)

    refresh()
    table.insert(UI.Refreshers, refresh)
    return row
end

function UI.init(ctx)
    if UI.Screen then return end
    UI.Destroyed = false
    UI.Connections = {}
    UI.Refreshers = {}

    local Config = ctx.Config

    local gui = new("ScreenGui", {
        Name = "ZenithUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
        DisplayOrder = 999,
    }, getGuiParent())
    UI.Screen = gui

    local frame = new("Frame", {
        Name = "Main",
        Size = UDim2.fromOffset(470, 400),
        Position = UDim2.new(0.5, -235, 0.5, -200),
        BackgroundColor3 = C.Bg,
        BorderSizePixel = 0,
        Visible = false,
    }, gui)
    UI.Frame = frame
    corner(frame, 12)
    stroke(frame, C.Stroke, 1)

    -- Заголовок (за него таскаем окно)
    local title = new("Frame", {
        Name = "TitleBar",
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
    }, frame)

    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -100, 1, 0),
        Font = Enum.Font.GothamBold,
        Text = "ZENITH",
        TextColor3 = C.Text,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, title)

    new("TextLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 0),
        Size = UDim2.fromOffset(90, 44),
        Font = Enum.Font.Gotham,
        Text = "v" .. tostring(ctx.Version or ""),
        TextColor3 = C.Dim,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, title)

    -- Сайдбар с вкладками
    local sidebar = new("Frame", {
        Position = UDim2.fromOffset(8, 44),
        Size = UDim2.new(0, 112, 1, -52),
        BackgroundTransparency = 1,
    }, frame)
    new("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, sidebar)

    -- Контент
    local content = new("Frame", {
        Position = UDim2.fromOffset(128, 44),
        Size = UDim2.new(1, -140, 1, -52),
        BackgroundTransparency = 1,
    }, frame)

    local pages, tabButtons = {}, {}
    local orders = {}

    local function createPage(name)
        local page = new("ScrollingFrame", {
            Name = name,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = C.Off,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
        }, content)
        new("UIListLayout", {
            Padding = UDim.new(0, 5),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, page)
        pages[name] = page
        return page
    end

    local function selectTab(name)
        for n, p in pairs(pages) do p.Visible = (n == name) end
        for n, b in pairs(tabButtons) do
            local active = (n == name)
            b.BackgroundColor3 = active and C.Accent or C.Row
            b.TextColor3 = active and C.White or C.Dim
        end
    end

    local function createTab(name, text, order)
        local btn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundColor3 = C.Row,
            BorderSizePixel = 0,
            Text = text,
            Font = Enum.Font.GothamMedium,
            TextColor3 = C.Dim,
            TextSize = 13,
            AutoButtonColor = false,
            LayoutOrder = order,
        }, sidebar)
        corner(btn, 7)
        tabButtons[name] = btn
        connect(btn.MouseButton1Click, function() selectTab(name) end)
        return btn
    end

    local function addToggle(pageName, label, get, set)
        orders[pageName] = (orders[pageName] or 0) + 1
        return makeToggle(pages[pageName], label, get, set, orders[pageName])
    end

    -- Вкладки
    createTab("ESP", "ESP", 1)
    createTab("Aimbot", "Aimbot", 2)
    createTab("Settings", "Настройки", 3)

    createPage("ESP")
    createPage("Aimbot")
    createPage("Settings")

    ---------------------------------------------------------------- ESP
    local function espSetter(key)
        return function(v)
            Config.ESP[key] = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end
    end

    addToggle("ESP", "ESP включён",     function() return Config.ESP.Enabled end,    espSetter("Enabled"))
    addToggle("ESP", "Рамка (Box)",     function() return Config.ESP.Box end,        espSetter("Box"))
    addToggle("ESP", "Уголки",          function() return Config.ESP.CornerBox end,  espSetter("CornerBox"))
    addToggle("ESP", "Заливка",         function() return Config.ESP.Fill end,       espSetter("Fill"))
    addToggle("ESP", "Подсветка (Chams)", function() return Config.ESP.Chams end,    espSetter("Chams"))
    addToggle("ESP", "Линии (Tracer)",  function() return Config.ESP.Tracer end,     espSetter("Tracer"))
    addToggle("ESP", "Имя",             function() return Config.ESP.Name end,       espSetter("Name"))
    addToggle("ESP", "Здоровье",        function() return Config.ESP.Health end,     espSetter("Health"))
    addToggle("ESP", "Дистанция",       function() return Config.ESP.Distance end,   espSetter("Distance"))
    addToggle("ESP", "Круг на голове",  function() return Config.ESP.HeadCircle end, espSetter("HeadCircle"))

    ---------------------------------------------------------------- Aimbot
    local function aimSetter(key)
        return function(v)
            Config.Aim[key] = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end
    end

    addToggle("Aimbot", "Aimbot включён",       function() return Config.Aim.Enabled end,  aimSetter("Enabled"))
    addToggle("Aimbot", "Показывать FOV круг",  function() return Config.Aim.ShowFOV end,  aimSetter("ShowFOV"))
    addToggle("Aimbot", "Игнорировать союзников", function() return Config.Aim.TeamCheck end, aimSetter("TeamCheck"))
    addToggle("Aimbot", "Режим Toggle (вместо Hold)", function() return Config.Aim.Activation == "Toggle" end, function(v)
        Config.Aim.Activation = v and "Toggle" or "Hold"
        if ctx.onAimChanged then ctx.onAimChanged() end
    end)

    ---------------------------------------------------------------- Settings
    orders["Settings"] = 0
    local function nextOrder()
        orders["Settings"] = orders["Settings"] + 1
        return orders["Settings"]
    end

    new("TextLabel", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, -4, 0, 48),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "Выгрузка полностью отключает ESP, Aimbot, убирает отрисовку и закрывает меню. После этого скрипт можно запустить заново.",
        TextColor3 = C.Dim,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
    }, pages["Settings"])

    local unloadBtn = new("TextButton", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, -4, 0, 38),
        BackgroundColor3 = C.Red,
        BorderSizePixel = 0,
        Text = "Выгрузить скрипт (Unload)",
        Font = Enum.Font.GothamBold,
        TextColor3 = C.White,
        TextSize = 14,
        AutoButtonColor = false,
    }, pages["Settings"])
    corner(unloadBtn, 8)
    connect(unloadBtn.MouseEnter, function() unloadBtn.BackgroundColor3 = C.RedHover end)
    connect(unloadBtn.MouseLeave, function() unloadBtn.BackgroundColor3 = C.Red end)
    connect(unloadBtn.MouseButton1Click, function()
        if ctx.onUnload then task.defer(ctx.onUnload) end
    end)

    new("TextLabel", {
        LayoutOrder = nextOrder(),
        Size = UDim2.new(1, -4, 0, 18),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = ("Меню: %s"):format(tostring(ctx.ToggleKey or "Insert")),
        TextColor3 = C.Dim,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, pages["Settings"])

    -- Перетаскивание окна
    local dragging = false
    local dragStart, startPos
    connect(title.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if c then c:Disconnect() end
                end
            end)
        end
    end)
    connect(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    selectTab("ESP")
end

function UI.Refresh()
    for _, fn in ipairs(UI.Refreshers) do
        pcall(fn)
    end
end

function UI.Show()
    if UI.Destroyed or not UI.Frame then return end
    UI.Visible = true
    UI.Frame.Visible = true
    UI.Refresh()
end

function UI.Hide()
    if not UI.Frame then return end
    UI.Visible = false
    UI.Frame.Visible = false
end

function UI.Toggle()
    if UI.Visible then UI.Hide() else UI.Show() end
end

function UI.Destroy()
    if UI.Destroyed then return end
    UI.Destroyed = true
    UI.Visible = false
    for _, c in ipairs(UI.Connections) do
        pcall(function() c:Disconnect() end)
    end
    UI.Connections = {}
    UI.Refreshers = {}
    if UI.Screen then
        pcall(function() UI.Screen:Destroy() end)
    end
    UI.Screen = nil
    UI.Frame = nil
end

return UI

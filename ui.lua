-- ui.lua — меню Zenith на WindUI (современный Roblox UI-фреймворк)
-- Ссылка на библиотеку: https://github.com/Footagesus/WindUI

local UI = {
    Lib = nil,
    Window = nil,
    Visible = false,
    Destroyed = false,
    Toggles = {},
}

local WINDUI_URL = "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"

local function addToggle(tab, title, desc, get, set)
    local el = tab:Toggle({
        Title = title,
        Desc = desc,
        Value = get() and true or false,
        Callback = function(v)
            if UI.Destroyed then return end
            set(v)
        end,
    })
    table.insert(UI.Toggles, { el = el, get = get })
    return el
end

function UI.init(ctx)
    if UI.Window then return end
    UI.Destroyed = false
    UI.Visible = false
    UI.Toggles = {}

    local Config = ctx.Config
    local httpGet = ctx.httpGet or function(url) return game:HttpGet(url) end

    local src = httpGet(WINDUI_URL)
    if type(src) ~= "string" or #src == 0 then
        error("не удалось скачать WindUI", 0)
    end
    local chunk, err = loadstring(src, "WindUI")
    if not chunk then error("loadstring WindUI: " .. tostring(err), 0) end
    local WindUI = chunk()
    if type(WindUI) ~= "table" then error("WindUI не загрузился", 0) end
    UI.Lib = WindUI

    local Window = WindUI:CreateWindow({
        Title = "Zenith",
        Icon = "shield",
        Author = "v" .. tostring(ctx.Version or ""),
        Folder = "Zenith",
        Size = UDim2.fromOffset(620, 460),
        Theme = "Dark",
        SideBarWidth = 180,
        HideSearchBar = true,
        NewElements = true,
        OpenButton = { Enabled = false },
        Topbar = { Height = 44, ButtonsType = "Mac" },
    })
    UI.Window = Window

    if Window.OnOpen then
        Window:OnOpen(function()
            UI.Visible = true
            UI.Refresh()
        end)
    end
    if Window.OnClose then
        Window:OnClose(function()
            UI.Visible = false
        end)
    end

    ------------------------------------------------------------------ ESP
    local espTab = Window:Tab({ Title = "ESP", Icon = "eye" })

    local function espSetter(key)
        return function(v)
            Config.ESP[key] = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end
    end

    addToggle(espTab, "ESP включён", "Показывать игроков", function() return Config.ESP.Enabled end, espSetter("Enabled"))
    addToggle(espTab, "Рамка (Box)", nil, function() return Config.ESP.Box end, espSetter("Box"))
    addToggle(espTab, "Уголки (Corner Box)", nil, function() return Config.ESP.CornerBox end, espSetter("CornerBox"))
    addToggle(espTab, "Заливка (Fill)", nil, function() return Config.ESP.Fill end, espSetter("Fill"))
    addToggle(espTab, "Подсветка (Chams)", nil, function() return Config.ESP.Chams end, espSetter("Chams"))
    addToggle(espTab, "Линии (Tracer)", nil, function() return Config.ESP.Tracer end, espSetter("Tracer"))
    addToggle(espTab, "Имя", nil, function() return Config.ESP.Name end, espSetter("Name"))
    addToggle(espTab, "Здоровье", nil, function() return Config.ESP.Health end, espSetter("Health"))
    addToggle(espTab, "Дистанция", nil, function() return Config.ESP.Distance end, espSetter("Distance"))
    addToggle(espTab, "Круг на голове", nil, function() return Config.ESP.HeadCircle end, espSetter("HeadCircle"))

    espTab:Slider({
        Title = "Прозрачность",
        Desc = "1 — непрозрачно, 0.3 — полупрозрачно",
        Step = 0.05,
        Value = { Min = 0.3, Max = 1, Default = Config.ESP.Transparency },
        Callback = function(v)
            Config.ESP.Transparency = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end,
    })

    ------------------------------------------------------------------ Aimbot
    local aimTab = Window:Tab({ Title = "Aimbot", Icon = "crosshair" })

    local function aimSetter(key)
        return function(v)
            Config.Aim[key] = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end
    end

    addToggle(aimTab, "Aimbot включён", nil, function() return Config.Aim.Enabled end, aimSetter("Enabled"))
    addToggle(aimTab, "Показывать FOV круг", nil, function() return Config.Aim.ShowFOV end, aimSetter("ShowFOV"))
    addToggle(aimTab, "Игнорировать союзников", nil, function() return Config.Aim.TeamCheck end, aimSetter("TeamCheck"))
    addToggle(aimTab, "Режим Toggle (вместо Hold)", nil, function() return Config.Aim.Activation == "Toggle" end, function(v)
        Config.Aim.Activation = v and "Toggle" or "Hold"
        if ctx.onAimChanged then ctx.onAimChanged() end
    end)

    aimTab:Slider({
        Title = "FOV",
        Desc = "Радиус поиска цели",
        Step = 5,
        Value = { Min = 20, Max = 500, Default = Config.Aim.FOV },
        Callback = function(v)
            Config.Aim.FOV = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    aimTab:Slider({
        Title = "Smoothness",
        Desc = "Плавность наведения (1 — мгновенно)",
        Step = 0.05,
        Value = { Min = 0.05, Max = 1, Default = Config.Aim.Smoothness },
        Callback = function(v)
            Config.Aim.Smoothness = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    aimTab:Slider({
        Title = "Prediction",
        Desc = "Упреждение по скорости цели",
        Step = 0.01,
        Value = { Min = 0, Max = 0.5, Default = Config.Aim.Prediction },
        Callback = function(v)
            Config.Aim.Prediction = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    ------------------------------------------------------------------ Настройки
    local settingsTab = Window:Tab({ Title = "Настройки", Icon = "settings" })

    settingsTab:Paragraph({
        Title = "Выгрузка скрипта",
        Desc = "Полностью отключает ESP и Aimbot, убирает отрисовку и закрывает меню. После этого скрипт можно запустить заново — повторный запуск сам выгрузит старую копию.",
    })

    settingsTab:Button({
        Title = "Выгрузить скрипт (Unload)",
        Desc = "Остановить Zenith",
        Icon = "power",
        Color = Color3.fromHex("#ff4830"),
        Callback = function()
            if ctx.onUnload then task.defer(ctx.onUnload) end
        end,
    })

    settingsTab:Paragraph({
        Title = "Меню",
        Desc = "Открыть/закрыть: " .. tostring(ctx.ToggleKey or "Insert"),
    })
end

function UI.Refresh()
    for _, t in ipairs(UI.Toggles) do
        pcall(function() t.el:Set(t.get() and true or false) end)
    end
end

function UI.Show()
    if UI.Destroyed or not UI.Window then return end
    UI.Visible = true
    UI.Refresh()
    pcall(function() UI.Window:Open() end)
end

function UI.Hide()
    if UI.Destroyed or not UI.Window then return end
    UI.Visible = false
    pcall(function() UI.Window:Close() end)
end

function UI.Toggle()
    if UI.Visible then UI.Hide() else UI.Show() end
end

function UI.Destroy()
    if UI.Destroyed then return end
    UI.Destroyed = true
    UI.Visible = false
    UI.Toggles = {}
    local w = UI.Window
    UI.Window = nil
    if w then
        pcall(function() w:Destroy() end)
    end
    UI.Lib = nil
end

return UI

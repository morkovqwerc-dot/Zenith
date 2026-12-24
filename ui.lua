-- ui.lua — меню Zenith на WindUI, монохромные темы Ink (чёрная) и Paper (белая)
-- Библиотека: https://github.com/Footagesus/WindUI

local UI = {
    Lib = nil,
    Window = nil,
    Visible = false,
    Destroyed = false,
    Toggles = {},
    Sliders = {},
    Keybinds = {},
    Colorpickers = {},
    Dropdowns = {},
}

-- Закреплённый коммит WindUI: обновления библиотеки не поменяют вид меню.
local WINDUI_URL = "https://raw.githubusercontent.com/Footagesus/WindUI/9e589eab5756f5f61a4b4531fa9e77672847a917/dist/main.lua"

local THEMES = {
    Ink   = "Zenith Ink",
    Paper = "Zenith Paper",
}

local configRef = nil

local function hex(s)
    return Color3.fromHex(s)
end

-- Тёмная монохромная тема: почти чёрные поверхности, белые акценты.
-- Все ключи прописаны явно, чтобы ни один цвет из стандартной Dark-темы не просочился.
local function makeInkTheme()
    return {
        Name = THEMES.Ink,

        Primary = hex("#FAFAFA"),
        White = hex("#FFFFFF"),
        Black = hex("#000000"),
        Accent = hex("#18181B"),
        Dialog = hex("#141417"),
        Background = hex("#09090B"),
        BackgroundTransparency = 0,
        AcrylicMain = hex("#09090B"),
        AcrylicNoise = 0.9,
        Outline = hex("#FFFFFF"),
        Hover = hex("#FFFFFF"),

        Text = hex("#FAFAFA"),
        Placeholder = hex("#71717A"),
        PlaceholderText = hex("#71717A"),
        Button = hex("#D4D4D8"),
        Icon = hex("#A1A1AA"),

        -- Ползунок тумблера всегда белый и читается и на тёмном треке (выкл),
        -- и на сером (вкл).
        Toggle = hex("#71717A"),
        ToggleBar = hex("#FAFAFA"),
        Slider = hex("#71717A"),
        SliderThumb = hex("#FAFAFA"),
        SliderIcon = hex("#A1A1AA"),
        SliderIconFrom = hex("#A1A1AA"),
        SliderIconTo = hex("#A1A1AA"),
        Checkbox = hex("#FAFAFA"),
        CheckboxIcon = hex("#09090B"),
        CheckboxBorder = hex("#FFFFFF"),
        CheckboxBorderTransparency = 0.8,

        WindowBackground = hex("#09090B"),
        WindowShadow = hex("#000000"),
        WindowTopbarTitle = hex("#FAFAFA"),
        WindowTopbarAuthor = hex("#FAFAFA"),
        WindowTopbarIcon = hex("#FAFAFA"),
        WindowTopbarButtonIcon = hex("#A1A1AA"),
        WindowSearchBarBackground = hex("#141417"),

        PanelBackground = hex("#101013"),
        PanelBackgroundTransparency = 0,

        TabBackground = hex("#FFFFFF"),
        TabBackgroundHover = hex("#FFFFFF"),
        TabBackgroundHoverTransparency = 0.95,
        TabBackgroundActive = hex("#FFFFFF"),
        TabBackgroundActiveTransparency = 0.9,
        TabText = hex("#FAFAFA"),
        TabTextTransparency = 0.42,
        TabTextTransparencyActive = 0,
        TabTitle = hex("#FAFAFA"),
        TabIcon = hex("#D4D4D8"),
        TabIconTransparency = 0.35,
        TabIconTransparencyActive = 0,
        TabBorder = hex("#FFFFFF"),
        TabBorderTransparency = 1,
        TabBorderTransparencyActive = 0.86,

        ElementBackground = hex("#FFFFFF"),
        ElementBackgroundTransparency = 0.94,
        ElementBackgroundHover = hex("#FFFFFF"),
        ElementTitle = hex("#FAFAFA"),
        ElementDesc = hex("#FAFAFA"),
        ElementIcon = hex("#A1A1AA"),

        PopupBackground = hex("#141417"),
        PopupBackgroundTransparency = 0,
        PopupTitle = hex("#FAFAFA"),
        PopupContent = hex("#FAFAFA"),
        PopupIcon = hex("#A1A1AA"),
        DialogBackground = hex("#141417"),
        DialogBackgroundTransparency = 0,
        DialogTitle = hex("#FAFAFA"),
        DialogContent = hex("#FAFAFA"),
        DialogIcon = hex("#A1A1AA"),

        ProgressBar = hex("#FAFAFA"),
        ProgressBarTrack = hex("#FAFAFA"),
        ProgressBarTrackTransparency = 0.9,
        ProgressBarText = hex("#FAFAFA"),

        Tooltip = hex("#18181B"),
        TooltipText = hex("#FAFAFA"),
        TooltipSecondary = hex("#A1A1AA"),
        TooltipSecondaryText = hex("#FAFAFA"),

        TabSectionIcon = hex("#A1A1AA"),
        SectionIcon = hex("#A1A1AA"),
        SectionExpandIcon = hex("#A1A1AA"),
        SectionExpandIconTransparency = 0.5,
        SectionBox = hex("#FFFFFF"),
        SectionBoxTransparency = 0.94,
        SectionBoxBorder = hex("#FFFFFF"),
        SectionBoxBorderTransparency = 0.88,
        SectionBoxBackground = hex("#FFFFFF"),
        SectionBoxBackgroundTransparency = 0.97,

        SearchBarBorder = hex("#FFFFFF"),
        SearchBarBorderTransparency = 0.88,

        Notification = hex("#141417"),
        Notification2 = hex("#FFFFFF"),
        Notification2Transparency = 0.94,
        NotificationTitle = hex("#FAFAFA"),
        NotificationTitleTransparency = 0,
        NotificationContent = hex("#FAFAFA"),
        NotificationContentTransparency = 0.4,
        NotificationDuration = hex("#FFFFFF"),
        NotificationDurationTransparency = 0.85,
        NotificationBorder = hex("#FFFFFF"),
        NotificationBorderTransparency = 0.88,

        DropdownTabBorder = hex("#FFFFFF"),
        DropdownTabBackground = hex("#27272A"),
        DropdownBackground = hex("#141417"),

        LabelBackground = hex("#FFFFFF"),
        LabelBackgroundTransparency = 0.93,
        ViewportBackground = hex("#FFFFFF"),
        ViewportBackgroundTransparency = 0.955,
    }
end

-- Светлая монохромная тема: молочно-серая подложка, белая панель, чёрные акценты.
local function makePaperTheme()
    return {
        Name = THEMES.Paper,

        Primary = hex("#09090B"),
        White = hex("#FFFFFF"),
        Black = hex("#000000"),
        Accent = hex("#EFEFF1"),
        Dialog = hex("#F4F4F5"),
        Background = hex("#EFEFF1"),
        BackgroundTransparency = 0,
        AcrylicMain = hex("#EFEFF1"),
        AcrylicNoise = 0.9,
        Outline = hex("#FFFFFF"),
        Hover = hex("#09090B"),

        Text = hex("#09090B"),
        Placeholder = hex("#71717A"),
        PlaceholderText = hex("#71717A"),
        Button = hex("#3F3F46"),
        Icon = hex("#52525B"),

        -- Ползунок тумблера чёрный, трек в обоих состояниях светлее него.
        Toggle = hex("#A1A1AA"),
        ToggleBar = hex("#09090B"),
        Slider = hex("#A1A1AA"),
        SliderThumb = hex("#09090B"),
        SliderIcon = hex("#71717A"),
        SliderIconFrom = hex("#71717A"),
        SliderIconTo = hex("#71717A"),
        Checkbox = hex("#09090B"),
        CheckboxIcon = hex("#FFFFFF"),
        CheckboxBorder = hex("#09090B"),
        CheckboxBorderTransparency = 0.85,

        WindowBackground = hex("#EFEFF1"),
        WindowShadow = hex("#000000"),
        WindowTopbarTitle = hex("#09090B"),
        WindowTopbarAuthor = hex("#09090B"),
        WindowTopbarIcon = hex("#09090B"),
        WindowTopbarButtonIcon = hex("#52525B"),
        WindowSearchBarBackground = hex("#F4F4F5"),

        PanelBackground = hex("#FFFFFF"),
        PanelBackgroundTransparency = 0,

        TabBackground = hex("#FFFFFF"),
        TabBackgroundHover = hex("#FFFFFF"),
        TabBackgroundHoverTransparency = 0.35,
        TabBackgroundActive = hex("#FFFFFF"),
        TabBackgroundActiveTransparency = 0,
        TabText = hex("#09090B"),
        TabTextTransparency = 0.45,
        TabTextTransparencyActive = 0,
        TabTitle = hex("#09090B"),
        TabIcon = hex("#3F3F46"),
        TabIconTransparency = 0.4,
        TabIconTransparencyActive = 0,
        TabBorder = hex("#09090B"),
        TabBorderTransparency = 1,
        TabBorderTransparencyActive = 0.85,

        ElementBackground = hex("#09090B"),
        ElementBackgroundTransparency = 0.955,
        ElementBackgroundHover = hex("#09090B"),
        ElementTitle = hex("#09090B"),
        ElementDesc = hex("#09090B"),
        ElementIcon = hex("#52525B"),

        PopupBackground = hex("#FFFFFF"),
        PopupBackgroundTransparency = 0,
        PopupTitle = hex("#09090B"),
        PopupContent = hex("#09090B"),
        PopupIcon = hex("#52525B"),
        DialogBackground = hex("#FFFFFF"),
        DialogBackgroundTransparency = 0,
        DialogTitle = hex("#09090B"),
        DialogContent = hex("#09090B"),
        DialogIcon = hex("#52525B"),

        ProgressBar = hex("#09090B"),
        ProgressBarTrack = hex("#09090B"),
        ProgressBarTrackTransparency = 0.9,
        ProgressBarText = hex("#09090B"),

        Tooltip = hex("#09090B"),
        TooltipText = hex("#FAFAFA"),
        TooltipSecondary = hex("#D4D4D8"),
        TooltipSecondaryText = hex("#FAFAFA"),

        TabSectionIcon = hex("#52525B"),
        SectionIcon = hex("#52525B"),
        SectionExpandIcon = hex("#52525B"),
        SectionExpandIconTransparency = 0.5,
        SectionBox = hex("#09090B"),
        SectionBoxTransparency = 0.95,
        SectionBoxBorder = hex("#09090B"),
        SectionBoxBorderTransparency = 0.9,
        SectionBoxBackground = hex("#09090B"),
        SectionBoxBackgroundTransparency = 0.975,

        SearchBarBorder = hex("#09090B"),
        SearchBarBorderTransparency = 0.9,

        Notification = hex("#FFFFFF"),
        Notification2 = hex("#09090B"),
        Notification2Transparency = 0.95,
        NotificationTitle = hex("#09090B"),
        NotificationTitleTransparency = 0,
        NotificationContent = hex("#09090B"),
        NotificationContentTransparency = 0.4,
        NotificationDuration = hex("#09090B"),
        NotificationDurationTransparency = 0.8,
        NotificationBorder = hex("#09090B"),
        NotificationBorderTransparency = 0.9,

        DropdownTabBorder = hex("#09090B"),
        DropdownTabBackground = hex("#E4E4E7"),
        DropdownBackground = hex("#FFFFFF"),

        LabelBackground = hex("#FFFFFF"),
        LabelBackgroundTransparency = 0,
        ViewportBackground = hex("#09090B"),
        ViewportBackgroundTransparency = 0.96,
    }
end

local function addToggle(parent, title, desc, get, set)
    local el = parent:Toggle({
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
    UI.Sliders = {}
    UI.Keybinds = {}
    UI.Colorpickers = {}
    UI.Dropdowns = {}
    UI.Refreshing = false

    local Config = ctx.Config
    configRef = Config
    Config.UI = Config.UI or {}
    Config.Configs = Config.Configs or {}
    if not THEMES[Config.UI.Theme] then Config.UI.Theme = "Ink" end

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

    WindUI:AddTheme(makeInkTheme())
    WindUI:AddTheme(makePaperTheme())

    local Window = WindUI:CreateWindow({
        Title = "Zenith",
        Icon = "shield",
        Author = "v" .. tostring(ctx.Version or ""),
        Folder = "Zenith",
        Size = UDim2.fromOffset(700, 520),
        MinSize = Vector2.new(600, 440),
        Theme = THEMES[Config.UI.Theme],
        SideBarWidth = 190,
        Radius = 22,
        ElementsRadius = 24,
        HideSearchBar = false,
        ScrollBarEnabled = true,
        NewElements = true,
        OpenButton = { Enabled = false },
        Topbar = { Height = 48, ButtonsType = "Default" },
    })
    UI.Window = Window

    -- Пилюля с версией рядом с заголовком (как в витрине WindUI)
    pcall(function()
        Window:Tag({
            Title = "v" .. tostring(ctx.Version or ""),
            Icon = "shield",
            Color = Color3.fromHex("#1E1E24"),
        })
    end)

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

    local groupLabel = { TextSize = 15 }
    local group = function(parent, title)
        return parent:Section({ Title = title, TextSize = groupLabel.TextSize })
    end

    local function bindName(b)
        if type(b) == "table" and b.key then
            local ok, name = pcall(function() return b.key.Name end)
            if ok and name then
                -- WindUI ждёт мышь как MouseLeft/MouseRight
                if name == "MouseButton1" then return "MouseLeft" end
                if name == "MouseButton2" then return "MouseRight" end
                return name
            end
        end
        return "None"
    end

    local function setBind(bindKey, v)
        if not v or v == "None" or v == "" then
            Config.Binds[bindKey] = { key = nil, isKb = true }
        elseif v == "MouseRight" or v == "MouseRightButton" then
            Config.Binds[bindKey] = { key = Enum.UserInputType.MouseButton2, isKb = false }
        elseif v == "MouseLeft" or v == "MouseLeftButton" then
            Config.Binds[bindKey] = { key = Enum.UserInputType.MouseButton1, isKb = false }
        elseif v == "MouseButton3" then
            Config.Binds[bindKey] = { key = Enum.UserInputType.MouseButton3, isKb = false }
        elseif type(v) == "string" and v:match("^MouseButton%d+$") then
            local okE, item = pcall(function() return Enum.UserInputType[v] end)
            if okE and item then
                Config.Binds[bindKey] = { key = item, isKb = false }
            end
        else
            local kc = Enum.KeyCode[v]
            if kc then Config.Binds[bindKey] = { key = kc, isKb = true } end
        end
    end

    -- Безопасное создание необязательных элементов: ошибка одного виджета
    -- не должна ломать всё меню.
    local function safe(parent, method, opts)
        local fn = parent[method]
        if type(fn) ~= "function" then return nil end
        local ok, res = pcall(fn, parent, opts)
        if ok then return res end
        warn("[Zenith] UI " .. tostring(method) .. ": " .. tostring(res))
        return nil
    end

    local function addKeybind(parent, title, desc, bindKey)
        local el = safe(parent, "Keybind", {
            Title = title,
            Desc = desc,
            Value = bindName(Config.Binds[bindKey]),
            Callback = function(v) setBind(bindKey, v) end,
        })
        if el then
            table.insert(UI.Keybinds, {
                el = el,
                get = function() return bindName(Config.Binds[bindKey]) end,
                set = function(v) setBind(bindKey, v) end,
            })
            -- WindUI меняет el.Value при выборе клавиши, но не зовёт Callback —
            -- ловим изменение значения и сохраняем бинд в Config.Binds.
            task.spawn(function()
                local last = el.Value
                while not UI.Destroyed do
                    task.wait(0.1)
                    if UI.Destroyed then break end
                    local cur = el.Value
                    if cur ~= last then
                        last = cur
                        if cur ~= bindName(Config.Binds[bindKey]) then
                            setBind(bindKey, cur)
                        end
                    end
                end
            end)
        end
        return el
    end

    local function addSlider(parent, getter, opts)
        opts.Get = getter
        local el = safe(parent, "Slider", opts)
        if el then
            table.insert(UI.Sliders, { el = el, get = getter })
        end
        return el
    end

    -- Дополнительные кнопки мыши (колесо/боковые): WindUI их не ловит при
    -- выборе бинда, поэтому перехватываем сами, пока бинд в режиме выбора.
    do
        local extraMouse = {}
        for _, n in ipairs({ "MouseButton3", "MouseButton4", "MouseButton5" }) do
            local okE, item = pcall(function() return Enum.UserInputType[n] end)
            if okE and item then extraMouse[item] = n end
        end
        local UIS = game:GetService("UserInputService")
        UIS.InputBegan:Connect(function(input)
            local name = extraMouse[input.UserInputType]
            if not name then return end
            for _, k in ipairs(UI.Keybinds or {}) do
                local el = k.el
                if el and el.Picking then
                    if k.set then k.set(name) end
                    pcall(function()
                        el:Set(name)
                        el.Picking = false
                    end)
                end
            end
        end)
    end

    local function addColorpicker(parent, title, desc, getter, setter)
        local el = safe(parent, "Colorpicker", {
            Title = title,
            Desc = desc,
            Default = getter(),
            Callback = function(color)
                if UI.Destroyed then return end
                setter(color)
            end,
        })
        if el then
            table.insert(UI.Colorpickers, { el = el, get = getter })
        end
        return el
    end

    local function notify(title, content, icon)
        if UI.Lib and type(UI.Lib.Notify) == "function" then
            pcall(function()
                UI.Lib:Notify({
                    Title = title,
                    Content = content,
                    Icon = icon or "circle-info",
                    Duration = 3,
                })
            end)
        end
    end

    ------------------------------------------------------------------ ESP
    local espTab = Window:Tab({
        Title = "ESP",
        Desc = "Подсветка игроков",
        Icon = "eye",
        IconColor = Color3.fromHex("#E4E4E7"),
        IconShape = "Square",
        Border = true,
    })

    espTab:Section({
        Title = "ESP",
        Desc = "Рамка, Chams, ники и здоровье игроков.",
        TextSize = 21,
        DescTextSize = 15,
    })

    local function espSetter(key)
        return function(v)
            Config.ESP[key] = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end
    end

    addToggle(espTab, "ESP включён", "Показывать игроков на экране",
        function() return Config.ESP.Enabled end, espSetter("Enabled"))
    addToggle(espTab, "Рамка", "Бокс вокруг игрока",
        function() return Config.ESP.Box end, espSetter("Box"))
    addToggle(espTab, "Уголки", "Рамка только из углов",
        function() return Config.ESP.CornerBox end, espSetter("CornerBox"))
    addToggle(espTab, "Заливка", "Полупрозрачная заливка бокса",
        function() return Config.ESP.Fill end, espSetter("Fill"))
    addToggle(espTab, "Chams", "Подсветка модели игрока",
        function() return Config.ESP.Chams end, espSetter("Chams"))
    addToggle(espTab, "Скелет", "Линии по костям игрока",
        function() return Config.ESP.Skeleton end, espSetter("Skeleton"))
    addToggle(espTab, "Линии", "Линия от центра экрана к игроку",
        function() return Config.ESP.Tracer end, espSetter("Tracer"))
    addToggle(espTab, "Ники", "Имя игрока над головой",
        function() return Config.ESP.Name end, espSetter("Name"))
    addToggle(espTab, "ХП", "Полоска здоровья рядом с игроком",
        function() return Config.ESP.Health end, espSetter("Health"))
    addToggle(espTab, "Дистанция", "Расстояние до игрока в метрах",
        function() return Config.ESP.Distance end, espSetter("Distance"))
    addToggle(espTab, "Круг на голове", "Кружок вокруг головы игрока",
        function() return Config.ESP.HeadCircle end, espSetter("HeadCircle"))
    addToggle(espTab, "Игнорировать союзников", "Не показывать игроков своей команды",
        function() return Config.ESP.TeamCheck end, espSetter("TeamCheck"))

    group(espTab, "Размеры и видимость")

    addSlider(espTab, function() return Config.ESP.MaxDistance end, {
        Title = "Макс. дистанция",
        Desc = "0 — без ограничения (метры)",
        Step = 50,
        Value = { Min = 0, Max = 2000, Default = Config.ESP.MaxDistance },
        Icons = { From = "radar", To = "radar" },
        Callback = function(v)
            Config.ESP.MaxDistance = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end,
    })

    addSlider(espTab, function() return Config.ESP.TextSize end, {
        Title = "Размер текста",
        Desc = "Размер ников и дистанции",
        Step = 1,
        Value = { Min = 8, Max = 28, Default = Config.ESP.TextSize },
        Icons = { From = "type", To = "type" },
        Callback = function(v)
            Config.ESP.TextSize = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end,
    })

    addSlider(espTab, function() return Config.ESP.Transparency end, {
        Title = "Видимость",
        Desc = "1 — полностью, 0.1 — едва заметно",
        Step = 0.05,
        Value = { Min = 0.1, Max = 1, Default = Config.ESP.Transparency },
        Icons = { From = "eye", To = "eye" },
        Callback = function(v)
            Config.ESP.Transparency = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end,
    })

    addSlider(espTab, function() return Config.ESP.ChamsTransparency end, {
        Title = "Прозрачность Chams",
        Desc = "0 — плотная заливка, 1 — прозрачная",
        Step = 0.05,
        Value = { Min = 0, Max = 1, Default = Config.ESP.ChamsTransparency },
        Icons = { From = "palette", To = "palette" },
        Callback = function(v)
            Config.ESP.ChamsTransparency = v
            if ctx.onESPChanged then ctx.onESPChanged() end
        end,
    })

    group(espTab, "Цвета")

    addColorpicker(espTab, "Цвет рамки", "Цвет бокса, уголков, заливки и круга",
        function() return Config.ESP.BoxColor end,
        function(c)
            Config.ESP.BoxColor = c
            if ctx.onESPChanged then ctx.onESPChanged() end
        end)

    addColorpicker(espTab, "Цвет Chams", "Цвет подсветки модели",
        function() return Config.ESP.ChamsColor end,
        function(c)
            Config.ESP.ChamsColor = c
            if ctx.onESPChanged then ctx.onESPChanged() end
        end)

    addColorpicker(espTab, "Цвет линий", "Цвет линии до игрока",
        function() return Config.ESP.TracerColor end,
        function(c)
            Config.ESP.TracerColor = c
            if ctx.onESPChanged then ctx.onESPChanged() end
        end)

    addColorpicker(espTab, "Цвет скелета", "Цвет костей игрока",
        function() return Config.ESP.SkelColor end,
        function(c)
            Config.ESP.SkelColor = c
            if ctx.onESPChanged then ctx.onESPChanged() end
        end)

    ------------------------------------------------------------------ Aimbot
    local aimTab = Window:Tab({
        Title = "Aimbot",
        Desc = "Помощь в наведении",
        Icon = "crosshair",
        IconColor = Color3.fromHex("#D4D4D8"),
        IconShape = "Square",
        Border = true,
    })

    aimTab:Section({
        Title = "Aimbot",
        Desc = "Помощь в наведении на выбранную цель.",
        TextSize = 21,
        DescTextSize = 15,
    })

    local function aimSetter(key)
        return function(v)
            Config.Aim[key] = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end
    end

    local aimModes = {
        { Title = "Обычный", Icon = "crosshair" },
        { Title = "Silent Aim", Icon = "target" },
    }
    local function aimModeOption(mode)
        if mode == "Silent" then return aimModes[2] end
        return aimModes[1]
    end

    local aimModeDropdown = safe(aimTab, "Dropdown", {
        Title = "Режим аимбота",
        Desc = "Обычный двигает камеру, Silent Aim подменяет точку попадания без движения камеры",
        Values = aimModes,
        Value = aimModeOption(Config.Aim.Mode),
        Callback = function(option)
            local title = type(option) == "table" and option.Title or tostring(option)
            Config.Aim.Mode = (title == "Silent Aim" or title == "Silent") and "Silent" or "Normal"
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })
    if aimModeDropdown then
        table.insert(UI.Dropdowns, {
            el = aimModeDropdown,
            get = function() return aimModeOption(Config.Aim.Mode) end,
        })
    end

    addToggle(aimTab, "Aimbot включён", "Наводиться на цель при активации",
        function() return Config.Aim.Enabled end, aimSetter("Enabled"))

    addKeybind(aimTab, "Бинд Aimbot", "Клавиша включения и выключения Aimbot", "Aimbot")
    addKeybind(aimTab, "Кнопка работы", "Активация наведения (по умолчанию ПКМ) — можно ПКМ/ЛКМ/колесо/боковые кнопки мыши", "AimbotActivation")

    addToggle(aimTab, "Целиться в голову", "Включено — голова, выключено — корпус",
        function() return Config.Aim.TargetPart == "Head" end,
        function(v)
            Config.Aim.TargetPart = v and "Head" or "HumanoidRootPart"
            if ctx.onAimChanged then ctx.onAimChanged() end
        end)

    addToggle(aimTab, "Круг FOV", "Показывать радиус поиска цели на экране",
        function() return Config.Aim.ShowFOV end, aimSetter("ShowFOV"))

    group(aimTab, "Наведение")

    addToggle(aimTab, "Игнорировать союзников", "Не наводиться на игроков своей команды",
        function() return Config.Aim.TeamCheck end, aimSetter("TeamCheck"))
    addToggle(aimTab, "Только видимые", "Не целиться в игроков за стенами",
        function() return Config.Aim.VisibleOnly end, aimSetter("VisibleOnly"))
    addToggle(aimTab, "Режим Toggle", "Переключение вместо удержания кнопки",
        function() return Config.Aim.Activation == "Toggle" end,
        function(v)
            Config.Aim.Activation = v and "Toggle" or "Hold"
            if ctx.onAimChanged then ctx.onAimChanged() end
        end)

    addSlider(aimTab, function() return Config.Aim.FOV end, {
        Title = "FOV",
        Desc = "Радиус поиска цели",
        Step = 5,
        Value = { Min = 20, Max = 500, Default = Config.Aim.FOV },
        Icons = { From = "focus", To = "focus" },
        Callback = function(v)
            Config.Aim.FOV = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    addSlider(aimTab, function() return Config.Aim.Smoothness end, {
        Title = "Smoothness",
        Desc = "Плавность наведения: 1 — мгновенно",
        Step = 0.05,
        Value = { Min = 0.05, Max = 1, Default = Config.Aim.Smoothness },
        Icons = { From = "gauge", To = "gauge" },
        Callback = function(v)
            Config.Aim.Smoothness = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    addSlider(aimTab, function() return Config.Aim.Prediction end, {
        Title = "Prediction",
        Desc = "Упреждение по скорости цели",
        Step = 0.01,
        Value = { Min = 0, Max = 0.5, Default = Config.Aim.Prediction },
        Icons = { From = "clock", To = "clock" },
        Callback = function(v)
            Config.Aim.Prediction = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    addSlider(aimTab, function() return Config.Aim.MaxDistance end, {
        Title = "Макс. дистанция",
        Desc = "0 — без ограничения (метры)",
        Step = 10,
        Value = { Min = 0, Max = 2000, Default = Config.Aim.MaxDistance },
        Icons = { From = "radar", To = "radar" },
        Callback = function(v)
            Config.Aim.MaxDistance = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    addColorpicker(aimTab, "Цвет круга FOV", "Цвет радиуса поиска цели",
        function() return Config.Aim.FOVColor end,
        function(c)
            Config.Aim.FOVColor = c
            if ctx.onAimChanged then ctx.onAimChanged() end
        end)

    group(aimTab, "Круг FOV")

    addToggle(aimTab, "Круг FOV всегда", "Показывать круг даже без активации",
        function() return Config.Aim.FOVAlways end, aimSetter("FOVAlways"))

    addSlider(aimTab, function() return Config.Aim.FOVThickness or 1 end, {
        Title = "Толщина круга",
        Desc = "Толщина линии круга FOV",
        Step = 1,
        Value = { Min = 1, Max = 6, Default = Config.Aim.FOVThickness or 1 },
        Icons = { From = "focus", To = "focus" },
        Callback = function(v)
            Config.Aim.FOVThickness = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    addSlider(aimTab, function() return Config.Aim.FOVTransparency or 0.5 end, {
        Title = "Прозрачность круга",
        Desc = "0 — сплошной, 1 — невидимый",
        Step = 0.05,
        Value = { Min = 0, Max = 1, Default = Config.Aim.FOVTransparency or 0.5 },
        Icons = { From = "eye", To = "eye" },
        Callback = function(v)
            Config.Aim.FOVTransparency = v
            if ctx.onAimChanged then ctx.onAimChanged() end
        end,
    })

    ------------------------------------------------------------------ Движение
    local moveTab = Window:Tab({
        Title = "Движение",
        Desc = "Скорость, прыжок, полёт",
        Icon = "move",
        IconColor = Color3.fromHex("#D4D4D8"),
        IconShape = "Square",
        Border = true,
    })

    moveTab:Section({
        Title = "Движение",
        Desc = "Скорость, прыжок, полёт и noclip.",
        TextSize = 21,
        DescTextSize = 15,
    })

    local function extraSetter(key)
        return function(v)
            Config.Extras[key] = v
            if ctx.onExtrasChanged then ctx.onExtrasChanged() end
        end
    end

    addToggle(moveTab, "Скорость", "Ускорять персонажа",
        function() return Config.Extras.SpeedEnabled end, extraSetter("SpeedEnabled"))
    addSlider(moveTab, function() return Config.Extras.SpeedValue end, {
        Title = "Скорость ходьбы",
        Desc = "Обычная — 16",
        Step = 2,
        Value = { Min = 16, Max = 300, Default = Config.Extras.SpeedValue },
        Icons = { From = "gauge", To = "gauge" },
        Callback = function(v)
            Config.Extras.SpeedValue = v
            if ctx.onExtrasChanged then ctx.onExtrasChanged() end
        end,
    })

    addToggle(moveTab, "Прыжок", "Усилить прыжок",
        function() return Config.Extras.JumpEnabled end, extraSetter("JumpEnabled"))
    addSlider(moveTab, function() return Config.Extras.JumpValue end, {
        Title = "Сила прыжка",
        Desc = "Обычная — 50",
        Step = 10,
        Value = { Min = 50, Max = 500, Default = Config.Extras.JumpValue },
        Icons = { From = "move", To = "move" },
        Callback = function(v)
            Config.Extras.JumpValue = v
            if ctx.onExtrasChanged then ctx.onExtrasChanged() end
        end,
    })

    addToggle(moveTab, "Бесконечный прыжок", "Прыгать даже в воздухе",
        function() return Config.Extras.InfiniteJump end, extraSetter("InfiniteJump"))

    addToggle(moveTab, "Полёт", "WASD + Space/Ctrl",
        function() return Config.Extras.Fly end, extraSetter("Fly"))
    addSlider(moveTab, function() return Config.Extras.FlySpeed end, {
        Title = "Скорость полёта",
        Desc = "Скорость движения в полёте",
        Step = 5,
        Value = { Min = 10, Max = 300, Default = Config.Extras.FlySpeed },
        Icons = { From = "move", To = "move" },
        Callback = function(v)
            Config.Extras.FlySpeed = v
            if ctx.onExtrasChanged then ctx.onExtrasChanged() end
        end,
    })

    addToggle(moveTab, "Noclip", "Проходить сквозь стены",
        function() return Config.Extras.Noclip end, extraSetter("Noclip"))

    group(moveTab, "Бинды")

    addKeybind(moveTab, "Бинд скорости", "Вкл/выкл ускорение", "Speed")
    addKeybind(moveTab, "Бинд прыжка", "Вкл/выкл усиленный прыжок", "Jump")
    addKeybind(moveTab, "Бинд полёта", "Вкл/выкл полёт", "Fly")
    addKeybind(moveTab, "Бинд noclip", "Вкл/выкл проход сквозь стены", "Noclip")
    addKeybind(moveTab, "Бинд беск. прыжка", "Вкл/выкл бесконечный прыжок", "InfiniteJump")

    ------------------------------------------------------------------ Прочее
    local miscTab = Window:Tab({
        Title = "Прочее",
        Desc = "Свет, туман, камера",
        Icon = "sparkles",
        IconColor = Color3.fromHex("#D4D4D8"),
        IconShape = "Square",
        Border = true,
    })

    miscTab:Section({
        Title = "Прочее",
        Desc = "Освещение, туман и свободная камера.",
        TextSize = 21,
        DescTextSize = 15,
    })

    addToggle(miscTab, "Fullbright", "Максимальная яркость",
        function() return Config.Extras.Fullbright end, extraSetter("Fullbright"))
    addToggle(miscTab, "NoFog", "Убрать туман",
        function() return Config.Extras.NoFog end, extraSetter("NoFog"))
    addToggle(miscTab, "Freecam", "Свободная камера: WASD + мышь, Space/Ctrl",
        function() return Config.Extras.Freecam end, extraSetter("Freecam"))
    addSlider(miscTab, function() return Config.Extras.FreecamSpeed or 80 end, {
        Title = "Скорость Freecam",
        Desc = "Скорость свободной камеры",
        Step = 10,
        Value = { Min = 20, Max = 400, Default = Config.Extras.FreecamSpeed or 80 },
        Icons = { From = "move", To = "move" },
        Callback = function(v)
            Config.Extras.FreecamSpeed = v
            if ctx.onExtrasChanged then ctx.onExtrasChanged() end
        end,
    })

    group(miscTab, "Бинды")

    addKeybind(miscTab, "Бинд Fullbright", "Вкл/выкл максимальную яркость", "Fullbright")
    addKeybind(miscTab, "Бинд NoFog", "Вкл/выкл отключение тумана", "NoFog")
    addKeybind(miscTab, "Бинд Freecam", "Вкл/выкл свободную камеру", "Freecam")

    ------------------------------------------------------------------ Визуал
    local visualTab = Window:Tab({
        Title = "Визуал",
        Desc = "Камера, свет, эффекты",
        Icon = "palette",
        IconColor = Color3.fromHex("#D4D4D8"),
        IconShape = "Square",
        Border = true,
    })

    visualTab:Section({
        Title = "Визуал",
        Desc = "FOV камеры, время суток, тени и эффекты.",
        TextSize = 21,
        DescTextSize = 15,
    })

    addSlider(visualTab, function() return Config.Extras.CameraFOV or 70 end, {
        Title = "FOV камеры",
        Desc = "Угол обзора (обычный — 70)",
        Step = 1,
        Value = { Min = 60, Max = 120, Default = Config.Extras.CameraFOV or 70 },
        Icons = { From = "focus", To = "focus" },
        Callback = function(v)
            Config.Extras.CameraFOV = v
            if ctx.onExtrasChanged then ctx.onExtrasChanged() end
        end,
    })

    addToggle(visualTab, "Убрать тени", "Отключить глобальные тени",
        function() return Config.Extras.NoShadows end, extraSetter("NoShadows"))
    addToggle(visualTab, "Убрать частицы", "Отключить частицы, шлейфы и эффекты",
        function() return Config.Extras.NoParticles end, extraSetter("NoParticles"))

    group(visualTab, "Время суток")

    addToggle(visualTab, "Фиксировать время", "Задать время суток вручную",
        function() return Config.Extras.TimeEnabled end, extraSetter("TimeEnabled"))
    addSlider(visualTab, function() return Config.Extras.ClockTime or 14 end, {
        Title = "Время",
        Desc = "0 — полночь, 12 — полдень, 24 — полночь",
        Step = 0.5,
        Value = { Min = 0, Max = 24, Default = Config.Extras.ClockTime or 14 },
        Icons = { From = "clock", To = "clock" },
        Callback = function(v)
            Config.Extras.ClockTime = v
            if ctx.onExtrasChanged then ctx.onExtrasChanged() end
        end,
    })

    group(visualTab, "Бинды")

    addKeybind(visualTab, "Бинд частиц", "Вкл/выкл отключение частиц", "NoParticles")

    ------------------------------------------------------------------ Игрок
    local Players = game:GetService("Players")
    local LP = Players.LocalPlayer

    local playerTab = Window:Tab({
        Title = "Игрок",
        Desc = "Anti-AFK и действия",
        Icon = "user",
        IconColor = Color3.fromHex("#D4D4D8"),
        IconShape = "Square",
        Border = true,
    })

    playerTab:Section({
        Title = "Игрок",
        Desc = "Anti-AFK, телепорт и быстрые действия с персонажем.",
        TextSize = 21,
        DescTextSize = 15,
    })

    addToggle(playerTab, "Anti-AFK", "Не даёт кикнуть за неактивность",
        function() return Config.Extras.AntiAFK end, extraSetter("AntiAFK"))

    addKeybind(playerTab, "Бинд Anti-AFK", "Вкл/выкл Anti-AFK", "AntiAFK")

    playerTab:Button({
        Title = "Подбросить вверх",
        Desc = "Поднять персонажа на 50 стадов",
        Icon = "move",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            pcall(function()
                local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                if root then root.CFrame = root.CFrame + Vector3.new(0, 50, 0) end
            end)
        end,
    })

    playerTab:Button({
        Title = "Сбросить персонажа",
        Desc = "Убить своего персонажа (респавн)",
        Icon = "power",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            pcall(function()
                local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
                if hum then hum.Health = 0 end
            end)
        end,
    })

    playerTab:Button({
        Title = "Копировать Job ID",
        Desc = "Скопировать ID сервера в буфер обмена",
        Icon = "layers",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            pcall(function()
                if type(setclipboard) == "function" then
                    setclipboard(game.JobId)
                end
            end)
        end,
    })

    local tpValues = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            table.insert(tpValues, { Title = p.Name, Icon = "user" })
        end
    end
    if #tpValues > 0 then
        safe(playerTab, "Dropdown", {
            Title = "Телепорт к игроку",
            Desc = "Переместиться к выбранному игроку",
            Values = tpValues,
            Callback = function(option)
                pcall(function()
                    local name = type(option) == "table" and option.Title or tostring(option)
                    local target = Players:FindFirstChild(name)
                    local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                    local targetChar = target and target.Character
                    local targetRoot = targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("UpperTorso") or targetChar:FindFirstChild("Torso"))
                    if myRoot and targetRoot then
                        myRoot.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0)
                    end
                end)
            end,
        })
    end

    ------------------------------------------------------------------ Конфиги
    local ConfigsLib = ctx.Configs

    local configsTab = Window:Tab({
        Title = "Конфиги",
        Desc = "Сохранение и загрузка настроек",
        Icon = "folder-open-bold",
        IconColor = Color3.fromHex("#D4D4D8"),
        IconShape = "Square",
        Border = true,
    })

    configsTab:Section({
        Title = "Конфиги",
        Desc = "Сохраняй наборы настроек и загружай их в один клик.",
        TextSize = 21,
        DescTextSize = 15,
    })

    local selectedConfig = nil
    local configInputEl = nil

    local function cfgListValues()
        local vals = {}
        if ConfigsLib and ConfigsLib.getList then
            local ok, list = pcall(ConfigsLib.getList)
            if ok and type(list) == "table" then
                for _, name in ipairs(list) do
                    table.insert(vals, { Title = name, Icon = "file-bold" })
                end
            end
        end
        return vals
    end

    local configDropdown = safe(configsTab, "Dropdown", {
        Title = "Сохранённые конфиги",
        Desc = "Выбери конфиг для загрузки или удаления",
        Values = cfgListValues(),
        Callback = function(option)
            local name = type(option) == "table" and option.Title or tostring(option)
            selectedConfig = name
            if configInputEl and type(configInputEl.Set) == "function" then
                pcall(function() configInputEl:Set(name) end)
            end
        end,
    })

    local function refreshConfigs(keep)
        if ConfigsLib and keep and ConfigsLib.has and not ConfigsLib.has(keep) then
            selectedConfig = nil
        end
        if not configDropdown then return end
        local vals = cfgListValues()
        pcall(function() configDropdown:Refresh(vals) end)
    end

    configInputEl = safe(configsTab, "Input", {
        Title = "Имя конфига",
        Desc = "Куда сохранить текущие настройки",
        Placeholder = "например, main",
        Value = selectedConfig or "",
        Callback = function(v)
            selectedConfig = v
        end,
    })

    local function targetName()
        local name = nil
        if configInputEl and type(configInputEl.Value) == "string" and configInputEl.Value ~= "" then
            name = configInputEl.Value
        end
        if not name or name == "" then
            name = selectedConfig
        end
        if type(name) == "string" then
            name = name:match("^%s*(.-)%s*$")
        end
        return name or ""
    end

    safe(configsTab, "Button", {
        Title = "Сохранить конфиг",
        Desc = "Сохранить текущие настройки под этим именем",
        Icon = "diskette-bold",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            if not ConfigsLib then
                notify("Конфиги", "Модуль конфигов не загружен", "triangle-alert")
                return
            end
            local name = targetName()
            if name == "" then
                notify("Конфиги", "Введи имя конфига", "triangle-alert")
                return
            end
            local ok, res = ConfigsLib.save(name)
            if ok then
                selectedConfig = res
                if configInputEl and type(configInputEl.Set) == "function" then
                    pcall(function() configInputEl:Set(res) end)
                end
                refreshConfigs(res)
                notify("Конфиги", "Сохранено: " .. tostring(res), "circle-check")
            else
                notify("Конфиги", tostring(res), "triangle-alert")
            end
        end,
    })

    safe(configsTab, "Button", {
        Title = "Загрузить конфиг",
        Desc = "Применить настройки выбранного конфига",
        Icon = "hard-drive-download",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            if not ConfigsLib then
                notify("Конфиги", "Модуль конфигов не загружен", "triangle-alert")
                return
            end
            local name = targetName()
            if name == "" then
                notify("Конфиги", "Выбери конфиг из списка", "triangle-alert")
                return
            end
            local ok, res = ConfigsLib.load(name)
            if ok then
                -- загрузка могла поменять тему и любые настройки
                if UI.SetTheme then
                    pcall(function() UI.SetTheme((Config.UI and Config.UI.Theme) or "Ink") end)
                end
                selectedConfig = name
                refreshConfigs(name)
                notify("Конфиги", "Загружено: " .. tostring(name), "circle-check")
            else
                notify("Конфиги", tostring(res), "triangle-alert")
            end
        end,
    })

    safe(configsTab, "Button", {
        Title = "Удалить конфиг",
        Desc = "Удалить выбранный конфиг",
        Icon = "trash-2",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            if not ConfigsLib then
                notify("Конфиги", "Модуль конфигов не загружен", "triangle-alert")
                return
            end
            local name = targetName()
            if name == "" then
                notify("Конфиги", "Выбери конфиг из списка", "triangle-alert")
                return
            end
            local ok, res = ConfigsLib.delete(name)
            if ok then
                selectedConfig = nil
                if configInputEl and type(configInputEl.Set) == "function" then
                    pcall(function() configInputEl:Set("") end)
                end
                refreshConfigs()
                notify("Конфиги", "Удалено: " .. tostring(name), "circle-check")
            else
                notify("Конфиги", tostring(res), "triangle-alert")
            end
        end,
    })

    safe(configsTab, "Button", {
        Title = "Обновить список",
        Desc = "Перечитать список сохранённых конфигов",
        Icon = "refresh-cw",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            refreshConfigs(selectedConfig)
            notify("Конфиги", "Список обновлён", "circle-info")
        end,
    })

    safe(configsTab, "Button", {
        Title = "Сбросить настройки",
        Desc = "Вернуть все настройки к стандартным значениям",
        Icon = "refresh-ccw",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            if not ConfigsLib then
                notify("Конфиги", "Модуль конфигов не загружен", "triangle-alert")
                return
            end
            local ok, res = ConfigsLib.reset()
            if ok then
                if UI.SetTheme then
                    pcall(function() UI.SetTheme((Config.UI and Config.UI.Theme) or "Ink") end)
                end
                refreshConfigs(selectedConfig)
                notify("Конфиги", "Настройки сброшены", "circle-check")
            else
                notify("Конфиги", tostring(res), "triangle-alert")
            end
        end,
    })

    group(configsTab, "Автоматизация")

    addToggle(configsTab, "Автозагрузка", "Загружать последний конфиг при запуске скрипта",
        function() return Config.Configs and Config.Configs.AutoLoad end,
        function(v)
            Config.Configs = Config.Configs or {}
            Config.Configs.AutoLoad = v
            if ConfigsLib and ConfigsLib.saveSettings then pcall(ConfigsLib.saveSettings) end
        end)

    addToggle(configsTab, "Автосохранение", "Сохранять последний конфиг при выгрузке скрипта",
        function() return Config.Configs and Config.Configs.AutoSave end,
        function(v)
            Config.Configs = Config.Configs or {}
            Config.Configs.AutoSave = v
            if ConfigsLib and ConfigsLib.saveSettings then pcall(ConfigsLib.saveSettings) end
        end)

    ------------------------------------------------------------------ Настройки
    local settingsTab = Window:Tab({
        Title = "Настройки",
        Desc = "Тема и управление",
        Icon = "settings",
        IconColor = Color3.fromHex("#A1A1AA"),
        IconShape = "Square",
        Border = true,
    })

    settingsTab:Section({
        Title = "Настройки",
        Desc = "Оформление и управление сессией.",
        TextSize = 21,
        DescTextSize = 15,
    })

    group(settingsTab, "Оформление")

    addToggle(settingsTab, "Светлая тема", "Белое меню вместо чёрного",
        function() return Config.UI.Theme == "Paper" end,
        function(v)
            UI.SetTheme(v and "Paper" or "Ink")
        end)

    group(settingsTab, "Сессия")

    settingsTab:Paragraph({
        Title = "Клавиша меню — " .. tostring(ctx.ToggleKey or "Insert"),
        Desc = "Открывает и закрывает окно. Повторный запуск скрипта сам выгружает предыдущую копию.",
    })

    addKeybind(settingsTab, "Клавиша меню", "Открытие и закрытие окна Zenith", "ToggleUI")

    settingsTab:Button({
        Title = "Выгрузить скрипт",
        Desc = "Остановить ESP и Aimbot, закрыть меню",
        Icon = "power",
        IconAlign = "Left",
        Justify = "Center",
        Callback = function()
            if ctx.onUnload then task.defer(ctx.onUnload) end
        end,
    })

    -- Показать первую вкладку сразу при запуске (WindUI сам не выбирает её)
    pcall(function() Window:SelectTab(1) end)
end

function UI.SetTheme(key)
    if not THEMES[key] then key = "Ink" end
    if configRef then
        configRef.UI = configRef.UI or {}
        configRef.UI.Theme = key
    end
    if UI.Lib and not UI.Destroyed then
        pcall(function() UI.Lib:SetTheme(THEMES[key]) end)
    end
    UI.Refresh()
end

function UI.Refresh()
    if UI.Refreshing then return end
    UI.Refreshing = true
    for _, t in ipairs(UI.Toggles) do
        local val = t.get() and true or false
        if t.el.Value ~= val then
            -- false — без вызова Callback, true — мгновенно, без анимации
            pcall(function() t.el:Set(val, false, true) end)
        end
    end
    for _, s in ipairs(UI.Sliders or {}) do
        local val = s.get()
        if type(val) == "number" then
            pcall(function() s.el:Set(val) end)
        end
    end
    for _, k in ipairs(UI.Keybinds or {}) do
        local val = k.get()
        if type(val) == "string" then
            pcall(function() k.el:Set(val) end)
        end
    end
    for _, cp in ipairs(UI.Colorpickers or {}) do
        local val = cp.get()
        if typeof(val) == "Color3" then
            pcall(function() cp.el:Set(val) end)
        end
    end
    for _, d in ipairs(UI.Dropdowns or {}) do
        local val = d.get()
        if val ~= nil and d.el.Value ~= val then
            pcall(function() d.el:Select(val) end)
            pcall(function()
                if type(d.el.Display) == "function" then d.el:Display() end
            end)
        end
    end
    UI.Refreshing = false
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
    UI.Sliders = {}
    UI.Keybinds = {}
    UI.Colorpickers = {}
    UI.Dropdowns = {}
    UI.Refreshing = false
    local w = UI.Window
    UI.Window = nil
    if w then
        pcall(function() w:Destroy() end)
    end
    UI.Lib = nil
    configRef = nil
end

return UI

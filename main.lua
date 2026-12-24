-- Zenith main.lua — точка входа (запускать через loadstring в экзекуторе, например Xeno)

-- Репозиторий с модулями
local REPO   = "morkovqwerc-dot/Zenith"
local BRANCH = "main"

-- Токен нужен ТОЛЬКО для приватного репозитория (fine-grained PAT, Contents: Read-only).
-- Для публичного репозитория оставь TOKEN = "".
local TOKEN  = ""

local RAW_BASE = ("https://raw.githubusercontent.com/%s/%s/"):format(REPO, BRANCH)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local function getGenv()
    if typeof(getgenv) == "function" then
        local ok, g = pcall(getgenv)
        if ok and type(g) == "table" then return g end
    end
    return _G
end
local GENV = getGenv()

-- Если Zenith уже запущен — выгружаем предыдущий экземпляр.
-- Так скрипт можно просто запустить второй раз, без перезахода в игру.
do
    local old = GENV.Zenith
    if type(old) == "table" and type(old.Unload) == "function" then
        pcall(old.Unload)
    end
    GENV.Zenith = nil
end

-- HTTP GET с поддержкой приватного репозитория (заголовок Authorization)
local function httpGet(url)
    local headers = {["User-Agent"] = "Zenith"}
    if TOKEN ~= "" then headers["Authorization"] = "Bearer " .. TOKEN end

    -- 1) request() — Xeno, Delta, Krnl, Synapse и т.п.
    local requestFn = (syn and syn.request) or (http and http.request) or request or http_request
    if type(requestFn) == "function" then
        local ok, res = pcall(requestFn, {Url = url, Method = "GET", Headers = headers})
        if ok and type(res) == "table" and res.StatusCode == 200 and type(res.Body) == "string" then
            return res.Body
        end
    end

    -- 2) запасной вариант: game:HttpGet
    local ok, body = pcall(function()
        if TOKEN ~= "" then
            return game:HttpGet(url, headers)
        end
        return game:HttpGet(url)
    end)
    if ok and type(body) == "string" and not body:find("404: Not Found", 1, true) then
        return body
    end
    return nil
end

-- Загрузка модуля по имени: качает <name>.lua из репозитория и выполняет
local function loadModule(name)
    local ok, res = pcall(function()
        local src = httpGet(RAW_BASE .. name .. ".lua")
        if type(src) ~= "string" then
            error("не удалось скачать " .. name .. ".lua (репозиторий приватный? укажи TOKEN)", 0)
        end
        if #src == 0 then return nil end -- пустой необязательный модуль
        local fn, err = loadstring(src, name)
        if not fn then error("loadstring: " .. tostring(err), 0) end
        return fn()
    end)
    if not ok then
        warn(("[Zenith] Ошибка загрузки %s: %s"):format(name, tostring(res)))
        return nil
    end
    return res
end

-- Основные модули
local Config = assert(loadModule("config"), "config.lua не загружен")
local Utils  = assert(loadModule("utils"),  "utils.lua не загружен")
local ESP    = assert(loadModule("esp"),    "esp.lua не загружен")
local Aimbot = assert(loadModule("aimbot"), "aimbot.lua не загружен")

-- Необязательные модули
local Misc     = loadModule("misc")
local Movement = loadModule("movement")
local Draw     = loadModule("draw")
local UI       = loadModule("ui")
local Configs  = loadModule("configs")
local HUD      = loadModule("hud")

-- Система конфигов: запоминаем схему и подтягиваем последний конфиг до запуска модулей
if Configs then
    pcall(Configs.init, Config)
    pcall(Configs.autoLoad)
end

-- Рендер: нативный Drawing, а если его нет/кончился лимит — GUI-эмулятор.
if Draw then
    pcall(ESP.setDrawing, Draw)
    pcall(Aimbot.setDrawing, Draw)
end

print(("Z load | v%s"):format(tostring(Config.Version)))

------------------------------------------------------------------------------
-- Состояние / выгрузка
------------------------------------------------------------------------------
local connections = {}
local unloaded = false

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections, c)
    return c
end

local unload
unload = function()
    if unloaded then return end
    unloaded = true

    if Configs and Configs.autoSave then pcall(Configs.autoSave) end

    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end
    connections = {}

    pcall(function() Aimbot.stop() end)
    pcall(function() ESP.clear(Config.ESP) end)
    if Movement and Movement.stop then pcall(Movement.stop) end
    if Misc and Misc.stop then pcall(Misc.stop) end
    if HUD and HUD.stop then pcall(HUD.stop) end
    if UI and UI.Destroy then pcall(UI.Destroy) end

    if GENV.Zenith and GENV.Zenith.Unload == unload then
        GENV.Zenith = nil
    end
end

-- Автосохранение последнего конфига, пока скрипт запущен (если включено)
if Configs then
    task.spawn(function()
        while not unloaded do
            task.wait(20)
            if unloaded then break end
            pcall(Configs.autoSave)
        end
    end)
end

------------------------------------------------------------------------------
-- ESP
------------------------------------------------------------------------------
local function applyESP()
    if unloaded then return end
    ESP.rebuild(Config.ESP)
    ESP.refreshHighlight(Config.ESP)
    if UI and UI.Refresh then UI.Refresh() end
end

local function hookPlayer(player)
    if player == LP then return end

    local function attach()
        if unloaded or not Config.ESP.Enabled then return end
        ESP.create(player, Config.ESP)
        ESP.applyHighlight(player, Config.ESP)
    end

    -- Игрок мог зайти с уже загруженным персонажем
    if player.Character then
        task.spawn(function()
            task.wait(0.1)
            attach()
        end)
    end

    connect(player.CharacterAdded, function()
        task.wait(0.1) -- ждём, пока персонаж прогрузится
        attach()
    end)
end

for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
connect(Players.PlayerAdded, hookPlayer)

connect(Players.PlayerRemoving, function(p)
    ESP.remove(p)
    local h = ESP.Highlights[p]
    if h then
        pcall(function() h:Destroy() end)
        ESP.Highlights[p] = nil
    end
end)

connect(RunService.RenderStepped, function()
    if not unloaded and Config.ESP.Enabled then pcall(ESP.render, Config.ESP) end
end)

applyESP()

------------------------------------------------------------------------------
-- Aimbot
------------------------------------------------------------------------------
pcall(Aimbot.start, Config.Aim)

local function onAimChanged()
    if not Config.Aim.Enabled then
        Aimbot.Holding = false
        Aimbot.Toggled = false
    end
    if Config.Aim.Activation ~= "Toggle" and not Aimbot.Holding then
        Aimbot.Toggled = false
    end
    if UI and UI.Refresh then UI.Refresh() end
end

local function applyExtras()
    if unloaded then return end
    if Movement and Movement.apply then pcall(Movement.apply, Config.Extras) end
    if Misc and Misc.apply then pcall(Misc.apply, Config.Extras) end
    if UI and UI.Refresh then UI.Refresh() end
end
applyExtras()

-- После загрузки конфига из UI применяем всё на лету
if Configs then
    Configs.onApply = function()
        applyESP()
        onAimChanged()
        applyExtras()
        if UI and UI.Refresh then UI.Refresh() end
    end
end

if HUD and HUD.start then
    pcall(HUD.start, {
        Config = Config,
        Aimbot = Aimbot,
        Utils  = Utils,
    })
end

------------------------------------------------------------------------------
-- Меню
------------------------------------------------------------------------------
if UI and UI.init then
    local ok, err = pcall(UI.init, {
        Config       = Config,
        Configs      = Configs,
        Version      = Config.Version,
        ToggleKey    = Utils.keyName(Config.Binds.ToggleUI),
        httpGet      = httpGet,
        onESPChanged = applyESP,
        onAimChanged = onAimChanged,
        onExtrasChanged = applyExtras,
        onUnload     = unload,
    })
    if not ok then
        warn("[Zenith] Ошибка запуска UI: " .. tostring(err))
    end
end

------------------------------------------------------------------------------
-- Бинды
------------------------------------------------------------------------------
local bindActions = {
    ToggleUI = function()
        if UI and UI.Toggle then UI.Toggle() end
    end,
    ESP = function()
        Config.ESP.Enabled = not Config.ESP.Enabled
        applyESP()
    end,
    Aimbot = function()
        Config.Aim.Enabled = not Config.Aim.Enabled
        onAimChanged()
    end,
}

-- Бинды из Extras -> переключают соответствующий флаг в Config.Extras
local extrasMap = {
    Speed   = "SpeedEnabled",
    Jump    = "JumpEnabled",
    Fly     = "Fly",
    Noclip  = "Noclip",
    InfiniteJump = "InfiniteJump",
    Freecam = "Freecam",
    Fullbright = "Fullbright",
    NoFog   = "NoFog",
    AntiAFK = "AntiAFK",
    NoParticles = "NoParticles",
}
for name, field in pairs(extrasMap) do
    bindActions[name] = function()
        Config.Extras[field] = not Config.Extras[field]
        applyExtras()
    end
end

connect(UserInputService.InputBegan, function(input, gameProcessed)
    if unloaded then return end
    if UI and UI.BindModal then return end
    local isMouse = tostring(input.UserInputType):match("MouseButton") ~= nil
    if gameProcessed and not isMouse then return end

    if Config.Aim.Enabled and Utils.isBindHit(input, Config.Binds.AimbotActivation) then
        if Config.Aim.Activation == "Toggle" then
            Aimbot.Toggled = not Aimbot.Toggled
        else
            Aimbot.Holding = true
        end
    end

    for name, b in pairs(Config.Binds) do
        if name ~= "AimbotActivation" and Utils.isBindHit(input, b) then
            local action = bindActions[name]
            if action then action() end
        end
    end
end)

connect(UserInputService.InputEnded, function(input)
    if unloaded then return end
    if Config.Aim.Activation ~= "Toggle" and Utils.isBindHit(input, Config.Binds.AimbotActivation) then
        Aimbot.Holding = false
    end
end)

------------------------------------------------------------------------------
-- Наружу (UI / консоль / повторный запуск)
------------------------------------------------------------------------------
GENV.Zenith = {
    Config   = Config,
    ESP      = ESP,
    Aimbot   = Aimbot,
    Movement = Movement,
    Misc     = Misc,
    Utils    = Utils,
    UI       = UI,
    Configs  = Configs,
    HUD      = HUD,
    applyESP = applyESP,
    applyExtras = applyExtras,
    Unload   = unload,
}

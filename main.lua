-- main.lua — точка входа (запускать через loadstring в экзекуторе, например Xeno)

-- Репозиторий с модулями
local REPO   = "walhityouset/MyScript"
local BRANCH = "main"

-- Токен нужен ТОЛЬКО для приватного репозитория.
-- Создай fine-grained PAT: GitHub -> Settings -> Developer settings ->
-- Personal access tokens -> Fine-grained tokens -> Generate new token:
--   Repository access: Only select repositories -> walhityouset/MyScript
--   Permissions -> Repository permissions -> Contents: Read-only
-- Для публичного репозитория оставь TOKEN = "".
local TOKEN  = ""

local RAW_BASE = ("https://raw.githubusercontent.com/%s/%s/"):format(REPO, BRANCH)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LP = Players.LocalPlayer

-- HTTP GET с поддержкой приватного репозитория (заголовок Authorization)
local function httpGet(url)
    local headers = {["User-Agent"] = "MyScript"}
    if TOKEN ~= "" then headers["Authorization"] = "Bearer " .. TOKEN end

    -- 1) request() — Xeno, Delta, Krnl, Synapse и т.п.
    local requestFn = (syn and syn.request) or (http and http.request) or request or http_request
    if type(requestFn) == "function" then
        local ok, res = pcall(requestFn, {Url = url, Method = "GET", Headers = headers})
        if ok and type(res) == "table" and res.StatusCode == 200 and type(res.Body) == "string" then
            return res.Body
        end
    end

    -- 2) запасной вариант: game:HttpGet (публичный репозиторий или экзекутор с поддержкой headers)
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
        warn(("[MyScript] Ошибка загрузки %s: %s"):format(name, tostring(res)))
        return nil
    end
    return res
end

-- Основные модули
local Config = assert(loadModule("config"), "config.lua не загружен")
local Utils  = assert(loadModule("utils"),  "utils.lua не загружен")
local ESP    = assert(loadModule("esp"),    "esp.lua не загружен")
local Aimbot = assert(loadModule("aimbot"), "aimbot.lua не загружен")

-- Необязательные модули (пока могут быть пустыми — тогда просто nil)
local Misc     = loadModule("misc")
local Movement = loadModule("movement")
local UI       = loadModule("ui")

------------------------------------------------------------------------------
-- ESP
------------------------------------------------------------------------------
local function applyESP()
    ESP.rebuild(Config.ESP)
    ESP.refreshHighlight(Config.ESP)
end

local function hookPlayer(player)
    if player == LP then return end
    player.CharacterAdded:Connect(function()
        task.wait(0.1) -- ждём, пока персонаж прогрузится
        if Config.ESP.Enabled then
            ESP.create(player, Config.ESP)
            ESP.applyHighlight(player, Config.ESP)
        end
    end)
end

for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)

Players.PlayerRemoving:Connect(function(p)
    ESP.remove(p)
    local h = ESP.Highlights[p]
    if h then
        pcall(function() h:Destroy() end)
        ESP.Highlights[p] = nil
    end
end)

RunService.RenderStepped:Connect(function()
    if Config.ESP.Enabled then ESP.render(Config.ESP) end
end)

applyESP()

------------------------------------------------------------------------------
-- Aimbot
------------------------------------------------------------------------------
Aimbot.start(Config.Aim)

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
        if not Config.Aim.Enabled then
            Aimbot.Holding = false
            Aimbot.Toggled = false
        end
    end,
}

-- Бинды из Extras -> переключают соответствующий флаг в Config.Extras
local extrasMap = {
    Speed   = "SpeedEnabled",
    Jump    = "JumpEnabled",
    Fly     = "Fly",
    Noclip  = "Noclip",
    Freecam = "Freecam",
}
for name, field in pairs(extrasMap) do
    bindActions[name] = function()
        Config.Extras[field] = not Config.Extras[field]
        if Movement and Movement.refresh then Movement.refresh(Config.Extras) end
    end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    for name, b in pairs(Config.Binds) do
        if name ~= "AimbotActivation" and Utils.isBindHit(input, b) then
            local action = bindActions[name]
            if action then action() end
        end
    end

    if Config.Aim.Enabled and Utils.isBindHit(input, Config.Binds.AimbotActivation) then
        if Config.Aim.Activation == "Toggle" then
            Aimbot.Toggled = not Aimbot.Toggled
        else
            Aimbot.Holding = true
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if Config.Aim.Activation ~= "Toggle" and Utils.isBindHit(input, Config.Binds.AimbotActivation) then
        Aimbot.Holding = false
    end
end)

-- Отдаём наружу для UI/консоли (необязательно)
getgenv = getgenv or function() return _G end
getgenv().MyScript = {
    Config = Config,
    ESP = ESP,
    Aimbot = Aimbot,
    Utils = Utils,
    applyESP = applyESP,
}

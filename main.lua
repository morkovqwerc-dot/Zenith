-- main.lua — точка входа (запускать через loadstring в экзекуторе, например Xeno)

-- ВАЖНО: замени BASE на реальный адрес, где лежат твои .lua файлы (raw GitHub и т.п.)
local BASE = "https://raw.githubusercontent.com/USER/REPO/main/"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LP = Players.LocalPlayer

-- Загрузка модуля по имени: качает BASE/<name>.lua и выполняет
local function loadModule(name)
    local ok, res = pcall(function()
        local src = game:HttpGet(BASE .. name .. ".lua")
        if type(src) ~= "string" or #src == 0 then return nil end
        local fn, err = loadstring(src, name)
        if not fn then error(err) end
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

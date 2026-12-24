local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

local Aimbot = {
    Conn = nil, Circle = nil, Target = nil, Holding = false, Toggled = false,
    SilentPos = nil, SilentPart = nil, SilentCFrame = nil,
    HookInstalled = false, SilentHookOk = false,
}

-- Рендер FOV-круга: нативный Drawing или GUI-эмулятор из draw.lua.
local DrawLib = nil

function Aimbot.setDrawing(d)
    DrawLib = d
end

local function destroyDrawing(o)
    if o == nil then return end
    pcall(function() o.Visible = false end)
    pcall(function() o:Remove() end)
    pcall(function() o:Destroy() end)
    pcall(function() o:Delete() end)
end

local function drawCircle()
    if DrawLib then
        local ok, c = pcall(DrawLib.new, "Circle")
        if ok and c then return c end
    end
    local ok, c = pcall(function() return Drawing.new("Circle") end)
    if ok and c then return c end
    return nil
end

local function getPart(char, cfg)
    return char:FindFirstChild(cfg.TargetPart or "Head")
        or char:FindFirstChild("Head")
        or char:FindFirstChild("HumanoidRootPart")
end

local function isVisible(char, origin, partPos)
    local ok, visible = pcall(function()
        local dir = partPos - origin
        if dir.Magnitude < 0.1 then return true end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { char, LP.Character }
        local hit = Workspace:Raycast(origin, dir, params)
        return hit == nil
    end)
    return ok and visible
end

local function getClosestTarget(cfg, cam)
    local closest = nil
    local shortest = cfg.FOV
    local center = cam.ViewportSize / 2
    local origin = cam.CFrame.Position
    local maxDist = cfg.MaxDistance or 0

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hum and hum.Health > 0 then
                local sameTeam = cfg.TeamCheck and LP.Team ~= nil and player.Team == LP.Team
                if not sameTeam then
                    local part = getPart(char, cfg)
                    if part then
                        local partPos = part.Position
                        -- onScreen не проверяем: цель у края экрана всё ещё
                        -- должна ловиться, достаточно Z > 0 (перед камерой).
                        local sp = cam:WorldToViewportPoint(partPos)
                        local inRange = maxDist <= 0 or (partPos - origin).Magnitude <= maxDist
                        if sp.Z > 0 and inRange and (not cfg.VisibleOnly or isVisible(char, origin, partPos)) then
                            local dist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if dist < shortest then shortest = dist; closest = player end
                        end
                    end
                end
            end
        end
    end
    return closest
end

local function aimAt(target, cfg, cam)
    if not target then return end
    local char = target.Character
    local part = char and getPart(char, cfg)
    if not part then return end
    local partPos = part.Position
    if cfg.Prediction > 0 then
        local vel = part.AssemblyLinearVelocity or Vector3.zero
        partPos = partPos + vel * cfg.Prediction
    end
    local desired = CFrame.new(cam.CFrame.Position, partPos)
    if cfg.Smoothness >= 1 then
        cam.CFrame = desired
    else
        cam.CFrame = cam.CFrame:Lerp(desired, cfg.Smoothness)
    end
end

local function clearSilent()
    Aimbot.SilentPos = nil
    Aimbot.SilentPart = nil
    Aimbot.SilentCFrame = nil
end

local function targetPos(target, cfg)
    local char = target and target.Character
    local part = char and getPart(char, cfg)
    if not part then return nil, nil end
    local pos = part.Position
    if (cfg.Prediction or 0) > 0 then
        local vel = part.AssemblyLinearVelocity or Vector3.zero
        pos = pos + vel * cfg.Prediction
    end
    return pos, part
end

-- Silent Aim: подменяем Mouse.Hit / Mouse.Target / Mouse.UnitRay у игры,
-- не трогая камеру. Работает через hookmetamethod (есть почти во всех
-- экзекьюторах); если его нет — режим откатывается на обычное наведение.
local function installSilentHook()
    if Aimbot.HookInstalled then return Aimbot.SilentHookOk end
    Aimbot.HookInstalled = true
    local ok, res = pcall(function()
        if type(hookmetamethod) ~= "function" or type(getrawmetatable) ~= "function" then
            return false
        end
        local mt = getrawmetatable(game)
        if type(mt) ~= "table" then return false end
        local oldIndex = mt.__index
        if type(oldIndex) ~= "function" then return false end
        local mouse = LP:GetMouse()
        if not mouse then return false end
        local function ours()
            if type(checkcaller) == "function" then
                local okc, c = pcall(checkcaller)
                if okc and c then return true end
            end
            return false
        end
        local newIndex = function(self, key)
            if self == mouse and not ours() then
                if key == "Hit" then
                    local cf = Aimbot.SilentCFrame
                    if cf ~= nil then return cf end
                elseif key == "Target" then
                    local part = Aimbot.SilentPart
                    if part ~= nil then return part end
                elseif key == "UnitRay" then
                    local cf = Aimbot.SilentCFrame
                    local cam = Workspace.CurrentCamera
                    if cf ~= nil and cam ~= nil then
                        local origin = cam.CFrame.Position
                        local dir = cf.Position - origin
                        if dir.Magnitude > 0.001 then
                            return Ray.new(origin, dir.Unit * 1000)
                        end
                    end
                end
            end
            return oldIndex(self, key)
        end
        local okHook = pcall(hookmetamethod, game, "__index", newIndex)
        return okHook
    end)
    Aimbot.SilentHookOk = ok and res and true or false
    return Aimbot.SilentHookOk
end

function Aimbot.start(cfg)
    if Aimbot.Conn then return end
    pcall(function() RunService:UnbindFromRenderStep("AimBotRender") end)
    pcall(installSilentHook)

    local circle = drawCircle()
    if circle then
        Aimbot.Circle = circle
        circle.Color = cfg.FOVColor or Color3.fromRGB(255, 255, 255)
        circle.Thickness = cfg.FOVThickness or 1
        circle.Transparency = cfg.FOVTransparency or 0.5
        circle.NumSides = 60
        circle.Radius = cfg.FOV
        circle.Filled = false
        circle.Visible = false
    end

    -- Last — гарантированно после всех камерных скриптов игры
    RunService:BindToRenderStep("AimBotRender", Enum.RenderPriority.Last.Value, function()
        local cam = Workspace.CurrentCamera
        if not cfg.Enabled or not cam then
            if Aimbot.Circle then Aimbot.Circle.Visible = false end
            Aimbot.Target = nil
            clearSilent()
            return
        end
        local active = Aimbot.Holding or Aimbot.Toggled
        if Aimbot.Circle then
            Aimbot.Circle.Position = cam.ViewportSize / 2
            Aimbot.Circle.Radius = cfg.FOV
            Aimbot.Circle.Color = cfg.FOVColor or Color3.fromRGB(255, 255, 255)
            Aimbot.Circle.Thickness = cfg.FOVThickness or 1
            Aimbot.Circle.Transparency = cfg.FOVTransparency or 0.5
            Aimbot.Circle.Visible = cfg.ShowFOV and (cfg.FOVAlways or active)
        end
        if active then
            Aimbot.Target = getClosestTarget(cfg, cam)
            if Aimbot.Target then
                if cfg.Mode == "Silent" and Aimbot.SilentHookOk then
                    -- камеру не двигаем: подменяем точку попадания для игры
                    local pos, part = targetPos(Aimbot.Target, cfg)
                    if pos and part then
                        Aimbot.SilentPos = pos
                        Aimbot.SilentPart = part
                        local dir = pos - cam.CFrame.Position
                        if dir.Magnitude > 0.001 then
                            Aimbot.SilentCFrame = CFrame.new(pos, pos + dir)
                        else
                            Aimbot.SilentCFrame = CFrame.new(pos)
                        end
                    else
                        clearSilent()
                    end
                else
                    clearSilent()
                    aimAt(Aimbot.Target, cfg, cam)
                end
            else
                clearSilent()
            end
        else
            Aimbot.Target = nil
            clearSilent()
        end
    end)
    Aimbot.Conn = true
end

function Aimbot.stop()
    pcall(function() RunService:UnbindFromRenderStep("AimBotRender") end)
    if Aimbot.Circle then
        destroyDrawing(Aimbot.Circle)
        Aimbot.Circle = nil
    end
    Aimbot.Target = nil
    Aimbot.Holding = false
    Aimbot.Toggled = false
    clearSilent()
    Aimbot.Conn = nil
end

return Aimbot

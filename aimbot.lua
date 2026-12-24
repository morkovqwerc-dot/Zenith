local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

local Aimbot = { Conn = nil, Circle = nil, Target = nil, Holding = false, Toggled = false }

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

function Aimbot.start(cfg)
    if Aimbot.Conn then return end
    pcall(function() RunService:UnbindFromRenderStep("AimBotRender") end)

    local circle = drawCircle()
    if circle then
        Aimbot.Circle = circle
        circle.Color = cfg.FOVColor or Color3.fromRGB(255, 255, 255)
        circle.Thickness = 1
        circle.Transparency = 0.5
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
            return
        end
        if Aimbot.Circle then
            Aimbot.Circle.Position = cam.ViewportSize / 2
            Aimbot.Circle.Radius = cfg.FOV
            Aimbot.Circle.Color = cfg.FOVColor or Color3.fromRGB(255, 255, 255)
            Aimbot.Circle.Visible = cfg.ShowFOV and (Aimbot.Holding or Aimbot.Toggled)
        end
        if Aimbot.Holding or Aimbot.Toggled then
            Aimbot.Target = getClosestTarget(cfg, cam)
            if Aimbot.Target then aimAt(Aimbot.Target, cfg, cam) end
        else
            Aimbot.Target = nil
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
    Aimbot.Conn = nil
end

return Aimbot

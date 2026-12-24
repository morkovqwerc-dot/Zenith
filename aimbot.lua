local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

local Aimbot = {
    Conn = nil, Circle = nil, Target = nil, TriggerTarget = nil,
    Holding = false, Toggled = false,
    SilentPos = nil, SilentPart = nil, SilentCFrame = nil, SilentCamCFrame = nil,
    LockedTarget = nil, NextTrigger = 0, CamRef = nil,
    HookInstalled = false, SilentHookOk = false,
}

-- Рендер FOV-круга: GUI-эмулятор из draw.lua (работает во всех экзекуторах).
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

local function passFilters(player, char, cfg)
    local sameTeam = cfg.TeamCheck and LP.Team ~= nil and player.Team == LP.Team
    return not sameTeam
end

local function getClosestTarget(cfg, cam)
    local closest = nil
    local shortest = cfg.FOV360 and math.huge or cfg.FOV
    local center = cam.ViewportSize / 2
    local origin = cam.CFrame.Position
    local maxDist = cfg.MaxDistance or 0

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hum and hum.Health > 0 and passFilters(player, char, cfg) then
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
    return closest
end

local function isValidTarget(player, cfg, cam)
    if not player or player == LP or not player.Parent then return false end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or hum.Health <= 0 then return false end
    if not passFilters(player, char, cfg) then return false end
    local part = getPart(char, cfg)
    if not part then return false end
    local partPos = part.Position
    local origin = cam.CFrame.Position
    local sp = cam:WorldToViewportPoint(partPos)
    if sp.Z <= 0 then return false end
    local maxDist = cfg.MaxDistance or 0
    if maxDist > 0 and (partPos - origin).Magnitude > maxDist then return false end
    if cfg.VisibleOnly and not isVisible(char, origin, partPos) then return false end
    return true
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
    Aimbot.SilentCamCFrame = nil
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

-- Silent Aim: игровая камера "видит" цель (CFrame камеры, ScreenPointToRay,
-- ViewportPointToRay, Mouse.Hit/Target/UnitRay), а игрок продолжает видеть
-- и свободно двигать свою камеру.
local function installSilentHook()
    if Aimbot.HookInstalled then return Aimbot.SilentHookOk end
    Aimbot.HookInstalled = true
    local ok, res = pcall(function()
        if type(hookmetamethod) ~= "function" or type(getrawmetatable) ~= "function" then
            return false
        end
        if type(checkcaller) ~= "function" then return false end
        local mt = getrawmetatable(game)
        if type(mt) ~= "table" then return false end
        local origIndex = mt.__index
        if type(origIndex) ~= "function" then return false end
        local mouse = LP:GetMouse()
        if not mouse then return false end
        local function ours()
            local okc, c = pcall(checkcaller)
            return okc and c and true or false
        end
        local function isCallerOurs()
            local okc, c = pcall(ours)
            return okc and c
        end

        local oldIndex = origIndex
        local newIndex = function(self, key)
            if not isCallerOurs() then
                if self == mouse then
                    if key == "Hit" then
                        local cf = Aimbot.SilentCFrame
                        if cf ~= nil then return cf end
                    elseif key == "Target" then
                        local part = Aimbot.SilentPart
                        if part ~= nil then return part end
                    elseif key == "UnitRay" then
                        local cf = Aimbot.SilentCFrame
                        local cam = Aimbot.CamRef
                        if cf ~= nil and cam ~= nil then
                            local origin = cam.CFrame.Position
                            local dir = cf.Position - origin
                            if dir.Magnitude > 0.001 then
                                return Ray.new(origin, dir.Unit * 1000)
                            end
                        end
                    end
                elseif self == Aimbot.CamRef then
                    if key == "CFrame" then
                        local cf = Aimbot.SilentCamCFrame
                        if cf ~= nil then return cf end
                    end
                end
            end
            return oldIndex(self, key)
        end
        local okIndex, oldFn = pcall(hookmetamethod, game, "__index", newIndex)
        if not okIndex then return false end
        if type(oldFn) == "function" then oldIndex = oldFn end

        -- namecall: ScreenPointToRay / ViewportPointToRay
        local okN = pcall(function()
            local oldNamecall
            oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
                if not isCallerOurs() and self == Aimbot.CamRef then
                    local okm, method = pcall(function()
                        if type(getnamecallmethod) == "function" then
                            return getnamecallmethod()
                        end
                        return nil
                    end)
                    if okm and (method == "ScreenPointToRay" or method == "ViewportPointToRay") then
                        local cf = Aimbot.SilentCFrame
                        local cam = Aimbot.CamRef
                        if cf ~= nil and cam ~= nil then
                            local origin = cam.CFrame.Position
                            local dir = cf.Position - origin
                            if dir.Magnitude > 0.001 then
                                return Ray.new(origin, dir.Unit * 1000)
                            end
                        end
                    end
                end
                return oldNamecall(self, ...)
            end)
            return type(oldNamecall) == "function"
        end)
        return true
    end)
    Aimbot.SilentHookOk = ok and res and true or false
    return Aimbot.SilentHookOk
end

local function sendClick(cam)
    if type(mouse1click) == "function" then
        local ok = pcall(mouse1click)
        if ok then return end
    end
    local okVim, vim = pcall(function() return game:GetService("VirtualInputManager") end)
    if okVim and vim then
        local pos = cam and cam.ViewportSize / 2 or Vector2.zero
        pcall(function()
            vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
        end)
        task.delay(0.03, function()
            pcall(function()
                vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
            end)
        end)
    end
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
        if not cam then return end
        Aimbot.CamRef = cam

        -- TriggerBot: сам кликает, когда цель в маленьком FOV
        if cfg.TriggerBot then
            local now = tick()
            if now >= (Aimbot.NextTrigger or 0) then
                local tcfg = {
                    FOV = cfg.TriggerFOV or 24,
                    FOV360 = false,
                    TargetPart = cfg.TargetPart,
                    TeamCheck = cfg.TeamCheck,
                    VisibleOnly = cfg.VisibleOnly,
                    MaxDistance = cfg.MaxDistance,
                }
                local trig = getClosestTarget(tcfg, cam)
                Aimbot.TriggerTarget = trig
                if trig then
                    Aimbot.NextTrigger = now + math.max(tonumber(cfg.TriggerDelay) or 0.1, 0.01)
                    sendClick(cam)
                end
            end
        else
            Aimbot.TriggerTarget = nil
        end

        if not cfg.Enabled then
            if Aimbot.Circle then Aimbot.Circle.Visible = false end
            Aimbot.Target = nil
            Aimbot.LockedTarget = nil
            clearSilent()
            return
        end

        local active = Aimbot.Holding or Aimbot.Toggled
        if Aimbot.Circle then
            local vp = cam.ViewportSize
            Aimbot.Circle.Position = vp / 2
            Aimbot.Circle.Radius = cfg.FOV360 and math.sqrt(vp.X * vp.X + vp.Y * vp.Y) or cfg.FOV
            Aimbot.Circle.Color = cfg.FOVColor or Color3.fromRGB(255, 255, 255)
            Aimbot.Circle.Thickness = cfg.FOVThickness or 1
            Aimbot.Circle.Transparency = cfg.FOVTransparency or 0.5
            Aimbot.Circle.Visible = cfg.ShowFOV and (cfg.FOVAlways or active)
        end
        if active then
            local target = nil
            if cfg.Focus and Aimbot.LockedTarget then
                if isValidTarget(Aimbot.LockedTarget, cfg, cam) then
                    target = Aimbot.LockedTarget
                else
                    Aimbot.LockedTarget = nil
                end
            end
            if not target then
                target = getClosestTarget(cfg, cam)
                if cfg.Focus and target then
                    Aimbot.LockedTarget = target
                end
            end
            if not cfg.Focus then Aimbot.LockedTarget = nil end
            Aimbot.Target = target
            if target then
                if cfg.Mode == "Silent" and Aimbot.SilentHookOk then
                    -- видимая камера свободна, игровая камера целится в цель
                    local pos, part = targetPos(target, cfg)
                    if pos and part then
                        local camPos = cam.CFrame.Position
                        local dir = pos - camPos
                        Aimbot.SilentPos = pos
                        Aimbot.SilentPart = part
                        if dir.Magnitude > 0.001 then
                            Aimbot.SilentCFrame = CFrame.new(pos, pos + dir)
                            Aimbot.SilentCamCFrame = CFrame.new(camPos, pos)
                        else
                            Aimbot.SilentCFrame = CFrame.new(pos)
                            Aimbot.SilentCamCFrame = CFrame.new(camPos)
                        end
                    else
                        clearSilent()
                    end
                else
                    clearSilent()
                    aimAt(target, cfg, cam)
                end
            else
                clearSilent()
            end
        else
            Aimbot.Target = nil
            Aimbot.LockedTarget = nil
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
    Aimbot.TriggerTarget = nil
    Aimbot.LockedTarget = nil
    Aimbot.CamRef = nil
    Aimbot.Holding = false
    Aimbot.Toggled = false
    clearSilent()
    Aimbot.Conn = nil
end

return Aimbot

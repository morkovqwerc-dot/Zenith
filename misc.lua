-- misc.lua — Fullbright, NoFog, Freecam, FOV камеры, время, тени, частицы, Anti-AFK.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Misc = {
    Conn = nil,
    cfg = nil,
    Saved = nil,
    FullbrightOn = false,
    NoFogOn = false,
    TimeOn = false,
    ShadowsOn = false,
    ParticlesOn = false,
    Particles = {},
    Freecam = {
        Active = false,
        Cam = nil,
        OldType = nil,
        OldCFrame = nil,
        Pos = Vector3.zero,
        Yaw = 0,
        Pitch = 0,
    },
    AntiAFKConn = nil,
    AntiAFKLast = 0,
}

local function ensureSaved()
    if Misc.Saved then return Misc.Saved end
    local saved = {
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        FogStart = Lighting.FogStart,
        FogEnd = Lighting.FogEnd,
        FogColor = Lighting.FogColor,
        ClockTime = Lighting.ClockTime,
        GlobalShadows = Lighting.GlobalShadows,
        FOV = 70,
    }
    local cam = Workspace.CurrentCamera
    if cam then
        pcall(function() saved.FOV = cam.FieldOfView end)
    end
    Misc.Saved = saved
    return saved
end

local function stopFreecam()
    local fc = Misc.Freecam
    if not fc.Active then return end
    fc.Active = false
    local cam = fc.Cam or Workspace.CurrentCamera
    if cam then
        pcall(function()
            if fc.OldType then cam.CameraType = fc.OldType end
            if fc.OldCFrame then cam.CFrame = fc.OldCFrame end
        end)
    end
    fc.Cam = nil
    fc.OldType = nil
    fc.OldCFrame = nil
end

local function startFreecam()
    local fc = Misc.Freecam
    if fc.Active then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local look = cam.CFrame.LookVector
    fc.Cam = cam
    fc.OldType = cam.CameraType
    fc.OldCFrame = cam.CFrame
    fc.Pos = cam.CFrame.Position
    fc.Yaw = math.atan2(-look.X, -look.Z)
    fc.Pitch = math.asin(math.clamp(look.Y, -1, 1))
    fc.Active = true
    pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
end

local function updateFreecam(dt)
    local fc = Misc.Freecam
    if not fc.Active then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if fc.Cam ~= cam then fc.Cam = cam end

    local mx, my = 0, 0
    local ok, dx, dy = pcall(function()
        local d = UserInputService:GetMouseDelta()
        return d.X, d.Y
    end)
    if ok then mx, my = dx or 0, dy or 0 end
    fc.Yaw = fc.Yaw - mx * 0.004
    fc.Pitch = math.clamp(fc.Pitch - my * 0.004, -math.rad(85), math.rad(85))

    local rot = CFrame.fromEulerAnglesYXZ(fc.Pitch, fc.Yaw, 0)
    local move = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + rot.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - rot.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + rot.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - rot.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0, 1, 0) end
    local speed = (Misc.cfg and Misc.cfg.FreecamSpeed) or 80
    if move.Magnitude > 0 then
        fc.Pos = fc.Pos + move.Unit * speed * math.max(dt or 0, 0)
    end
    cam.CFrame = CFrame.new(fc.Pos) * rot
end

local function restoreParticles()
    for obj in pairs(Misc.Particles) do
        pcall(function()
            if obj and obj.Parent then obj.Enabled = true end
        end)
    end
    Misc.Particles = {}
    Misc.ParticlesOn = false
end

local function applyNoParticles()
    if Misc.ParticlesOn then return end
    Misc.ParticlesOn = true
    for _, obj in ipairs(Workspace:GetDescendants()) do
        local ok, isFx = pcall(function()
            return obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles")
        end)
        if ok and isFx then
            pcall(function()
                if obj.Enabled then
                    obj.Enabled = false
                    Misc.Particles[obj] = true
                end
            end)
        end
    end
end

local function startAntiAFK()
    if Misc.AntiAFKConn then return end
    Misc.AntiAFKConn = RunService.Heartbeat:Connect(function()
        local cfg = Misc.cfg
        if not cfg or not cfg.AntiAFK then return end
        local now = os.clock()
        if now - Misc.AntiAFKLast < 25 then return end
        Misc.AntiAFKLast = now
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton1(Vector2.new(0, 0))
        end)
    end)
end

local function stopAntiAFK()
    if Misc.AntiAFKConn then
        pcall(function() Misc.AntiAFKConn:Disconnect() end)
        Misc.AntiAFKConn = nil
    end
end

local function onStep(dt)
    pcall(updateFreecam, dt)
end

function Misc.apply(cfg)
    if not cfg then return end
    Misc.cfg = cfg

    local saved = ensureSaved()

    if cfg.Fullbright then
        Lighting.Brightness = 2
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
        Misc.FullbrightOn = true
    elseif Misc.FullbrightOn then
        Lighting.Brightness = saved.Brightness
        Lighting.Ambient = saved.Ambient
        Lighting.OutdoorAmbient = saved.OutdoorAmbient
        Misc.FullbrightOn = false
    end

    if cfg.NoFog then
        Lighting.FogStart = 1e5
        Lighting.FogEnd = 1e6
        Lighting.FogColor = Color3.new(0.75, 0.75, 0.75)
        Misc.NoFogOn = true
    elseif Misc.NoFogOn then
        Lighting.FogStart = saved.FogStart
        Lighting.FogEnd = saved.FogEnd
        Lighting.FogColor = saved.FogColor
        Misc.NoFogOn = false
    end

    if cfg.TimeEnabled then
        Lighting.ClockTime = cfg.ClockTime or 14
        Misc.TimeOn = true
    elseif Misc.TimeOn then
        Lighting.ClockTime = saved.ClockTime
        Misc.TimeOn = false
    end

    if cfg.NoShadows then
        Lighting.GlobalShadows = false
        Misc.ShadowsOn = true
    elseif Misc.ShadowsOn then
        Lighting.GlobalShadows = saved.GlobalShadows
        Misc.ShadowsOn = false
    end

    if cfg.NoParticles then
        applyNoParticles()
    elseif Misc.ParticlesOn then
        restoreParticles()
    end

    local cam = Workspace.CurrentCamera
    if cam and cfg.CameraFOV then
        pcall(function() cam.FieldOfView = cfg.CameraFOV end)
    end

    if cfg.Freecam then
        startFreecam()
        if not Misc.Conn then
            Misc.Conn = RunService.RenderStepped:Connect(onStep)
        end
    else
        stopFreecam()
    end

    if cfg.AntiAFK then startAntiAFK() else stopAntiAFK() end
end

Misc.refresh = Misc.apply

function Misc.stop()
    local saved = Misc.Saved
    Misc.cfg = {
        Fullbright = false,
        NoFog = false,
        Freecam = false,
        TimeEnabled = false,
        NoShadows = false,
        NoParticles = false,
        AntiAFK = false,
        CameraFOV = (saved and saved.FOV) or 70,
    }
    pcall(Misc.apply, Misc.cfg)
    if Misc.Conn then
        pcall(function() Misc.Conn:Disconnect() end)
        Misc.Conn = nil
    end
    stopFreecam()
    stopAntiAFK()
    restoreParticles()
    Misc.Saved = nil
    Misc.cfg = nil
end

return Misc

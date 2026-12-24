-- misc.lua — Fullbright, NoFog, Freecam.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Misc = {
    Conn = nil,
    cfg = nil,
    Saved = nil,
    FullbrightOn = false,
    NoFogOn = false,
    Freecam = {
        Active = false,
        Cam = nil,
        OldType = nil,
        OldCFrame = nil,
        Pos = Vector3.zero,
        Yaw = 0,
        Pitch = 0,
    },
}

local function ensureSaved()
    if Misc.Saved then return Misc.Saved end
    Misc.Saved = {
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        FogStart = Lighting.FogStart,
        FogEnd = Lighting.FogEnd,
        FogColor = Lighting.FogColor,
    }
    return Misc.Saved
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
    if fc.Cam ~= cam then
        fc.Cam = cam
    end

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

    if cfg.Freecam then
        startFreecam()
        if not Misc.Conn then
            Misc.Conn = RunService.RenderStepped:Connect(onStep)
        end
    else
        stopFreecam()
    end
end

Misc.refresh = Misc.apply

function Misc.stop()
    Misc.cfg = {
        Fullbright = false,
        NoFog = false,
        Freecam = false,
    }
    pcall(Misc.apply, Misc.cfg)
    if Misc.Conn then
        pcall(function() Misc.Conn:Disconnect() end)
        Misc.Conn = nil
    end
    stopFreecam()
    Misc.Saved = nil
    Misc.cfg = nil
end

return Misc

-- movement.lua — Speed, Jump, InfiniteJump, Fly, Noclip.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

local Movement = {
    Conn = nil,
    JumpConn = nil,
    cfg = nil,
    Noclipped = {},
    Flying = false,
    FlyBV = nil,
    FlyGyro = nil,
    FlyRoot = nil,
    SpeedHum = nil,
    SpeedOn = false,
    OrigWalk = 16,
    JumpHum = nil,
    JumpOn = false,
    OrigJump = 50,
    OrigUseJumpPower = true,
}

local function getChar()
    return LP.Character
end

local function getHum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function restoreNoclip()
    for part in pairs(Movement.Noclipped) do
        pcall(function()
            if part and part.Parent then part.CanCollide = true end
        end)
    end
    Movement.Noclipped = {}
end

local function stopFly()
    if not Movement.Flying and not Movement.FlyBV and not Movement.FlyGyro then return end
    local hum = getHum()
    if hum and Movement.FlyHum == hum then
        pcall(function() hum.PlatformStand = false end)
    end
    if Movement.FlyBV then
        pcall(function() Movement.FlyBV:Destroy() end)
        Movement.FlyBV = nil
    end
    if Movement.FlyGyro then
        pcall(function() Movement.FlyGyro:Destroy() end)
        Movement.FlyGyro = nil
    end
    Movement.Flying = false
    Movement.FlyRoot = nil
    Movement.FlyHum = nil
end

local function startFly(root, hum)
    local bv = Instance.new("BodyVelocity")
    bv.Name = "ZenithFly"
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bv.P = 1e4
    bv.Velocity = Vector3.zero
    bv.Parent = root

    local gyro = Instance.new("BodyGyro")
    gyro.Name = "ZenithFlyGyro"
    gyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    gyro.P = 1e4
    gyro.D = 50
    gyro.CFrame = root.CFrame
    gyro.Parent = root

    if hum then pcall(function() hum.PlatformStand = true end) end

    Movement.FlyBV = bv
    Movement.FlyGyro = gyro
    Movement.FlyRoot = root
    Movement.FlyHum = hum
    Movement.Flying = true
end

local function updateFly(cfg)
    local root = getRoot()
    local hum = getHum()
    if not cfg.Fly then
        stopFly()
        return
    end
    if not root then
        stopFly()
        return
    end
    if Movement.Flying and (Movement.FlyRoot ~= root or not Movement.FlyBV or Movement.FlyBV.Parent ~= root) then
        stopFly()
    end
    if not Movement.Flying then
        startFly(root, hum)
    end

    local cam = Workspace.CurrentCamera
    local bv = Movement.FlyBV
    if not cam or not bv then return end

    local dir = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end

    if dir.Magnitude > 0 then
        bv.Velocity = dir.Unit * (cfg.FlySpeed or 50)
    else
        bv.Velocity = Vector3.zero
    end
    if Movement.FlyGyro then
        Movement.FlyGyro.CFrame = CFrame.new(root.Position, root.Position + cam.CFrame.LookVector)
    end
end

local function updateSpeedJump(cfg)
    local hum = getHum()
    if not hum then
        Movement.SpeedHum = nil
        Movement.SpeedOn = false
        Movement.JumpHum = nil
        Movement.JumpOn = false
        return
    end

    -- Speed
    if Movement.SpeedHum ~= hum then
        Movement.SpeedHum = hum
        Movement.SpeedOn = false
    end
    if cfg.SpeedEnabled then
        if not Movement.SpeedOn then
            Movement.SpeedOn = true
            Movement.OrigWalk = hum.WalkSpeed
        end
        hum.WalkSpeed = cfg.SpeedValue or 32
    elseif Movement.SpeedOn then
        Movement.SpeedOn = false
        hum.WalkSpeed = Movement.OrigWalk or 16
        Movement.SpeedHum = nil
    end

    -- Jump
    if Movement.JumpHum ~= hum then
        Movement.JumpHum = hum
        Movement.JumpOn = false
    end
    if cfg.JumpEnabled then
        if not Movement.JumpOn then
            Movement.JumpOn = true
            Movement.OrigJump = hum.JumpPower
            Movement.OrigUseJumpPower = hum.UseJumpPower
        end
        hum.UseJumpPower = true
        hum.JumpPower = cfg.JumpValue or 120
    elseif Movement.JumpOn then
        Movement.JumpOn = false
        hum.UseJumpPower = Movement.OrigUseJumpPower
        hum.JumpPower = Movement.OrigJump or 50
        Movement.JumpHum = nil
    end
end

local function updateNoclip(cfg)
    if cfg.Noclip then
        local char = getChar()
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                    Movement.Noclipped[part] = true
                end
            end
        end
    end
end

local function onStep(dt)
    local cfg = Movement.cfg
    if not cfg then return end
    pcall(updateSpeedJump, cfg)
    pcall(updateNoclip, cfg)
    pcall(updateFly, cfg)
end

local function onJumpRequest()
    local cfg = Movement.cfg
    if not cfg or not cfg.InfiniteJump then return end
    local hum = getHum()
    if hum and hum.Health > 0 then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
end

function Movement.apply(cfg)
    if not cfg then return end
    Movement.cfg = cfg
    if not Movement.Conn then
        Movement.Conn = RunService.RenderStepped:Connect(onStep)
    end
    if not Movement.JumpConn then
        Movement.JumpConn = UserInputService.JumpRequest:Connect(onJumpRequest)
    end
    -- Применяем сразу, не дожидаясь следующего кадра
    pcall(updateSpeedJump, cfg)
    pcall(updateNoclip, cfg)
    pcall(updateFly, cfg)
    if not cfg.Noclip then
        restoreNoclip()
    end
end

Movement.refresh = Movement.apply

function Movement.stop()
    if Movement.Conn then
        pcall(function() Movement.Conn:Disconnect() end)
        Movement.Conn = nil
    end
    if Movement.JumpConn then
        pcall(function() Movement.JumpConn:Disconnect() end)
        Movement.JumpConn = nil
    end
    local cfg = Movement.cfg
    Movement.cfg = cfg and {
        SpeedEnabled = false, JumpEnabled = false,
        Noclip = false, Fly = false,
    } or nil
    local hum = getHum()
    if hum then
        if Movement.SpeedOn then pcall(function() hum.WalkSpeed = Movement.OrigWalk or 16 end) end
        if Movement.JumpOn then
            pcall(function()
                hum.UseJumpPower = Movement.OrigUseJumpPower
                hum.JumpPower = Movement.OrigJump or 50
            end)
        end
    end
    restoreNoclip()
    stopFly()
    Movement.cfg = nil
end

return Movement

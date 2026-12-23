return {
    Version = "5.0",
    UI = {
        Theme = "Ink", -- Ink (чёрная) / Paper (светлая)
    },
    ESP = {
        Enabled = false,
        Box = true, CornerBox = false, Fill = false,
        Chams = false, Skeleton = false, Tracer = false,
        Name = true, Health = true, Distance = true, HeadCircle = false,
        BoxColor = Color3.fromRGB(255, 60, 60),
        SkelColor = Color3.fromRGB(255, 255, 255),
        TextSize = 14, Transparency = 1,
    },
    Aim = {
        Enabled = false, FOV = 150, Smoothness = 0.25,
        Prediction = 0.15, TargetPart = "Head",
        TeamCheck = true, ShowFOV = true, Activation = "Hold",
    },
    Extras = {
        SpeedEnabled = false, SpeedValue = 32,
        JumpEnabled = false, JumpValue = 120,
        Fly = false, FlySpeed = 50,
        Noclip = false, InfiniteJump = false,
        Fullbright = false, NoFog = false, Freecam = false,
    },
    Binds = {
        ToggleUI = {key = Enum.KeyCode.Insert, isKb = true},
        ESP = {key = nil, isKb = true},
        Aimbot = {key = nil, isKb = true},
        AimbotActivation = {key = Enum.UserInputType.MouseButton2, isKb = false},
        Speed = {key = nil, isKb = true},
        Jump = {key = nil, isKb = true},
        Fly = {key = nil, isKb = true},
        Noclip = {key = nil, isKb = true},
        Freecam = {key = nil, isKb = true},
    },
}

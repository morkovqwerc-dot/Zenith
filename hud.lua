-- hud.lua — оверлей: TargetESP карточка цели и список активных функций/биндов.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HUD = {
    Gui = nil,
    Conn = nil,
    Running = false,
    Config = nil,
    Aimbot = nil,
    Utils = nil,
}

local THEME = {
    dark = {
        Panel = Color3.fromHex("#0B0B0D"),
        PanelTr = 0.12,
        Text = Color3.fromHex("#FAFAFA"),
        Muted = Color3.fromHex("#A1A1AA"),
        Stroke = Color3.fromHex("#FAFAFA"),
        StrokeTr = 0.78,
        Sub = Color3.fromHex("#18181B"),
        Accent = Color3.fromHex("#FAFAFA"),
        BarBg = Color3.fromHex("#27272A"),
    },
    light = {
        Panel = Color3.fromHex("#FAFAFA"),
        PanelTr = 0.08,
        Text = Color3.fromHex("#18181B"),
        Muted = Color3.fromHex("#52525B"),
        Stroke = Color3.fromHex("#18181B"),
        StrokeTr = 0.82,
        Sub = Color3.fromHex("#E4E4E7"),
        Accent = Color3.fromHex("#18181B"),
        BarBg = Color3.fromHex("#D4D4D8"),
    },
}

local function parentGui()
    local okG, g = pcall(function() return gethui and gethui() end)
    if okG and typeof(g) == "Instance" then return g end
    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
    if okC and typeof(cg) == "Instance" then return cg end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        if k ~= "Parent" then o[k] = v end
    end
    if parent then o.Parent = parent end
    return o
end

local function addCorner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = obj
    return c
end

local function addStroke(obj, color, transparency, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Transparency = transparency
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end

function HUD.stop()
    HUD.Running = false
    if HUD.Conn then
        pcall(function() HUD.Conn:Disconnect() end)
        HUD.Conn = nil
    end
    if HUD.Gui then
        pcall(function() HUD.Gui:Destroy() end)
        HUD.Gui = nil
    end
end

function HUD.start(opts)
    if HUD.Running then return end
    opts = opts or {}
    HUD.Config = opts.Config
    HUD.Aimbot = opts.Aimbot
    HUD.Utils = opts.Utils
    if not HUD.Config or not HUD.Aimbot or not HUD.Utils then return end

    local okGui, gui = pcall(function()
        local s = Instance.new("ScreenGui")
        s.Name = "ZenithHUD"
        s.IgnoreGuiInset = true
        s.ResetOnSpawn = false
        s.DisplayOrder = 999998
        s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        s.Parent = parentGui()
        return s
    end)
    if not okGui or not gui then return end
    HUD.Gui = gui
    HUD.Running = true

    ------------------------------------------------------------------ TargetESP
    local card = mk("Frame", {
        BackgroundColor3 = THEME.dark.Panel,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(296, 82),
        Position = UDim2.new(0.5, 0, 0, -100),
        AnchorPoint = Vector2.new(0.5, 0),
        Visible = false,
    }, gui)
    addCorner(card, 14)
    local cardStroke = addStroke(card, THEME.dark.Stroke, 1, 1)

    local accent = mk("Frame", {
        BackgroundColor3 = THEME.dark.Accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 3, 1, -20),
        Position = UDim2.fromOffset(0, 10),
        BackgroundTransparency = 1,
    }, card)
    addCorner(accent, 2)

    local avatarFrame = mk("Frame", {
        BackgroundColor3 = THEME.dark.Sub,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(54, 54),
        Position = UDim2.fromOffset(226, 14),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, card)
    addCorner(avatarFrame, 12)
    local avatar = mk("ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Image = "",
        ScaleType = Enum.ScaleType.Crop,
        ImageTransparency = 1,
    }, avatarFrame)

    local nameLabel = mk("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 9),
        Size = UDim2.new(1, -96, 0, 20),
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        Text = "",
        TextColor3 = THEME.dark.Text,
        TextTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)

    local userLabel = mk("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 28),
        Size = UDim2.new(1, -96, 0, 14),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        Text = "",
        TextColor3 = THEME.dark.Muted,
        TextTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)

    local hpLabel = mk("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 44),
        Size = UDim2.new(1, -96, 0, 13),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        Text = "HP",
        TextColor3 = THEME.dark.Muted,
        TextTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, card)

    local hpBg = mk("Frame", {
        BackgroundColor3 = THEME.dark.BarBg,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 62),
        Size = UDim2.new(1, -96, 0, 6),
        BackgroundTransparency = 1,
    }, card)
    addCorner(hpBg, 3)
    local hpFill = mk("Frame", {
        BackgroundColor3 = THEME.dark.Accent,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
    }, hpBg)
    addCorner(hpFill, 3)

    ------------------------------------------------------------------ KeyBinds HUD
    local bindPanel = mk("Frame", {
        BackgroundColor3 = THEME.dark.Panel,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 216, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(0, 16, 1, -16),
        AnchorPoint = Vector2.new(0, 1),
        Visible = false,
    }, gui)
    addCorner(bindPanel, 12)
    local bindStroke = addStroke(bindPanel, THEME.dark.Stroke, 0.82, 1)
    local bindPad = Instance.new("UIPadding")
    bindPad.PaddingTop = UDim.new(0, 9)
    bindPad.PaddingBottom = UDim.new(0, 9)
    bindPad.PaddingLeft = UDim.new(0, 10)
    bindPad.PaddingRight = UDim.new(0, 10)
    bindPad.Parent = bindPanel
    local bindLayout = Instance.new("UIListLayout")
    bindLayout.FillDirection = Enum.FillDirection.Vertical
    bindLayout.Padding = UDim.new(0, 4)
    bindLayout.SortOrder = Enum.SortOrder.LayoutOrder
    bindLayout.Parent = bindPanel
    local bindHeader = mk("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 16),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        Text = "АКТИВНЫЕ ФУНКЦИИ",
        TextColor3 = THEME.dark.Muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
    }, bindPanel)

    ------------------------------------------------------------------ Анимация
    local alpha = 0
    local hpSmooth = 1
    local lastTheme = nil
    local lastSig = nil
    local rows = {}
    local currentTarget = nil
    local lastTime = tick()

    local function getTheme()
        local cfg = HUD.Config
        local name = cfg and cfg.UI and cfg.UI.Theme or "Ink"
        if name == "Paper" then return THEME.light, "Paper" end
        return THEME.dark, "Ink"
    end

    local function applyTheme(t)
        card.BackgroundColor3 = t.Panel
        cardStroke.Color = t.Stroke
        accent.BackgroundColor3 = t.Accent
        avatarFrame.BackgroundColor3 = t.Sub
        nameLabel.TextColor3 = t.Text
        userLabel.TextColor3 = t.Muted
        hpLabel.TextColor3 = t.Muted
        hpBg.BackgroundColor3 = t.BarBg
        hpFill.BackgroundColor3 = t.Accent
        bindPanel.BackgroundColor3 = t.Panel
        bindStroke.Color = t.Stroke
        bindHeader.TextColor3 = t.Muted
        for _, r in ipairs(rows) do
            r.name.TextColor3 = t.Text
            r.key.TextColor3 = t.Muted
            r.dot.BackgroundColor3 = t.Accent
        end
    end

    local KEY_LABELS = {
        MouseButton1 = "ЛКМ", MouseButton2 = "ПКМ", MouseButton3 = "СКМ",
        MouseButton4 = "MB4", MouseButton5 = "MB5",
        MouseLeft = "ЛКМ", MouseRight = "ПКМ",
    }

    local function bindLabel(bind)
        if not bind or not bind.key then return "ON" end
        local key = nil
        if HUD.Utils and HUD.Utils.keyName then
            key = HUD.Utils.keyName(bind)
        else
            key = tostring(bind.key):match("([^%.]+)$")
        end
        if not key or key == "" or key == "KeyBind" then return "ON" end
        return KEY_LABELS[key] or key
    end

    local function collectActive()
        local cfg = HUD.Config
        local list = {}
        local function add(name, enabled, bind)
            if enabled then
                table.insert(list, { name = name, key = bindLabel(bind) })
            end
        end
        add("Aimbot" .. ((cfg.Aim.Mode == "Silent") and " [Silent]" or ""), cfg.Aim.Enabled, cfg.Binds.Aimbot)
        add("TriggerBot", cfg.Aim.TriggerBot, nil)
        add("Focus Target", cfg.Aim.Focus, nil)
        add("ESP", cfg.ESP.Enabled, cfg.Binds.ESP)
        add("Speed", cfg.Extras.SpeedEnabled, cfg.Binds.Speed)
        add("Jump", cfg.Extras.JumpEnabled, cfg.Binds.Jump)
        add("Infinite Jump", cfg.Extras.InfiniteJump, cfg.Binds.InfiniteJump)
        add("Fly", cfg.Extras.Fly, cfg.Binds.Fly)
        add("Noclip", cfg.Extras.Noclip, cfg.Binds.Noclip)
        add("Freecam", cfg.Extras.Freecam, cfg.Binds.Freecam)
        add("Fullbright", cfg.Extras.Fullbright, cfg.Binds.Fullbright)
        add("NoFog", cfg.Extras.NoFog, cfg.Binds.NoFog)
        add("NoParticles", cfg.Extras.NoParticles, cfg.Binds.NoParticles)
        add("Anti-AFK", cfg.Extras.AntiAFK, cfg.Binds.AntiAFK)
        return list
    end

    local function rowName(n)
        if n == "Speed" then return "Скорость" end
        if n == "Jump" then return "Прыжок" end
        if n == "Infinite Jump" then return "Беск. прыжок" end
        if n == "Fly" then return "Полёт" end
        if n == "Noclip" then return "Noclip" end
        if n == "Freecam" then return "Freecam" end
        if n == "Fullbright" then return "Fullbright" end
        if n == "NoFog" then return "NoFog" end
        if n == "NoParticles" then return "Без частиц" end
        if n == "Anti-AFK" then return "Anti-AFK" end
        if n == "TriggerBot" then return "TriggerBot" end
        if n == "Focus Target" then return "Focus Target" end
        return n
    end

    local function rebuildBinds(list, t)
        for _, r in ipairs(rows) do
            pcall(function() r.frame:Destroy() end)
        end
        rows = {}
        for i, item in ipairs(list) do
            local row = mk("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 17),
                LayoutOrder = 10 + i,
            }, bindPanel)
            local dot = mk("Frame", {
                BackgroundColor3 = t.Accent,
                BorderSizePixel = 0,
                Size = UDim2.fromOffset(6, 6),
                Position = UDim2.new(0, 0, 0.5, -3),
                AnchorPoint = Vector2.new(0, 0.5),
            }, row)
            addCorner(dot, 3)
            local nl = mk("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(12, 0),
                Size = UDim2.new(1, -64, 1, 0),
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                Text = rowName(item.name),
                TextColor3 = t.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, row)
            local kl = mk("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.new(1, -58, 0, 0),
                Size = UDim2.fromOffset(58, 17),
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                Text = item.key,
                TextColor3 = t.Muted,
                TextXAlignment = Enum.TextXAlignment.Right,
            }, row)
            table.insert(rows, { frame = row, dot = dot, name = nl, key = kl })
        end
        bindHeader.LayoutOrder = 1
        bindPanel.Visible = #list > 0 and HUD.Config.UI.KeybindsHud and true or false
    end

    HUD.Conn = RunService.RenderStepped:Connect(function(dt)
        if not HUD.Running then return end
        local cfg = HUD.Config
        if not cfg then return end
        if not HUD.Gui or HUD.Gui.Parent == nil then return end
        local now = tick()
        dt = math.clamp(now - lastTime, 0, 0.1)
        lastTime = now

        local t, themeKey = getTheme()
        if themeKey ~= lastTheme then
            lastTheme = themeKey
            applyTheme(t)
        end

        ------------------------------------------------------------------ TargetESP
        local target = nil
        if cfg.UI.TargetHud ~= false then
            local a = HUD.Aimbot
            target = a.Target or a.TriggerTarget
        end
        if target and (not target.Parent or not target.Character) then target = nil end
        if target then
            if target ~= currentTarget then
                currentTarget = target
                pcall(function()
                    avatar.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(target.UserId)
                end)
                nameLabel.Text = target.DisplayName and (target.DisplayName ~= "" and target.DisplayName or target.Name) or target.Name
                userLabel.Text = "@" .. tostring(target.Name)
                hpSmooth = 1
            end
        else
            currentTarget = nil
        end
        local want = target and 1 or 0
        alpha = alpha + (want - alpha) * math.clamp(dt * 10, 0, 1)
        if alpha < 0.01 and want == 0 then alpha = 0 end

        if alpha > 0.005 then
            card.Visible = true
            card.Position = UDim2.new(0.5, 0, 0, -92 + 108 * alpha)
            card.BackgroundTransparency = 1 - (1 - t.PanelTr) * alpha
            cardStroke.Transparency = 1 - (1 - t.StrokeTr) * alpha
            accent.BackgroundTransparency = 1 - alpha
            avatarFrame.BackgroundTransparency = 1 - alpha
            avatar.ImageTransparency = 1 - alpha
            nameLabel.TextTransparency = 1 - alpha
            userLabel.TextTransparency = 1 - alpha
            hpLabel.TextTransparency = 1 - alpha
            hpBg.BackgroundTransparency = 1 - (1 - 0.1) * alpha
        else
            card.Visible = false
        end

        if target then
            local char = target.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                local maxHp = math.max(hum.MaxHealth, 1)
                local ratio = math.clamp(hum.Health / maxHp, 0, 1)
                hpSmooth = hpSmooth + (ratio - hpSmooth) * math.clamp(dt * 12, 0, 1)
                hpFill.Size = UDim2.new(hpSmooth, 0, 1, 0)
                hpFill.BackgroundTransparency = 1 - alpha
                hpLabel.Text = ("HP  %d / %d"):format(math.floor(hum.Health + 0.5), math.floor(maxHp + 0.5))
            end
        end

        ------------------------------------------------------------------ KeyBinds HUD
        if cfg.UI.KeybindsHud == false then
            bindPanel.Visible = false
        else
            local list = collectActive()
            local sig = themeKey
            for _, item in ipairs(list) do
                sig = sig .. "|" .. item.name .. ":" .. item.key
            end
            if sig ~= lastSig then
                lastSig = sig
                rebuildBinds(list, t)
            end
            bindPanel.Visible = #list > 0
        end
    end)
end

return HUD

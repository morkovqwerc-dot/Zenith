local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

local ESP = { Drawings = {}, Highlights = {} }

-- Backend рендера: нативный Drawing или GUI-эмулятор из draw.lua.
local DrawLib = nil
local lastBackend = nil

function ESP.setDrawing(d)
    DrawLib = d
    lastBackend = nil
end

--------------------------------------------------------------------------------
-- Безопасная работа с Drawing
-- В разных экзекьюторах Drawing может быть userdata или таблицей,
-- а метод удаления называться Remove / Destroy / Delete (или отсутствовать).
--------------------------------------------------------------------------------

local function isDrawing(o)
    local t = type(o)
    if t == "userdata" then return true end
    if t ~= "table" then return false end
    local ok, res = pcall(function()
        return type(o.Remove) == "function"
            or type(o.Destroy) == "function"
            or type(o.Visible) == "boolean"
    end)
    return ok and res
end

local function destroyDrawing(o)
    if o == nil then return end
    if type(o) == "table" and not isDrawing(o) then
        for _, child in pairs(o) do destroyDrawing(child) end
        return
    end
    if not isDrawing(o) then return end
    -- Сначала прячем: даже если у экзекьютора нет метода удаления,
    -- объект не останется висеть на экране.
    pcall(function() o.Visible = false end)
    pcall(function() o:Remove() end)
    pcall(function() o:Destroy() end)
    pcall(function() o:Delete() end)
end

local function hideAll(d)
    for _, o in pairs(d) do
        if isDrawing(o) then
            pcall(function() o.Visible = false end)
        elseif type(o) == "table" then
            for _, b in pairs(o) do
                if isDrawing(b) then pcall(function() b.Visible = false end) end
            end
        end
    end
end

local function draw(class, props)
    local ok, d
    if DrawLib then
        ok, d = pcall(DrawLib.new, class)
    else
        -- Запасной путь, если draw.lua не загрузился
        ok, d = pcall(function() return Drawing.new(class) end)
    end
    if not ok or d == nil then return nil end
    for k, v in pairs(props or {}) do
        pcall(function() d[k] = v end)
    end
    return d
end

local function clearDrawingsOnly()
    local list = {}
    for p in pairs(ESP.Drawings) do list[#list + 1] = p end
    for _, p in ipairs(list) do ESP.remove(p) end
    ESP.Drawings = {}
end

local function destroyHighlight(player)
    local h = ESP.Highlights[player]
    if h then
        ESP.Highlights[player] = nil
        pcall(function() h:Destroy() end)
    end
end

--------------------------------------------------------------------------------
-- Создание / удаление объектов под текущие настройки
--------------------------------------------------------------------------------

local SKEL_SLOTS = 14

local BONES_R15 = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}

local BONES_R6 = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}

-- cfg.Transparency: 1 — плотно, 0.3 — едва заметно.
-- Drawing.Transparency наоборот: 0 — видно, 1 — прозрачно.
local function alphaOf(cfg)
    return 1 - math.clamp(cfg.Transparency or 1, 0, 1)
end

local function syncPlayer(player, cfg, char)
    local d = ESP.Drawings[player]
    if not d then
        d = {}
        ESP.Drawings[player] = d
    end

    local col = cfg.BoxColor or Color3.fromRGB(255, 255, 255)

    if cfg.Box then
        if not d.box then d.box = draw("Square", {Thickness = 1, Filled = false}) end
    elseif d.box then destroyDrawing(d.box); d.box = nil end

    if cfg.Fill then
        if not d.fill then d.fill = draw("Square", {Thickness = 1, Filled = true}) end
    elseif d.fill then destroyDrawing(d.fill); d.fill = nil end

    if cfg.CornerBox then
        if not d.corners then
            local arr = {}
            for i = 1, 8 do arr[i] = draw("Line", {Thickness = 2}) end
            d.corners = arr
        end
    elseif d.corners then destroyDrawing(d.corners); d.corners = nil end

    if cfg.Name then
        if not d.name then
            d.name = draw("Text", {
                Color = Color3.fromRGB(255, 255, 255),
                Center = true, Outline = true, OutlineColor = Color3.new(), Font = 2,
            })
        end
    elseif d.name then destroyDrawing(d.name); d.name = nil end

    if cfg.Health then
        if not d.healthBg then
            d.healthBg = draw("Square", {Color = Color3.new(), Thickness = 1, Filled = true, Transparency = 0.5})
        end
        if not d.health then
            d.health = draw("Square", {Color = Color3.fromRGB(60, 220, 90), Thickness = 1, Filled = true, Transparency = 0.3})
        end
    else
        if d.healthBg then destroyDrawing(d.healthBg); d.healthBg = nil end
        if d.health then destroyDrawing(d.health); d.health = nil end
    end

    if cfg.Distance then
        if not d.dist then
            d.dist = draw("Text", {
                Color = Color3.fromRGB(210, 210, 215), Size = 12,
                Center = true, Outline = true, OutlineColor = Color3.new(), Font = 2,
            })
        end
    elseif d.dist then destroyDrawing(d.dist); d.dist = nil end

    if cfg.Tracer then
        if not d.tracer then
            d.tracer = draw("Line", {Color = Color3.fromRGB(255, 255, 255), Thickness = 1})
        end
    elseif d.tracer then destroyDrawing(d.tracer); d.tracer = nil end

    if cfg.HeadCircle then
        if not d.head then
            d.head = draw("Circle", {Thickness = 1, NumSides = 24, Filled = false})
        end
    elseif d.head then destroyDrawing(d.head); d.head = nil end

    if cfg.Skeleton then
        if not d.skel then
            local arr = {}
            for i = 1, SKEL_SLOTS do arr[i] = draw("Line", {Thickness = 1}) end
            d.skel = arr
        end
    elseif d.skel then destroyDrawing(d.skel); d.skel = nil end

    if not d.box and not d.fill and not d.corners and not d.name
        and not d.healthBg and not d.health and not d.dist
        and not d.tracer and not d.head and not d.skel then
        ESP.Drawings[player] = nil
        return nil
    end

    return d, alphaOf(cfg), col
end

--------------------------------------------------------------------------------
-- Отрисовка
--------------------------------------------------------------------------------

local function getCorners(root, cam)
    local pos = root.Position
    local corners = {}
    for xi = -1, 1, 2 do
        for yi = -1, 1, 2 do
            for zi = -1, 1, 2 do
                local wp = pos + Vector3.new(1.6 * xi, 2.75 * yi, 1.6 * zi)
                local sp = cam:WorldToViewportPoint(wp)
                -- onScreen игнорируем: WorldToViewportPoint возвращает false
                -- для любой точки за пределами экрана, из-за чего игроки
                -- у края экрана полностью пропадали. Важно только Z > 0.
                if sp.Z <= 0 then return nil end
                corners[#corners + 1] = Vector2.new(sp.X, sp.Y)
            end
        end
    end
    return corners
end

local function setLine(ln, x1, y1, x2, y2, col, tr)
    if not ln then return end
    ln.From = Vector2.new(x1, y1)
    ln.To = Vector2.new(x2, y2)
    ln.Color = col
    ln.Transparency = tr
    ln.Visible = true
end

local function updatePlayer(player, cfg, d, tr, col, char, hum, root, cam, corners)
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    for _, c in ipairs(corners) do
        if c.X < minX then minX = c.X end
        if c.Y < minY then minY = c.Y end
        if c.X > maxX then maxX = c.X end
        if c.Y > maxY then maxY = c.Y end
    end

    local w, h = maxX - minX, maxY - minY
    if w < 2 or h < 2 then
        hideAll(d)
        return
    end
    local px, py = minX, minY
    local function eff(base)
        if cfg.Rainbow then
            local speed = cfg.RainbowSpeed or 0.5
            local hue = (tick() * speed + (player.UserId % 100) / 100) % 1
            return Color3.fromHSV(hue, 0.85, 1)
        end
        return base
    end
    local boxCol = eff(col)
    local radius = cfg.Rounded and (cfg.CornerRadius or 8) or 0
    local glowOn = cfg.Glow and true or false
    local glowSize = cfg.GlowSize or 4
    local glowTr = cfg.GlowTransparency or 0.65

    if d.box then
        local b = d.box
        b.Size = Vector2.new(w, h)
        b.Position = Vector2.new(px, py)
        b.Color = boxCol
        b.Transparency = tr
        b.Radius = radius
        b.Glow = glowOn
        b.GlowSize = glowSize
        b.GlowTransparency = glowTr
        b.Visible = true
    end

    if d.fill then
        local f = d.fill
        f.Size = Vector2.new(w, h)
        f.Position = Vector2.new(px, py)
        f.Color = boxCol
        f.Transparency = math.clamp(1 - (cfg.Transparency or 1) * 0.4, 0.2, 0.9)
        f.Radius = radius
        f.Glow = glowOn
        f.GlowSize = glowSize
        f.GlowTransparency = glowTr
        f.Visible = true
    end

    if d.corners then
        local L = math.clamp(math.min(w, h) * 0.2, 6, 28)
        local cs = d.corners
        setLine(cs[1], px, py, px + L, py, boxCol, tr)
        setLine(cs[2], px, py, px, py + L, boxCol, tr)
        setLine(cs[3], px + w, py, px + w - L, py, boxCol, tr)
        setLine(cs[4], px + w, py, px + w, py + L, boxCol, tr)
        setLine(cs[5], px, py + h, px + L, py + h, boxCol, tr)
        setLine(cs[6], px, py + h, px, py + h - L, boxCol, tr)
        setLine(cs[7], px + w, py + h, px + w - L, py + h, boxCol, tr)
        setLine(cs[8], px + w, py + h, px + w, py + h - L, boxCol, tr)
        for i = 1, 8 do
            local ln = cs[i]
            if ln then
                ln.Glow = glowOn
                ln.GlowSize = glowSize
                ln.GlowTransparency = glowTr
            end
        end
    end

    if d.name then
        local textSize = cfg.TextSize or 14
        local n = d.name
        n.Text = player.Name
        n.Size = textSize
        n.Position = Vector2.new(px + w / 2, py - textSize - 2)
        n.Color = eff(cfg.TextColor or Color3.fromRGB(255, 255, 255))
        n.Outline = true
        n.OutlineColor = Color3.new(0, 0, 0)
        n.Transparency = tr
        n.Visible = true
    end

    if d.health and d.healthBg then
        local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        local bg, bar = d.healthBg, d.health
        bg.Size = Vector2.new(5, h)
        bg.Position = Vector2.new(px - 8, py)
        bg.Visible = true
        bar.Color = cfg.HealthColor or Color3.fromRGB(80, 230, 120)
        bar.Size = Vector2.new(3, h * ratio)
        bar.Position = Vector2.new(px - 7, py + h * (1 - ratio))
        bar.Visible = true
    end

    if d.dist then
        local distM = (root.Position - cam.CFrame.Position).Magnitude
        local dt = d.dist
        dt.Text = tostring(math.floor(distM + 0.5)) .. "m"
        dt.Position = Vector2.new(px + w / 2, py + h + 2)
        dt.Color = eff(cfg.TextColor or Color3.fromRGB(255, 255, 255))
        dt.Transparency = tr
        dt.Visible = true
    end

    if d.tracer then
        local vp = cam.ViewportSize
        local t = d.tracer
        t.From = Vector2.new(vp.X / 2, vp.Y / 2)
        t.To = Vector2.new(px + w / 2, py + h / 2)
        t.Color = eff(cfg.TracerColor or Color3.new(1, 1, 1))
        t.Transparency = tr
        t.Glow = glowOn
        t.GlowSize = glowSize
        t.GlowTransparency = glowTr
        t.Visible = true
    end

    if d.head then
        local head = char:FindFirstChild("Head")
        local hp = head and cam:WorldToViewportPoint(head.Position)
        if hp and hp.Z > 0 then
            local tp = cam:WorldToViewportPoint(head.Position + Vector3.new(0, (head.Size.Y or 1) * 0.5, 0))
            local radius = 10
            if tp.Z > 0 then
                radius = (Vector2.new(tp.X, tp.Y) - Vector2.new(hp.X, hp.Y)).Magnitude
            end
            d.head.Position = Vector2.new(hp.X, hp.Y)
            d.head.Radius = math.clamp(radius, 4, 400)
            d.head.Color = boxCol
            d.head.Transparency = tr
            d.head.Glow = glowOn
            d.head.GlowSize = glowSize
            d.head.GlowTransparency = glowTr
            d.head.Visible = true
        else
            d.head.Visible = false
        end
    end

    if d.skel then
        local bones = char:FindFirstChild("UpperTorso") and BONES_R15 or BONES_R6
        local skelColor = eff(cfg.SkelColor or Color3.fromRGB(255, 255, 255))
        for i = 1, SKEL_SLOTS do
            local ln = d.skel[i]
            local pair = bones[i]
            local a = pair and char:FindFirstChild(pair[1])
            local b = pair and char:FindFirstChild(pair[2])
            if ln then
                if a and b then
                    local p1 = cam:WorldToViewportPoint(a.Position)
                    local p2 = cam:WorldToViewportPoint(b.Position)
                    if p1.Z > 0 and p2.Z > 0 then
                        ln.From = Vector2.new(p1.X, p1.Y)
                        ln.To = Vector2.new(p2.X, p2.Y)
                        ln.Color = skelColor
                        ln.Transparency = tr
                        ln.Thickness = math.max(cfg.Glow and 1.5 or 1, 1)
                        ln.Glow = glowOn
                        ln.GlowSize = glowSize
                        ln.GlowTransparency = glowTr
                        ln.Visible = true
                    else
                        ln.Visible = false
                    end
                else
                    ln.Visible = false
                end
            end
        end
    end
end

--------------------------------------------------------------------------------
-- Публичный API
--------------------------------------------------------------------------------

function ESP.create(player, cfg)
    if player == LP or not cfg or not cfg.Enabled then return end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or hum.Health <= 0 then return end
    syncPlayer(player, cfg, char)
end

function ESP.remove(player)
    local d = ESP.Drawings[player]
    if not d then return end
    ESP.Drawings[player] = nil
    for _, o in pairs(d) do destroyDrawing(o) end
end

function ESP.clear(cfg)
    local list = {}
    for p in pairs(ESP.Drawings) do list[#list + 1] = p end
    for _, p in ipairs(list) do ESP.remove(p) end
    ESP.Drawings = {}

    local hlist = {}
    for p in pairs(ESP.Highlights) do hlist[#hlist + 1] = p end
    for _, p in ipairs(hlist) do
        local h = ESP.Highlights[p]
        ESP.Highlights[p] = nil
        if h then pcall(function() h:Destroy() end) end
    end
    ESP.Highlights = {}
end

function ESP.rebuild(cfg)
    if not cfg.Enabled then
        ESP.clear(cfg)
        return
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hum and hum.Health > 0 then
                syncPlayer(player, cfg, char)
            elseif ESP.Drawings[player] then
                ESP.remove(player)
            end
        end
    end
end

function ESP.applyHighlight(player, cfg)
    local char = player.Character
    local h = ESP.Highlights[player]

    if not (cfg and cfg.Enabled and cfg.Chams) or not char then
        if h then
            ESP.Highlights[player] = nil
            pcall(function() h:Destroy() end)
        end
        return
    end

    local col = cfg.ChamsColor or cfg.BoxColor or Color3.fromRGB(255, 255, 255)
    local fillTr = cfg.ChamsTransparency or 0.55
    local ok = false
    if h then
        ok = pcall(function()
            if h.Adornee ~= char then
                h.Adornee = char
            end
            if h.Parent ~= char then h.Parent = char end
            h.FillColor = col
            h.OutlineColor = col
            h.FillTransparency = fillTr
            h.OutlineTransparency = 0
            h.Enabled = true
        end)
    end

    if not ok then
        if h then pcall(function() h:Destroy() end) end
        h = Instance.new("Highlight")
        h.FillColor = col
        h.OutlineColor = col
        h.FillTransparency = fillTr
        h.OutlineTransparency = 0
        h.Adornee = char
        h.Parent = char
        ESP.Highlights[player] = h
    end
end

function ESP.refreshHighlight(cfg)
    if not cfg.Enabled or not cfg.Chams then
        local list = {}
        for p in pairs(ESP.Highlights) do list[#list + 1] = p end
        for _, p in ipairs(list) do
            local h = ESP.Highlights[p]
            ESP.Highlights[p] = nil
            if h then pcall(function() h:Destroy() end) end
        end
        return
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then ESP.applyHighlight(p, cfg) end
    end
end

function ESP.render(cfg)
    if not cfg.Enabled then
        if next(ESP.Drawings) ~= nil then ESP.clear(cfg) end
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
            -- pcall на игрока: ошибка на одном персонаже не должна ломать
            -- отрисовку всем остальным.
            pcall(function()
                local char = player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if not char or not hum or hum.Health <= 0 or not root then
                    if ESP.Drawings[player] then ESP.remove(player) end
                else
                    local hide = false
                    if cfg.TeamCheck and LP.Team ~= nil and player.Team == LP.Team then
                        hide = true
                    end
                    if not hide and (cfg.MaxDistance or 0) > 0
                        and (root.Position - cam.CFrame.Position).Magnitude > cfg.MaxDistance then
                        hide = true
                    end
                    local d = ESP.Drawings[player]
                    if hide then
                        if d then hideAll(d) end
                    else
                        local dd, tr, col = syncPlayer(player, cfg, char)
                        if dd then
                            local corners = getCorners(root, cam)
                            if corners and #corners >= 4 then
                                updatePlayer(player, cfg, dd, tr, col, char, hum, root, cam, corners)
                            else
                                hideAll(dd)
                            end
                        end
                    end
                end
            end)
        end
    end
end

return ESP

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera
local LP = Players.LocalPlayer

local ESP = { Drawings = {}, Highlights = {}, Connections = {} }

local function draw(class, props)
    local d = Drawing.new(class)
    for k,v in pairs(props) do d[k] = v end
    return d
end

function ESP.create(player, cfg)
    if player == LP or ESP.Drawings[player] then return end
    local data = {bones = {}}
    if cfg.Box then data.box = draw("Square", {Color=cfg.BoxColor, Thickness=1, Filled=false, Transparency=cfg.Transparency, Visible=false}) end
    if cfg.CornerBox then
        data.corners = {}
        for i = 1, 4 do data.corners[i] = draw("Square", {Color=cfg.BoxColor, Thickness=2, Filled=false, Transparency=cfg.Transparency, Visible=false}) end
    end
    if cfg.Fill then data.fill = draw("Square", {Color=cfg.BoxColor, Thickness=1, Filled=true, Transparency=0.7, Visible=false}) end
    if cfg.Name then data.name = draw("Text", {Color=Color3.fromRGB(255,255,255), Size=cfg.TextSize, Center=true, Outline=true, OutlineColor=Color3.new(), Transparency=cfg.Transparency, Visible=false, Font=2}) end
    if cfg.Health then
        data.healthBg = draw("Square", {Color=Color3.new(), Thickness=1, Filled=true, Transparency=0.5, Visible=false})
        data.health = draw("Square", {Color=Color3.fromRGB(60,220,90), Thickness=1, Filled=true, Transparency=0.3, Visible=false})
    end
    if cfg.Distance then data.dist = draw("Text", {Color=Color3.fromRGB(200,200,200), Size=12, Center=true, Outline=true, OutlineColor=Color3.new(), Transparency=cfg.Transparency, Visible=false, Font=2}) end
    if cfg.Tracer then data.tracer = draw("Line", {Color=Color3.fromRGB(255,255,255), Thickness=1, Transparency=cfg.Transparency, Visible=false}) end
    if cfg.HeadCircle then data.head = draw("Circle", {Color=cfg.BoxColor, Thickness=1, Transparency=cfg.Transparency, NumSides=24, Filled=false, Visible=false}) end
    ESP.Drawings[player] = data
end

function ESP.remove(player)
    local d = ESP.Drawings[player]
    if not d then return end
    for k,o in pairs(d) do
        if type(o) == "table" then
            for _,b in pairs(o) do pcall(function() b:Remove() end) end
        else
            pcall(function() o:Remove() end)
        end
    end
    ESP.Drawings[player] = nil
end

function ESP.clear(cfg)
    for p in pairs(ESP.Drawings) do ESP.remove(p) end
    for p, h in pairs(ESP.Highlights) do
        pcall(function() h:Destroy() end)
    end
    ESP.Highlights = {}
end

function ESP.rebuild(cfg)
    ESP.clear(cfg)
    if cfg.Enabled then
        for _, p in ipairs(Players:GetPlayers()) do ESP.create(p, cfg) end
    end
end

function ESP.applyHighlight(player, cfg)
    local char = player.Character
    if not char then return end
    local h = ESP.Highlights[player]
    if cfg.Chams and cfg.Enabled then
        if not h then
            h = Instance.new("Highlight")
            h.FillColor = cfg.BoxColor
            h.OutlineColor = cfg.BoxColor
            h.FillTransparency = 0.5
            h.OutlineTransparency = 0
            h.Adornee = char
            h.Parent = char
            ESP.Highlights[player] = h
        end
    elseif h then
        h:Destroy()
        ESP.Highlights[player] = nil
    end
end

function ESP.refreshHighlight(cfg)
    for p, h in pairs(ESP.Highlights) do
        if not cfg.Chams or not cfg.Enabled then h:Destroy(); ESP.Highlights[p] = nil end
    end
    if cfg.Enabled and cfg.Chams then
        for _, p in ipairs(Players:GetPlayers()) do ESP.applyHighlight(p, cfg) end
    end
end

local BONES = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}

local function getCorners(char)
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local pos = root.Position
    local size = Vector3.new(3, 5.5, 3)
    local corners = {}
    for x = -0.5, 0.5, 1 do
        for y = -0.5, 0.5, 1 do
            for z = -0.5, 0.5, 1 do
                local wp = pos + Vector3.new(size.X * x, size.Y * y, size.Z * z)
                local sp, on = Camera:WorldToViewportPoint(wp)
                if on and sp.Z > 0 then
                    table.insert(corners, Vector2.new(sp.X, sp.Y))
                end
            end
        end
    end
    return corners
end

function ESP.render(cfg)
    if not cfg.Enabled then return end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
            local data = ESP.Drawings[player]
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not data or not char or not hum or hum.Health <= 0 then
                if data then
                    for k,o in pairs(data) do
                        if type(o) == "table" then for _,b in pairs(o) do b.Visible = false end
                        else o.Visible = false end
                    end
                end
            else
                local corners = getCorners(char)
                if corners and #corners >= 4 then
                    local minX, minY = math.huge, math.huge
                    local maxX, maxY = -math.huge, -math.huge
                    for _, c in ipairs(corners) do
                        minX = math.min(minX, c.X); minY = math.min(minY, c.Y)
                        maxX = math.max(maxX, c.X); maxY = math.max(maxY, c.Y)
                    end
                    local w, h = maxX - minX, maxY - minY
                    local px, py = minX, minY

                    if data.box then
                        data.box.Size = Vector2.new(w, h); data.box.Position = Vector2.new(px, py)
                        data.box.Color = cfg.BoxColor; data.box.Visible = true
                    end
                    if data.fill then
                        data.fill.Size = Vector2.new(w, h); data.fill.Position = Vector2.new(px, py)
                        data.fill.Visible = true
                    end
                    if data.name then
                        data.name.Text = player.Name
                        data.name.Position = Vector2.new(px + w/2, py - cfg.TextSize - 2)
                        data.name.Visible = true
                    end
                    if data.health and data.healthBg then
                        local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        data.healthBg.Size = Vector2.new(5, h)
                        data.healthBg.Position = Vector2.new(px - 8, py)
                        data.healthBg.Visible = true
                        data.health.Size = Vector2.new(3, h * ratio)
                        data.health.Position = Vector2.new(px - 7, py + h * (1 - ratio))
                        data.health.Visible = true
                    end
                    if data.tracer then
                        local center = Camera.ViewportSize / 2
                        data.tracer.From = Vector2.new(center.X, center.Y)
                        data.tracer.To = Vector2.new(px + w/2, py + h/2)
                        data.tracer.Visible = true
                    end
                end
            end
        end
    end
end

return ESP

-- draw.lua — единый рендер для ESP/Aimbot.
-- Использует нативный Drawing, если он есть и работает; иначе прозрачно
-- подменяет его GUI-эмулятором (Frame/TextLabel/UIStroke). Так ESP работает
-- даже в экзекьюторах без Drawing или когда лимит Drawing исчерпан.

local Players = game:GetService("Players")

local Draw = {}

-- Всегда рисуем через GUI-эмулятор: нативный Drawing (Square/Line/Circle)
-- в части экзекьюторов создаётся, но не отображается на экране — из-за этого
-- пропадали боксы ESP. GUI-эмулятор работает везде.
local backend = "gui"
local native = nil

--------------------------------------------------------------------------------
-- GUI-эмулятор Drawing
--------------------------------------------------------------------------------

local gui = nil
local nodeCount = 0

local function ensureGui()
    if gui and gui.Parent ~= nil then return gui end
    gui = nil
    local ok, sg = pcall(function()
        local s = Instance.new("ScreenGui")
        s.Name = "ZenithDraw"
        s.IgnoreGuiInset = true
        s.ResetOnSpawn = false
        s.DisplayOrder = 999999
        s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

        local parent = nil
        local okG, g = pcall(function() return gethui and gethui() end)
        if okG and typeof(g) == "Instance" then
            parent = g
        else
            local okC, cg = pcall(function() return game:GetService("CoreGui") end)
            if okC and typeof(cg) == "Instance" then
                parent = cg
            else
                parent = Players.LocalPlayer:WaitForChild("PlayerGui")
            end
        end
        s.Parent = parent
        return s
    end)
    if ok then gui = sg end
    return gui
end

local function newGuiObject(class)
    local parent = ensureGui()
    if not parent then return nil end

    local kind = tostring(class)
    local node, stroke
    local glow, glowStroke, glowCorner, corner
    local destroyed = false
    local state = { Visible = false }

    if kind == "Square" or kind == "Circle" then
        node = Instance.new("Frame")
        node.BorderSizePixel = 0
        node.BackgroundTransparency = 1
        node.Visible = false
        node.ZIndex = 2
        if kind == "Circle" then
            node.AnchorPoint = Vector2.new(0.5, 0.5)
            corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(1, 0)
            corner.Parent = node
        end
        stroke = Instance.new("UIStroke")
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Transparency = 1
        stroke.Parent = node
        node.Parent = parent
    elseif kind == "Line" then
        node = Instance.new("Frame")
        node.BorderSizePixel = 0
        node.AnchorPoint = Vector2.new(0.5, 0.5)
        node.Visible = false
        node.ZIndex = 2
        node.Parent = parent
    elseif kind == "Text" then
        node = Instance.new("TextLabel")
        node.BackgroundTransparency = 1
        node.AnchorPoint = Vector2.new(0.5, 0.5)
        node.Size = UDim2.fromOffset(800, 40)
        node.Font = Enum.Font.GothamBold
        node.Text = ""
        node.TextSize = 14
        node.TextColor3 = Color3.new(1, 1, 1)
        node.TextXAlignment = Enum.TextXAlignment.Center
        node.TextYAlignment = Enum.TextYAlignment.Center
        node.TextWrapped = false
        node.TextScaled = false
        node.RichText = false
        node.ClipsDescendants = false
        node.ZIndex = 1000
        node.Visible = false
        node.Parent = parent
    else
        return nil
    end

    nodeCount = nodeCount + 1

    local function ensureGlow()
        if glow then return end
        glow = Instance.new("Frame")
        glow.Name = "ZenithGlow"
        glow.BorderSizePixel = 0
        glow.BackgroundTransparency = 1
        glow.ZIndex = 1
        glow.Visible = false
        if kind == "Circle" or kind == "Line" then
            glow.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        if kind == "Square" or kind == "Circle" then
            glowStroke = Instance.new("UIStroke")
            glowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            glowStroke.Parent = glow
        end
        glow.Parent = parent
    end

    local function applyRadius(radius)
        if kind ~= "Square" then return end
        if radius and radius > 0 then
            if not corner then
                corner = Instance.new("UICorner")
                corner.Parent = node
            end
            corner.CornerRadius = UDim.new(0, radius)
            if glow then
                if not glowCorner then
                    glowCorner = Instance.new("UICorner")
                    glowCorner.Parent = glow
                end
                glowCorner.CornerRadius = UDim.new(0, radius)
            end
        elseif corner then
            corner.CornerRadius = UDim.new(0, 0)
            if glowCorner then glowCorner.CornerRadius = UDim.new(0, 0) end
        end
    end

    local function applyGlow(col, glowTr, pad)
        local useGlow = state.Visible and state.Glow and true or false
        if not useGlow then
            if glow then glow.Visible = false end
            return
        end
        ensureGlow()
        if kind == "Square" then
            local pos = state.Position or Vector2.zero
            local size = state.Size or Vector2.zero
            glow.Position = UDim2.fromOffset(pos.X - pad, pos.Y - pad)
            glow.Size = UDim2.fromOffset(math.max(size.X, 0) + pad * 2, math.max(size.Y, 0) + pad * 2)
            glowStroke.Color = col
            glowStroke.Transparency = glowTr
            glowStroke.Thickness = math.max(pad, 1)
            glow.Visible = true
            applyRadius(state.Radius)
        elseif kind == "Circle" then
            local pos = state.Position or Vector2.zero
            local r = math.max(state.Radius or 0, 0)
            glow.Position = UDim2.fromOffset(pos.X, pos.Y)
            glow.Size = UDim2.fromOffset(r * 2 + pad * 2, r * 2 + pad * 2)
            if not glowCorner then
                glowCorner = Instance.new("UICorner")
                glowCorner.CornerRadius = UDim.new(1, 0)
                glowCorner.Parent = glow
            end
            glowStroke.Color = col
            glowStroke.Transparency = glowTr
            glowStroke.Thickness = math.max(pad, 1)
            glow.Visible = true
        elseif kind == "Line" then
            local from = state.From or Vector2.zero
            local to = state.To or Vector2.zero
            local dx, dy = to.X - from.X, to.Y - from.Y
            local len = math.sqrt(dx * dx + dy * dy)
            glow.Position = UDim2.new(0, (from.X + to.X) / 2, 0, (from.Y + to.Y) / 2)
            glow.Size = UDim2.fromOffset(math.max(len, 0.1) + pad, math.max(state.Thickness or 1, 1) + pad * 2)
            glow.Rotation = math.deg(math.atan2(dy, dx))
            glow.BackgroundColor3 = col
            glow.BackgroundTransparency = glowTr
            glow.Visible = true
        end
    end

    local function apply()
        if destroyed or node == nil then return end
        local vis = state.Visible and true or false
        local col = state.Color or Color3.new(1, 1, 1)
        local tr = state.Transparency or 0

        if kind == "Square" then
            local pos = state.Position or Vector2.zero
            local size = state.Size or Vector2.zero
            node.Position = UDim2.fromOffset(pos.X, pos.Y)
            node.Size = UDim2.fromOffset(math.max(size.X, 0), math.max(size.Y, 0))
            node.Visible = vis
            if state.Filled then
                node.BackgroundColor3 = col
                node.BackgroundTransparency = tr
                stroke.Transparency = 1
            else
                node.BackgroundTransparency = 1
                stroke.Color = col
                stroke.Transparency = tr
                stroke.Thickness = math.max(state.Thickness or 1, 1)
            end
            applyRadius(state.Radius)
        elseif kind == "Line" then
            local from = state.From or Vector2.zero
            local to = state.To or Vector2.zero
            local dx, dy = to.X - from.X, to.Y - from.Y
            local len = math.sqrt(dx * dx + dy * dy)
            node.Position = UDim2.new(0, (from.X + to.X) / 2, 0, (from.Y + to.Y) / 2)
            node.Size = UDim2.fromOffset(math.max(len, 0.1), math.max(state.Thickness or 1, 1))
            node.Rotation = math.deg(math.atan2(dy, dx))
            node.BackgroundColor3 = col
            node.BackgroundTransparency = tr
            node.Visible = vis
        elseif kind == "Circle" then
            local pos = state.Position or Vector2.zero
            local r = math.max(state.Radius or 0, 0)
            node.Position = UDim2.fromOffset(pos.X, pos.Y)
            node.Size = UDim2.fromOffset(r * 2, r * 2)
            node.Visible = vis
            if state.Filled then
                node.BackgroundColor3 = col
                node.BackgroundTransparency = tr
                stroke.Transparency = 1
            else
                node.BackgroundTransparency = 1
                stroke.Color = col
                stroke.Transparency = tr
                stroke.Thickness = math.max(state.Thickness or 1, 1)
            end
        elseif kind == "Text" then
            local pos = state.Position or Vector2.zero
            local ts = math.max(tonumber(state.Size) or 14, 8)
            local text = tostring(state.Text or "")
            node.Position = UDim2.fromOffset(pos.X, pos.Y)
            node.Size = UDim2.fromOffset(800, ts * 2 + 8)
            node.Text = text
            node.TextSize = ts
            node.TextColor3 = col
            node.TextTransparency = math.clamp(tr, 0, 1)
            node.TextStrokeTransparency = state.Outline and 0 or 1
            node.TextStrokeColor3 = state.OutlineColor or Color3.new(0, 0, 0)
            node.Visible = vis and text ~= ""
        end

        local pad = math.max(tonumber(state.GlowSize) or 4, 1)
        local glowTr = state.GlowTransparency or 0.65
        applyGlow(col, glowTr, pad)
    end

    local function remove()
        if destroyed then return end
        destroyed = true
        state.Visible = false
        if glow ~= nil then
            pcall(function() glow.Visible = false end)
            pcall(function() glow:Destroy() end)
            glow = nil
        end
        if node ~= nil then
            pcall(function() node.Visible = false end)
            pcall(function() node:Destroy() end)
            node = nil
        end
        nodeCount = nodeCount - 1
        if nodeCount <= 0 and gui ~= nil then
            local old = gui
            gui = nil
            pcall(function() old:Destroy() end)
        end
    end

    local proxy = setmetatable({}, {
        __index = function(_, k)
            if k == "Remove" or k == "Destroy" or k == "Delete" then return remove end
            return state[k]
        end,
        __newindex = function(_, k, v)
            state[k] = v
            apply()
        end,
    })
    return proxy
end

--------------------------------------------------------------------------------
-- Публичный API
--------------------------------------------------------------------------------

function Draw.new(class)
    -- Текст рисуем через GUI TextLabel, фигуры — через GUI-эмулятор.
    return newGuiObject(tostring(class))
end

function Draw.getBackend()
    return backend
end

function Draw.destroy()
    if gui ~= nil then
        local old = gui
        gui = nil
        nodeCount = 0
        pcall(function() old:Destroy() end)
    end
end

return Draw

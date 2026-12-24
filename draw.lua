-- draw.lua — единый рендер для ESP/Aimbot.
-- Использует нативный Drawing, если он есть и работает; иначе прозрачно
-- подменяет его GUI-эмулятором (Frame/TextLabel/UIStroke). Так ESP работает
-- даже в экзекьюторах без Drawing или когда лимит Drawing исчерпан.

local Players = game:GetService("Players")

local Draw = {}

local native = nil
local backend = "gui"

do
    local ok, d = pcall(function() return Drawing end)
    if ok and d ~= nil then
        local okNew, test = pcall(function() return d.new("Square") end)
        if okNew and test ~= nil then
            pcall(function() test.Visible = false end)
            pcall(function() test:Remove() end)
            pcall(function() test:Destroy() end)
            pcall(function() test:Delete() end)
            native = d
            backend = "drawing"
        end
    end
end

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
    local destroyed = false
    local state = { Visible = false }

    if kind == "Square" or kind == "Circle" then
        node = Instance.new("Frame")
        node.BorderSizePixel = 0
        node.BackgroundTransparency = 1
        node.Visible = false
        if kind == "Circle" then
            node.AnchorPoint = Vector2.new(0.5, 0.5)
            local corner = Instance.new("UICorner")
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
    end

    local function remove()
        if destroyed then return end
        destroyed = true
        state.Visible = false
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
    -- Текст всегда рисуем через GUI (TextLabel): нативный Drawing Text
    -- в части экзекуторов не отображается вообще, из-за чего пропадали ники.
    if tostring(class) == "Text" then
        return newGuiObject("Text")
    end
    if backend == "drawing" and native ~= nil then
        local ok, obj = pcall(function() return native.new(class) end)
        if ok and obj ~= nil then
            return obj
        end
        -- Нативный Drawing перестал создавать объекты (лимит/ошибка) —
        -- переключаемся на GUI-эмулятор до конца сессии.
        backend = "gui"
    end
    return newGuiObject(class)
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

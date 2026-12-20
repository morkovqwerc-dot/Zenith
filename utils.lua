local Utils = {}

function Utils.make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

function Utils.corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = obj
end

function Utils.keyName(b)
    if not b or not b.key then return "KeyBind" end
    if b.isKb then return tostring(b.key):gsub("Enum.KeyCode.", "") end
    return tostring(b.key):gsub("Enum.UserInputType.", "")
end

function Utils.isBindHit(input, b)
    if not b or not b.key then return false end
    if b.isKb then return input.KeyCode == b.key end
    return input.UserInputType == b.key
end

return Utils

-- configs.lua — система конфигов: сохранение/загрузка настроек в JSON-файлы.
-- Файлы лежат в папке Zenith/configs/<имя>.json (папка экзекутора).
-- Если у экзекутора нет файловых функций, конфиги работают в памяти до перезапуска.

local HttpService = game:GetService("HttpService")

local Configs = {
    Folder = "Zenith",
    ConfigsFolder = "Zenith/configs",
    Config = nil,
    Defaults = nil,
    FS = false,
    Memory = {},
    onApply = nil,
}

local SECTIONS = { "UI", "ESP", "Aim", "Extras", "Binds" }

local function trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function sanitizeName(name)
    name = trim(name)
    name = name:gsub('[\\/:*?"<>|]', "")
    name = name:gsub("%.json$", "")
    if #name > 32 then
        name = name:sub(1, 32)
    end
    return trim(name)
end

local function deepCopy(v)
    if type(v) ~= "table" then
        return v
    end
    local out = {}
    for k, val in pairs(v) do
        out[k] = deepCopy(val)
    end
    return out
end

local function enumTypeName(enumType)
    local ok, name = pcall(function() return enumType.Name end)
    if ok and type(name) == "string" and name ~= "" then
        return name
    end
    local s = tostring(enumType)
    return s:match("([%w_]+)$") or s
end

-- Таблица Config -> таблица, безопасная для JSON (Color3 и Enum заменяются метками).
local function encode(v)
    if type(v) == "table" then
        local out = {}
        for k, val in pairs(v) do
            if type(val) ~= "function" then
                out[k] = encode(val)
            end
        end
        return out
    end
    local tv = typeof(v)
    if tv == "Color3" then
        return { __t = "Color3", r = v.R, g = v.G, b = v.B }
    elseif tv == "EnumItem" then
        return { __t = "Enum", enum = enumTypeName(v.EnumType), name = v.Name }
    end
    return v
end

-- Обратное преобразование после JSONDecode.
local function decode(v)
    if type(v) ~= "table" then
        return v
    end
    if v.__t == "Color3" then
        return Color3.new(tonumber(v.r) or 0, tonumber(v.g) or 0, tonumber(v.b) or 0)
    elseif v.__t == "Enum" then
        local ok, item = pcall(function()
            local enum = Enum[v.enum]
            if enum then
                return enum[v.name]
            end
        end)
        if ok then
            return item
        end
        return nil
    end
    local out = {}
    for k, val in pairs(v) do
        out[k] = decode(val)
    end
    return out
end

local function ensureFolders()
    if not Configs.FS then return end
    pcall(function()
        if type(makefolder) == "function" then
            makefolder(Configs.Folder)
            makefolder(Configs.ConfigsFolder)
        end
    end)
end

local function writeJSON(path, data)
    if not Configs.FS then
        return false, "fs"
    end
    local okEnc, encoded = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not okEnc or type(encoded) ~= "string" then
        return false, "encode: " .. tostring(encoded)
    end
    ensureFolders()
    local ok, err = pcall(function()
        writefile(path, encoded)
    end)
    if not ok then
        return false, tostring(err)
    end
    return true
end

local function readJSON(path)
    if not Configs.FS then
        return nil
    end
    local okIs, exists = pcall(function() return isfile(path) end)
    if not okIs or not exists then
        return nil
    end
    local okRead, content = pcall(function() return readfile(path) end)
    if not okRead or type(content) ~= "string" or content == "" then
        return nil
    end
    local okDec, raw = pcall(function() return HttpService:JSONDecode(content) end)
    if not okDec or type(raw) ~= "table" then
        return nil
    end
    return decode(raw)
end

local function buildData()
    local data = {}
    for _, sec in ipairs(SECTIONS) do
        if Configs.Config[sec] ~= nil then
            data[sec] = encode(Configs.Config[sec])
        end
    end
    data.Meta = { Version = tostring(Configs.Config.Version or "") }
    return data
end

local function mergeSection(target, source, defaults)
    if type(target) ~= "table" or type(source) ~= "table" or type(defaults) ~= "table" then
        return
    end
    for k, dv in pairs(defaults) do
        local sv = source[k]
        if sv ~= nil then
            if type(dv) == "table" and type(sv) == "table" then
                mergeSection(target[k], sv, dv)
            elseif typeof(dv) == "Color3" and typeof(sv) == "Color3" then
                target[k] = sv
            elseif type(dv) == type(sv) then
                -- числа: защита от NaN/inf из повреждённых конфигов
                if type(sv) == "number" then
                    if sv == sv and sv ~= math.huge and sv ~= -math.huge then
                        target[k] = sv
                    end
                else
                    target[k] = sv
                end
            end
        end
    end
end

local function applyBinds(data)
    local Config = Configs.Config
    local defaults = Configs.Defaults.Binds or {}
    Config.Binds = Config.Binds or {}
    for name, def in pairs(defaults) do
        local saved = data.Binds and data.Binds[name]
        if type(saved) == "table" then
            local dst = Config.Binds[name]
            if type(dst) ~= "table" then
                dst = {}
                Config.Binds[name] = dst
            end
            local isKb = saved.isKb
            if isKb == nil then
                isKb = def.isKb
            end
            isKb = isKb and true or false

            local key = saved.key
            if key ~= nil then
                local valid = false
                if typeof(key) == "EnumItem" then
                    local et = enumTypeName(key.EnumType)
                    if isKb and et == "KeyCode" then
                        valid = true
                    elseif not isKb and et == "UserInputType" then
                        valid = true
                    end
                end
                if not valid then
                    key = nil
                end
            end
            dst.key = key
            dst.isKb = isKb
        end
    end
end

-- Сброс таблицы на месте: модули могут держать ссылку на Config.Aim и т.п.,
-- поэтому при загрузке конфига нельзя подменять таблицу целиком.
local function resetTable(dst, src)
    for k in pairs(dst) do dst[k] = nil end
    for k, v in pairs(src) do dst[k] = deepCopy(v) end
end

local function applyData(data)
    local Config = Configs.Config
    -- Сначала сбрасываем каждую секцию к актуальным дефолтам текущей версии:
    -- новые функции получают значения по умолчанию, а удалённые исчезают,
    -- даже если их не было в старом сохранённом конфиге.
    for _, sec in ipairs({ "UI", "ESP", "Aim", "Extras" }) do
        if Configs.Defaults[sec] ~= nil then
            if type(Config[sec]) ~= "table" then Config[sec] = {} end
            resetTable(Config[sec], Configs.Defaults[sec])
            if type(data[sec]) == "table" then
                mergeSection(Config[sec], data[sec], Configs.Defaults[sec])
            end
        end
    end
    if type(Config.Binds) ~= "table" then Config.Binds = {} end
    resetTable(Config.Binds, Configs.Defaults.Binds or {})
    if type(data.Binds) == "table" then
        applyBinds(data)
    end
end

function Configs.init(Config)
    if type(Config) ~= "table" then return Configs end
    Configs.Config = Config
    Configs.Defaults = deepCopy(Config)
    Config.Configs = Config.Configs or {}
    if Config.Configs.AutoLoad == nil then Config.Configs.AutoLoad = true end
    if Config.Configs.AutoSave == nil then Config.Configs.AutoSave = true end
    if type(Config.Configs.Last) ~= "string" then Config.Configs.Last = "" end

    Configs.FS = type(writefile) == "function"
        and type(readfile) == "function"
        and type(isfile) == "function"
    Configs.Memory = {}
    ensureFolders()
    Configs.loadSettings()
    return Configs
end

function Configs.saveSettings()
    local c = Configs.Config and Configs.Config.Configs
    if not c then return end
    local payload = encode({
        AutoLoad = c.AutoLoad and true or false,
        AutoSave = c.AutoSave and true or false,
        Last = tostring(c.Last or ""),
    })
    writeJSON(Configs.Folder .. "/settings.json", payload)
end

function Configs.loadSettings()
    local Config = Configs.Config
    if not Config then return end
    Config.Configs = Config.Configs or {}
    local data = readJSON(Configs.Folder .. "/settings.json")
    if type(data) == "table" then
        if data.AutoLoad ~= nil then
            Config.Configs.AutoLoad = data.AutoLoad and true or false
        end
        if data.AutoSave ~= nil then
            Config.Configs.AutoSave = data.AutoSave and true or false
        end
        if type(data.Last) == "string" then
            Config.Configs.Last = data.Last
        end
    end
end

function Configs.getList()
    local names = {}
    local seen = {}
    for name in pairs(Configs.Memory) do
        if not seen[name] then
            seen[name] = true
            table.insert(names, name)
        end
    end
    if Configs.FS and type(listfiles) == "function" then
        ensureFolders()
        local ok, files = pcall(function()
            return listfiles(Configs.ConfigsFolder)
        end)
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local base = tostring(f):match("([^/\\]+)$") or tostring(f)
                local name = base:match("^(.-)%.json$")
                if name and name ~= "" and not seen[name] then
                    seen[name] = true
                    table.insert(names, name)
                end
            end
        end
    end
    table.sort(names, function(a, b)
        return a:lower() < b:lower()
    end)
    return names
end

function Configs.save(name)
    if not Configs.Config then
        return false, "Конфиг не инициализирован"
    end
    name = sanitizeName(name)
    if name == "" then
        return false, "Введи имя конфига"
    end

    local data = buildData()
    local wrote = false
    if Configs.FS then
        local ok = writeJSON(Configs.ConfigsFolder .. "/" .. name .. ".json", data)
        wrote = ok
    end
    if wrote then
        Configs.Memory[name] = nil
    else
        Configs.Memory[name] = data
    end

    Configs.Config.Configs = Configs.Config.Configs or {}
    Configs.Config.Configs.Last = name
    Configs.saveSettings()
    return true, name
end

function Configs.load(name)
    if not Configs.Config then
        return false, "Конфиг не инициализирован"
    end
    name = sanitizeName(name)
    if name == "" then
        return false, "Выбери конфиг"
    end

    local data = nil
    if Configs.Memory[name] then
        data = decode(Configs.Memory[name])
    elseif Configs.FS then
        data = readJSON(Configs.ConfigsFolder .. "/" .. name .. ".json")
    end
    if type(data) ~= "table" then
        return false, "Конфиг не найден"
    end

    local ok, err = pcall(applyData, data)
    if not ok then
        return false, "Ошибка загрузки: " .. tostring(err)
    end

    Configs.Config.Configs = Configs.Config.Configs or {}
    Configs.Config.Configs.Last = name
    Configs.saveSettings()

    if type(Configs.onApply) == "function" then
        pcall(Configs.onApply)
    end
    return true, name
end

function Configs.delete(name)
    name = sanitizeName(name)
    if name == "" then
        return false, "Выбери конфиг"
    end
    local removed = false
    if Configs.Memory[name] then
        Configs.Memory[name] = nil
        removed = true
    end
    if Configs.FS and type(delfile) == "function" then
        local path = Configs.ConfigsFolder .. "/" .. name .. ".json"
        local okIs, exists = pcall(function() return isfile(path) end)
        if okIs and exists then
            local ok = pcall(function() delfile(path) end)
            if ok then
                removed = true
            end
        end
    end
    if not removed then
        return false, "Конфиг не найден"
    end
    if Configs.Config and Configs.Config.Configs and Configs.Config.Configs.Last == name then
        Configs.Config.Configs.Last = ""
        Configs.saveSettings()
    end
    return true, name
end

function Configs.reset()
    if not Configs.Config or not Configs.Defaults then
        return false, "Конфиг не инициализирован"
    end
    local ok, err = pcall(applyData, deepCopy(Configs.Defaults))
    if not ok then
        return false, "Ошибка сброса: " .. tostring(err)
    end
    if type(Configs.onApply) == "function" then
        pcall(Configs.onApply)
    end
    return true
end

function Configs.has(name)
    name = sanitizeName(name)
    if name == "" then return false end
    if Configs.Memory[name] then return true end
    if Configs.FS then
        local okIs, exists = pcall(function()
            return isfile(Configs.ConfigsFolder .. "/" .. name .. ".json")
        end)
        return okIs and exists and true or false
    end
    return false
end

function Configs.autoLoad()
    local c = Configs.Config and Configs.Config.Configs
    if not c or not c.AutoLoad then
        return nil
    end
    local last = c.Last
    if type(last) ~= "string" or last == "" then
        return nil
    end
    if not Configs.has(last) then
        return nil
    end
    local ok, res = Configs.load(last)
    if ok then
        return res
    end
    return nil
end

function Configs.autoSave()
    local c = Configs.Config and Configs.Config.Configs
    if not c or not c.AutoSave then
        return nil
    end
    local last = c.Last
    if type(last) ~= "string" or last == "" then
        return nil
    end
    local ok, res = Configs.save(last)
    if ok then
        return res
    end
    return nil
end

return Configs

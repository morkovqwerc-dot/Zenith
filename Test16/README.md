# Test16 — Studio Executor (dev-инструмент для Roblox Studio)

Мини-«экзекутор» для **Roblox Studio**: окно-плагин, в которое вставляешь Lua-код,
нажимаешь «Запустить» — код выполняется прямо в Studio (в Edit или Play-режиме),
а `print` / `warn` / ошибки / возвращаемое значение показываются в логе.

> ⚠️ Это **не** инжектор для клиента Roblox: плагин работает только внутри Roblox Studio
> и не обходит защиту Roblox. Для релизной игры в клиенте такой «экзекутор» не нужен и не
> используется — там код запускается штатно (Script / LocalScript / RemoteEvent'ы и т.д.).

## Файлы

| Файл | Что это |
|---|---|
| `Test16Executor.lua` | Исходник плагина (один скрипт, читаемый Lua) |
| `Test16.rbxmx` | Готовый локальный плагин для Roblox Studio (собран из `.lua`) |
| `build_rbxmx.py` | Пересобирает `.rbxmx` из `.lua` (`python build_rbxmx.py`) |

## Установка

1. Открой Roblox Studio → вкладка **Plugins** → **Plugins Folder** (откроется папка
   `%LOCALAPPDATA%\Roblox\Plugins`).
2. Скопируй туда `Test16.rbxmx`.
3. Перезапусти Studio. На вкладке **Plugins** появится кнопка **Test16 Executor** —
   нажми её, откроется окно справа.

Альтернатива: в Studio нажми **Plugins → Plugins Folder**, затем перетащи `Test16.rbxmx`
в открывшуюся папку; или сохрани как локальный плагин вручную:
создай в Studio Script, вставь в него `Test16Executor.lua`, нажми ПКМ → **Save as Local Plugin**.

## Что умеет

- **▶ Запустить** — компилирует код через `loadstring` и выполняет его в контексте плагина
  (есть доступ к `game`, `workspace`, `plugin`, сервисам и т.д.).
  Код выполняется в отдельном потоке (`task.spawn`).
- **Стоп** — отменяет выполняющийся поток (`task.cancel`), если код уступает управление
  (есть `task.wait`, `:Wait()` и т.п.). Бесконечный цикл без yield всё равно подвесит Studio.
- **Очистить** — очищает лог.
- **Пример** — вставляет в редактор пример кода.
- **→ LocalScript (клиент)** — создаёт (пересоздаёт) `Test16_Client` в `StarterPlayerScripts`
  с текстом из редактора. Нажми **Play** — код выполнится на клиенте.
- **→ Script (сервер)** — то же самое, но `Test16_Server` в `ServerScriptService`.
- Последний введённый код сохраняется в настройках плагина (`plugin:SetSetting`) и
  подставляется при следующем открытии Studio.

## Примеры для лога

```lua
print("Привет из Test16!", game.PlaceId)
warn("Это предупреждение")
local ok = pcall(function() error("тестовая ошибка") end)
return { ok = ok }
```

Проверка модулей Zenith (вставь в редактор код из `config.lua` / `utils.lua` — они
выполнятся в Studio, т.к. там есть `Color3`, `Enum` и остальные глобалы Roblox):

```lua
local Config = loadstring([[
return {
    Version = "5.0",
    ESP = { Enabled = false, Box = true },
}
]])()
print("Версия:", Config.Version, "ESP:", Config.ESP.Enabled)
return Config
```

## Ограничения

- `loadstring` доступен в Studio-плагинах; в обычных серверных скриптах Roblox он выключен
  (`LoadStringEnabled`) — для продакшена он и не нужен.
- Код выполняется с правами плагина в **том DataModel, где открыт плагин** (в Play-режиме
  плагин остаётся привязан к edit-стороне). Для проверки клиентской/серверной логики
  используй кнопки вставки LocalScript / Script.
- В лог попадают `print`/`warn` из запущенного кода (дублируются в стандартный Output Studio),
  ошибки и возвращаемые значения. `print` из других скриптов в лог не попадает.

## Пересборка `.rbxmx`

```powershell
cd Test16
python build_rbxmx.py
```

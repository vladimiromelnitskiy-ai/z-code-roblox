# z-code-roblox

Roblox-проект, разрабатываемый с нуля. Исходники на Luau, синхронизация с Roblox Studio через [Rojo](https://rojo.space).

## Структура

- `src/server` — серверные скрипты → `ServerScriptService.Server`
- `src/client` — клиентские скрипты → `StarterPlayerScripts.Client`
- `src/shared` — общий код → `ReplicatedStorage.Shared`
- `default.project.json` — карта проекта Rojo
- `rokit.toml` — фиксация версий инструментов (Rojo, StyLua)

## Работа с проектом

1. Установи [Rokit](https://github.com/rojo-rbx/rokit) и выполни `rokit install` — подтянутся Rojo и StyLua.
2. `rojo serve` — запусти синхронизацию с Studio.
3. В Roblox Studio открой плагин Rojo и нажми `Connect`.

Форматирование кода: `stylua src`.

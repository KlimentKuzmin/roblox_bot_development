# Roblox: разработка через Telegram-бота

Правки к игре присылаются в Telegram-бота @Roblox_development_bot, Claude вносит их в код и коммитит сюда.

- `grow-monster/` — игра «Вырасти монстра» (Rojo-проект + готовый `GrowAMonster.rbxlx`). Как запустить: `grow-monster/README.md`.
- `bot/tg.py` — скрипт работы с ботом (Bot API, getUpdates). Токен только в переменной окружения `TG_TOKEN`, в репозиторий не попадает.

## Скрипт бота
```
TG_TOKEN=... python3 bot/tg.py poll            # новые сообщения (JSON), медиа -> media/
TG_TOKEN=... python3 bot/tg.py send CHAT TEXT  # ответить
TG_TOKEN=... python3 bot/tg.py allow CHAT      # разрешить чат
```

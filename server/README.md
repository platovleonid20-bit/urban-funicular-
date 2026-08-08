# SparkMessenger Server

Бэкенд мессенджера: **уникальные ники** (как @username в Telegram), поиск людей,
добавление контактов и **переписка в реальном времени** (WebSocket).

## Быстрый старт (локально)

```bash
cd server
npm install
npm start        # -> http://0.0.0.0:8080
```

Проверка: откройте `http://localhost:8080/api/me` — вернёт `{"error":"Not found"}` без токена, это нормально.
Данные хранятся в `server/data/` (users.json, messages.json, contacts.json).

## Как дать доступ другим людям (чтобы они могли вам писать)

Сервер должен быть доступен из интернета. Три варианта:

### 1. Бесплатно — Railway / Render (рекомендую для теста)
- [Railway](https://railway.app) или [Render](https://render.com): New Project → Deploy from GitHub
  (закиньте папку `server/` в репозиторий) → Node.js, стартовая команда `npm start`.
- Получите публичный URL вида `https://ваш-сервер.up.railway.app`.

### 2. VPS / любой сервер
```bash
cd server && npm install && npm start
```
Через systemd или pm2 (`npm i -g pm2 && pm2 start server.js --name spark`).
Пробросьте порт 8080, при желании поставьте nginx + https.

### 3. Локальная сеть (только домашний Wi-Fi)
Запустите на ПК и введите в приложении адрес `http://<IP-вашего-ПК>:8080`
(например `http://192.168.0.10:8080`). Все в одной сети смогут писать друг другу.

> ⚠️ Для телефонов в интернете нужен **https** или разрешённый cleartext.
> В приложении cleartext для разработки включён (`usesCleartextTraffic="true"`).

## API

| Метод | Путь | Описание |
|---|---|---|
| POST | `/api/register` | `{username, displayName, bio?}` → `{token, user}` (ник уникален) |
| POST | `/api/login` | `{username}` → `{token, user}` |
| GET | `/api/me` | Профиль текущего пользователя |
| POST | `/api/me` | `{displayName?, bio?}` — обновить профиль |
| GET | `/api/users/search?q=ник` | Поиск людей по нику |
| GET | `/api/contacts` | Список контактов |
| POST | `/api/contacts` | `{username}` — добавить контакт |
| GET | `/api/history?with=ник` | История переписки (последние 200) |

WebSocket: `ws://сервер:8080/?token=<token>` — сообщения, статусы «доставлено/прочитано», онлайн-статус.

## Правила ников (как в Telegram)
- Только латиница, цифры и `_` (a-z, 0-9, _), 3–24 символа.
- Уникальность проверяется регистронезависимо: `Alice` и `alice` — один ник.
- Занятый ник при регистрации → ошибка 409, приложение просит выбрать другой.

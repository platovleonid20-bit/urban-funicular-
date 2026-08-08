<div align="center">

# 💬 SparkMessenger

**Открытый мессенджер со встроенным ИИ-агентом Jarvis — для Android, Windows и iOS**

[![Platform](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white)](#-платформы)
[![Platform](https://img.shields.io/badge/Windows-0078D6?logo=windows&logoColor=white)](#-windows)
[![Platform](https://img.shields.io/badge/iOS-000000?logo=apple&logoColor=white)](#-ios)
[![Language: Kotlin](https://img.shields.io/badge/Kotlin-7F52FF?logo=kotlin&logoColor=white)](#)
[![Language: Swift](https://img.shields.io/badge/Swift-F05138?logo=swift&logoColor=white)](#)
[![Server: Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](#-лицензия)

**Мессенджер, где ассистент не болтает, а делает.** Ищет по переписке, резюмирует чаты, ставит напоминания, планирует отправку сообщений, проверяет ссылки на фишинг — и всё это офлайн, а при подключении LLM отвечает как полноценный агент.

</div>

---

## ✨ Что внутри

| 🧩 Компонент | Технология | Где |
|---|---|---|
| 📱 Android-клиент | Kotlin + Jetpack Compose | `SparkMessenger-Android/` |
| 🖥 Windows-клиент | Kotlin + Compose Desktop | `SparkMessenger-Desktop/` |
| 🍏 iOS-клиент | SwiftUI | `SparkMessenger/` |
| 🌐 Сервер | Node.js + WebSocket | `server/` |
| 🎨 Лендинг | HTML/CSS/JS (vanilla) | `website/` |
| 🤖 Промты Jarvis | Markdown | корень проекта |

### Функции мессенджера (как в Telegram)
- 🔑 **Регистрация по уникальному нику** — один ник = один человек, гарантируется сервером (case-insensitive, конфликт → понятная ошибка)
- 👥 **Поиск людей по нику** и добавление в контакты — только реальные пользователи сервера, никаких ботов
- 💬 **Переписка в реальном времени** через WebSocket, история хранится на сервере
- ✅ Статусы сообщений: отправлено / прочитано
- ⚙️ **Настройки как в Telegram**: профиль, приватность, внешний вид, уведомления
- 🎨 Премиум-дизайн: пузыри с хвостиками, тёмная тема, адаптив

### 🤖 Jarvis — ИИ-агент внутри мессенджера
Агент работает по циклу **Analyze → Plan → Act → Verify → Respond** и умеет:

| Скилл | Что делает |
|---|---|
| 🔍 `chat.search` | ищет по переписке |
| 📄 `chat.summarize` | резюмирует чат: темы, открытые вопросы |
| ✍️ `message.draft` | черновики: отказ, поздравление, деловое |
| 🌐 `translate` | офлайн-перевод RU ⇄ EN |
| ⏰ `reminder` | напоминания («завтра в 10:00», «через 2 часа») |
| 📅 `planner` | план на день / неделю / месяц |
| 😊 `sticker.suggest` | стикеры по настроению |
| 🔒 `privacy.settings` | приватность с подтверждением |
| 🧠 `memory` | долговременная память («запомни…») |
| ⏱ `schedule.message` | **отложенная отправка** сообщений |
| 🛡 `link.safety` | **анти-фишинг**: проверка ссылок |
| 🛡 `safety` | блокировка опасных запросов |
| 💡 `assistant` | знания о приложении |

Плюс **LLM-режим** (F01): когда ни один скилл не распознан, запрос уходит в любую OpenAI-совместимую модель (ключ хранится в Keychain / системном хранилище). Стриминг, история диалога.

> 🗺 Полный план из 41 функции (RAG, MCP, голос, гео-напоминания, watchOS…) — в [`Jarvis-Expansion-Prompt.md`](Jarvis-Expansion-Prompt.md).

---

## 🚀 Быстрый старт

### 1. Сервер (обязателен для переписки)
```bash
cd server
npm install        # единственная зависимость — ws
node server.js     # слушает 0.0.0.0:8080
```

Данные (ники, контакты, история) сохраняются в `server/data/` в JSON — без внешних БД.

> 💡 Для переписки между разными людьми запустите сервер на VPS или домашнем ПК с белым IP, а в приложении укажите его адрес. Для локального теста — `http://localhost:8080` (ПК) или `http://10.0.2.2:8080` (эмулятор Android).

### 2. Android 📱
Скачайте [`SparkMessenger.apk`](SparkMessenger.apk) (собран, подписан, Android 7.0+) и установите, разрешив «Неизвестные источники».

Сборка из исходников:
```bash
cd SparkMessenger-Android
./gradlew assembleRelease
```

### 3. Windows 🖥
Сборка из исходников (создаёт `SparkMessenger-Windows.zip` с `SparkMessenger.exe` и встроенной JVM 21):
```bash
cd SparkMessenger-Desktop
./gradlew createDistributable
```
Затем запустите `setup.bat` — он установит приложение и создаст ярлык на рабочем столе. Готовые сборки появятся в GitHub Releases.

### 4. iOS 🍏
Откройте `SparkMessenger/SparkMessenger.xcodeproj` в Xcode на macOS и запустите на симуляторе/устройстве.

### 5. Сайт 🎨
```bash
node website/serve.js   # → http://localhost:4567
```

---

## 🏗 Архитектура

```
                    ┌──────────────────────┐
  Android / Desktop / iOS  ──REST (ник, контакты)──►  │      Node.js server      │
        │   │   │                                       │  • уникальные ники       │
        └───┴───┴─────WebSocket (сообщения)─────────►  │  • история (JSON)        │
                                                        │  • push в реальном времени│
                    ┌──────────────────────┐            └──────────────────────┘
                    │   Jarvis-агент       │
                    │  Analyze→Plan→Act…   │──► 13 скиллов (офлайн)
                    │  + LLM-фолбэк (F01)  │──► OpenAI-совместимая модель (опц.)
                    └──────────────────────┘
```

Клиенты полностью переиспользуют логику: сетевой слой (OkHttp + WebSocket), модели, все скиллы Jarvis и UI-экраны портированы между Android и Desktop; iOS-версия — нативный SwiftUI-порт.

---

## 🛡 Проверка на прочность

Сервер прошёл нагрузочное тестирование (`server/loadtest.js`): **35 000+ HTTP-запросов, 21 800+ WS-сообщений** — 0 ошибок, ~15 000 RPS, p95 латентность 11 мс, сервер не упал.

```bash
cd server
node loadtest.js [секунды]
```

---

## 📄 Промты (как сделан Jarvis)

| Файл | Назначение |
|---|---|
| [`Jarvis-Agent-Prompt.md`](Jarvis-Agent-Prompt.md) | мастер-промт агента со скиллами |
| [`Jarvis-Prompt-Guide.md`](Jarvis-Prompt-Guide.md) | инструкция: как создавать такие промты |
| [`Jarvis-Master-Prompt.md`](Jarvis-Master-Prompt.md) | финальный мастер-промт (8 блоков, 10 скиллов) |
| [`Jarvis-Expansion-Prompt.md`](Jarvis-Expansion-Prompt.md) | каталог расширений: 41 функция, приоритеты P0–P2 |

---

## 🗺 Roadmap

- [x] **Этап 1 — Фундамент**: LLM (F01), память (F02), отложенная отправка (F11), анти-фишинг (F27), экран скиллов (F33)
- [ ] **Этап 2 — Поиск и знания**: семантический поиск/RAG (F16), утренний дайджест (F18), MCP-клиент (F05)
- [ ] **Этап 3 — Голос**: STT/TTS (F13/F14)
- [ ] **Этап 4 — Продуктивность**: задачи (F20), гео-напоминания (F21)
- [ ] **Этап 5 — Платформа**: iCloud-синхронизация (F41), watchOS (F39)

---

## 📜 Лицензия

MIT © SparkMessenger. Используйте, форкайте, дорабатывайте — подробности в [LICENSE](LICENSE).

<div align="center">

**Сделано с 💜 и встроенным агентом, который делает, а не болтает.**

</div>

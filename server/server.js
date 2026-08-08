// SparkMessenger server
// Реальный бэкенд мессенджера: уникальные ники (@username), поиск людей,
// контакты и переписка в реальном времени (WebSocket) с историей сообщений.
//
// Запуск:        node server.js            (порт из env PORT, по умолчанию 8080)
// Установка:     npm install               (единственная зависимость — ws)
//
// REST API:
//   POST /api/register   {username, displayName, bio?}            -> {token, user}
//   POST /api/login      {username}                               -> {token, user}
//   GET  /api/me                                                  -> {user}
//   POST /api/me         {displayName?, bio?}                     -> {user}
//   GET  /api/users/search?q=ник                                   -> {users[]}
//   GET  /api/contacts                                            -> {users[]}
//   POST /api/contacts   {username}                               -> {user}
//   GET  /api/history?with=ник                                    -> {messages[]}
//
// WebSocket (?token=...):
//   -> {type:"msg", to, text}
//   <- {type:"msg", id, from, to, text, ts}   (получателю)
//   <- {type:"ack", id, ts, status}           (отправителю)
//   -> {type:"read", from}
//   <- {type:"read", by}
//   <- {type:"presence", username, online}

import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { WebSocketServer } from 'ws';

const PORT = process.env.PORT || 8080;
const DATA_DIR = path.join(import.meta.dirname, 'data');
const USERS_FILE = path.join(DATA_DIR, 'users.json');
const MSGS_FILE = path.join(DATA_DIR, 'messages.json');
const CONTACTS_FILE = path.join(DATA_DIR, 'contacts.json');

// ---------- хранилище (JSON-файлы, без БД) ----------
function load(file, fallback) {
  try { return JSON.parse(fs.readFileSync(file, 'utf8')); }
  catch { return fallback; }
}
function save(file, data) {
  fs.mkdirSync(DATA_DIR, { recursive: true });
  fs.writeFileSync(file, JSON.stringify(data, null, 2));
}
// Debounce-сохранение: массовые записи (каждое сообщение) не должны
// блокировать event loop синхронным writeFileSync на каждое событие.
// Файл реально пишется не чаще раза в 300 мс, в конце процесса — flush.
const saveTimers = new Map();
const pendingSaves = new Map();
function saveSoon(file, data, pretty = false) {
  pendingSaves.set(file, { data, pretty });
  if (saveTimers.has(file)) return;
  saveTimers.set(file, setTimeout(() => {
    saveTimers.delete(file);
    const p = pendingSaves.get(file);
    pendingSaves.delete(file);
    if (!p) return;
    try {
      fs.mkdirSync(DATA_DIR, { recursive: true });
      fs.writeFileSync(file, JSON.stringify(p.data, null, p.pretty ? 2 : 0));
    } catch (e) { console.error('save failed:', file, e.message); }
  }, 300));
}
function flushSaves() {
  for (const [file, timer] of saveTimers) { clearTimeout(timer); saveTimers.delete(file); }
  for (const [file, p] of pendingSaves) {
    pendingSaves.delete(file);
    try {
      fs.mkdirSync(DATA_DIR, { recursive: true });
      fs.writeFileSync(file, JSON.stringify(p.data, null, p.pretty ? 2 : 0));
    } catch (e) { console.error('save failed:', file, e.message); }
  }
}
let users = load(USERS_FILE, []);        // [{username, displayName, bio, token, createdAt, lastSeen}]
let messages = load(MSGS_FILE, []);      // [{id, from, to, text, ts, status}]
let contacts = load(CONTACTS_FILE, {});  // {username: [usernames]}

const online = new Map();                // username -> ws

const USERNAME_RE = /^[a-z0-9_]{3,24}$/;
const norm = (s) => String(s || '').trim().toLowerCase();

function publicUser(u) {
  return {
    username: u.username,
    displayName: u.displayName,
    bio: u.bio || '',
    online: online.has(u.username),
    lastSeen: u.lastSeen || 0
  };
}
const findUser = (n) => users.find(u => u.username === norm(n));

function auth(req) {
  const h = req.headers.authorization || '';
  const token = h.startsWith('Bearer ') ? h.slice(7) : null;
  return token ? users.find(u => u.token === token) : null;
}

function json(res, code, obj) {
  res.writeHead(code, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify(obj));
}
function body(req) {
  return new Promise((resolve) => {
    let d = '';
    req.on('data', c => { d += c; });
    req.on('end', () => { try { resolve(JSON.parse(d || '{}')); } catch { resolve({}); } });
  });
}

// ---------- REST ----------
const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  const p = url.pathname;
  try {
    if (req.method === 'POST' && p === '/api/register') {
      const b = await body(req);
      const username = norm(b.username);
      const displayName = String(b.displayName || '').trim().slice(0, 40);
      if (!USERNAME_RE.test(username))
        return json(res, 400, { error: 'Ник: 3–24 символа, только латиница, цифры и _' });
      if (!displayName) return json(res, 400, { error: 'Укажите имя' });
      if (findUser(username))
        return json(res, 409, { error: 'Этот ник уже занят. Придумайте другой.' });
      const u = {
        username,
        displayName,
        bio: String(b.bio || '').trim().slice(0, 70),
        token: crypto.randomUUID(),
        createdAt: Date.now(),
        lastSeen: 0
      };
      users.push(u); save(USERS_FILE, users);
      return json(res, 200, { token: u.token, user: publicUser(u) });
    }

    if (req.method === 'POST' && p === '/api/login') {
      const b = await body(req);
      const u = findUser(b.username);
      if (!u) return json(res, 404, { error: 'Пользователь с таким ником не найден' });
      return json(res, 200, { token: u.token, user: publicUser(u) });
    }

    if (req.method === 'GET' && p === '/api/me') {
      const u = auth(req); if (!u) return json(res, 401, { error: 'Нет доступа' });
      return json(res, 200, { user: publicUser(u) });
    }

    if (req.method === 'POST' && p === '/api/me') {
      const u = auth(req); if (!u) return json(res, 401, { error: 'Нет доступа' });
      const b = await body(req);
      if (b.displayName !== undefined) {
        const name = String(b.displayName).trim().slice(0, 40);
        if (name) u.displayName = name;
      }
      if (b.bio !== undefined) u.bio = String(b.bio).trim().slice(0, 70);
      save(USERS_FILE, users);
      return json(res, 200, { user: publicUser(u) });
    }

    if (req.method === 'GET' && p === '/api/users/search') {
      const u = auth(req); if (!u) return json(res, 401, { error: 'Нет доступа' });
      const q = norm(url.searchParams.get('q'));
      const hits = users
        .filter(x => x.username !== u.username && x.username.startsWith(q))
        .slice(0, 10)
        .map(publicUser);
      return json(res, 200, { users: hits });
    }

    if (req.method === 'GET' && p === '/api/contacts') {
      const u = auth(req); if (!u) return json(res, 401, { error: 'Нет доступа' });
      const list = (contacts[u.username] || []).map(findUser).filter(Boolean).map(publicUser);
      return json(res, 200, { users: list });
    }

    if (req.method === 'POST' && p === '/api/contacts') {
      const u = auth(req); if (!u) return json(res, 401, { error: 'Нет доступа' });
      const b = await body(req);
      const target = findUser(b.username);
      if (!target) return json(res, 404, { error: 'Пользователь не найден' });
      if (target.username === u.username) return json(res, 400, { error: 'Это вы сами' });
      const mine = contacts[u.username] || [];
      if (!mine.includes(target.username)) {
        mine.push(target.username);
        contacts[u.username] = mine;
        saveSoon(CONTACTS_FILE, contacts);
      }
      return json(res, 200, { user: publicUser(target) });
    }

    if (req.method === 'GET' && p === '/api/history') {
      const u = auth(req); if (!u) return json(res, 401, { error: 'Нет доступа' });
      const peer = norm(url.searchParams.get('with'));
      const list = messages
        .filter(m => (m.from === u.username && m.to === peer) || (m.from === peer && m.to === u.username))
        .slice(-200);
      return json(res, 200, { messages: list });
    }

    json(res, 404, { error: 'Not found' });
  } catch (e) {
    json(res, 500, { error: 'Server error' });
  }
});

// ---------- WebSocket (реальное время) ----------
const wss = new WebSocketServer({ server });

wss.on('connection', (ws, req) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  const user = users.find(u => u.token === url.searchParams.get('token'));
  if (!user) { ws.close(4001, 'unauthorized'); return; }

  online.set(user.username, ws);
  user.lastSeen = Date.now();
  broadcast({ type: 'presence', username: user.username, online: true });

  ws.on('message', (raw) => {
    let m;
    try { m = JSON.parse(raw); } catch { return; }

    if (m.type === 'msg') {
      const to = norm(m.to);
      const text = String(m.text || '').trim().slice(0, 4000);
      if (!to || !text) return;
      const target = findUser(to);
      if (!target) { ws.send(JSON.stringify({ type: 'error', message: 'Получатель не найден' })); return; }

      const id = crypto.randomUUID();
      const ts = Date.now();
      const rec = { id, from: user.username, to: target.username, text, ts, status: 'delivered' };
      messages.push(rec);

      const peerWs = online.get(target.username);
      if (peerWs && peerWs.readyState === 1) {
        peerWs.send(JSON.stringify({ type: 'msg', id, from: user.username, to: target.username, text, ts }));
        rec.status = 'read';
      }
      saveSoon(MSGS_FILE, messages);
      ws.send(JSON.stringify({ type: 'ack', id, ts, status: rec.status }));
    }

    if (m.type === 'read') {
      const peer = norm(m.from);
      messages.forEach(x => { if (x.to === user.username && x.from === peer && x.status !== 'read') x.status = 'read'; });
      saveSoon(MSGS_FILE, messages);
      const peerWs = online.get(peer);
      if (peerWs && peerWs.readyState === 1) peerWs.send(JSON.stringify({ type: 'read', by: user.username }));
    }
  });

  ws.on('close', () => {
    online.delete(user.username);
    user.lastSeen = Date.now();
    broadcast({ type: 'presence', username: user.username, online: false });
  });

  ws.send(JSON.stringify({ type: 'ready' }));
});

function broadcast(obj) {
  const s = JSON.stringify(obj);
  for (const w of online.values()) if (w.readyState === 1) w.send(s);
}

server.listen(PORT, () => {
  console.log(`SparkMessenger server: http://0.0.0.0:${PORT}`);
  console.log(`Данные: ${DATA_DIR}`);
});

process.on('SIGINT', () => { flushSaves(); process.exit(0); });
process.on('SIGTERM', () => { flushSaves(); process.exit(0); });
process.on('exit', flushSaves);

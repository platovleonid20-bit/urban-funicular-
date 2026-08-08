// SparkMessenger — нагрузочный тест (stress test) сервера.
// Запускает server.js на отдельном порту, гоняет HTTP- и WebSocket-шторм,
// замеряет стабильность (RPS, ошибки, латентность, health-чеки) и убивает сервер.
// Запуск: node loadtest.js [секунды_фазы_шторма]
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import WebSocket from 'ws';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = 8099;
const BASE = `http://127.0.0.1:${PORT}`;
const WS_URL = `ws://127.0.0.1:${PORT}`;
const DATA_DIR = path.join(__dirname, 'data');

// ---------- параметры нагрузки ----------
const STORM_SECONDS = Math.max(4, parseInt(process.argv[2] || '8', 10));
const HTTP_CLIENTS = 120;            // параллельных HTTP-клиентов
const HTTP_PER_CLIENT = 40;          // запросов на клиента
const WS_CONNECTIONS = 80;           // параллельных WebSocket
const WS_MSGS_PER_CONN = 25;         // сообщений на соединение
const HEALTH_INTERVAL = 500;         // мс между health-чеками

// ---------- утилиты ----------
const sleep = (ms) => new Promise(r => setTimeout(r, ms));
let serverOut = '';
let serverErr = '';

async function fetchWithTimeout(url, opts = {}, ms = 4000) {
  const res = await fetch(url, { ...opts, signal: AbortSignal.timeout(ms) });
  return res;
}

// ---------- фаза 0: старт сервера ----------
const child = spawn('node', ['server.js'], {
  cwd: __dirname,
  env: { ...process.env, PORT: String(PORT) },
  stdio: ['ignore', 'pipe', 'pipe']
});
child.stdout.on('data', d => { serverOut += d.toString(); });
child.stderr.on('data', d => { serverErr += d.toString(); });

async function waitServer(timeoutMs = 15000) {
  const t0 = Date.now();
  while (Date.now() - t0 < timeoutMs) {
    try {
      const r = await fetchWithTimeout(`${BASE}/api/me`, {}, 800);
      if (r.status === 401) return true;
    } catch { /* не готов */ }
    await sleep(200);
  }
  return false;
}

// ---------- метрики ----------
const metrics = {
  http: { total: 0, ok: 0, err: 0, timeouts: 0, lat: [] },
  ws: { connOk: 0, connFail: 0, sent: 0, acked: 0, failed: 0, lat: [] },
  health: { ok: 0, fail: 0 }
};
const pct = (arr, p) => {
  if (!arr.length) return 0;
  const s = [...arr].sort((a, b) => a - b);
  return s[Math.min(s.length - 1, Math.floor(s.length * p))];
};
const fmt = (ms) => ms >= 1000 ? (ms / 1000).toFixed(2) + 's' : Math.round(ms) + 'ms';

// ---------- фаза 1: регистрация пула юзеров ----------
async function createUsers(n) {
  const users = [];
  const step = 15;
  for (let i = 0; i < n; i += step) {
    const batch = [];
    for (let j = i; j < Math.min(n, i + step); j++) {
      const username = `stress_${Date.now().toString(36)}_${j}`;
      batch.push(
        fetchWithTimeout(`${BASE}/api/register`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ username, displayName: `Стресс ${j}` })
        }).then(async r => {
          metrics.http.total++;
          if (r.status === 200) {
            metrics.http.ok++;
            const d = await r.json();
            return { username, token: d.token };
          }
          metrics.http.err++;
          return null;
        }).catch(() => { metrics.http.timeouts++; return null; })
      );
    }
    const res = await Promise.all(batch);
    users.push(...res.filter(Boolean));
  }
  return users;
}

// ---------- фаза 2: HTTP-шторм ----------
async function httpStorm(users) {
  const tokens = users.map(u => u.token);
  const jobs = [];
  const paths = [
    (t, i) => [`${BASE}/api/me`, { headers: { Authorization: `Bearer ${t}` } }],
    (t, i) => [`${BASE}/api/users/search?q=stress`, { headers: { Authorization: `Bearer ${t}` } }],
    (t, i) => [`${BASE}/api/contacts`, { headers: { Authorization: `Bearer ${t}` } }],
    (t, i) => [`${BASE}/api/history?with=${users[(i + 3) % users.length].username}`, { headers: { Authorization: `Bearer ${t}` } }],
    (t, i) => [`${BASE}/api/register`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username: `flood_${t.slice(0, 6)}_${i}`, displayName: 'Флуд' })
    }]
  ];
  for (let c = 0; c < HTTP_CLIENTS; c++) {
    const t = tokens[c % tokens.length];
    for (let i = 0; i < HTTP_PER_CLIENT; i++) {
      const [url, opts] = paths[(c + i) % paths.length](t, i);
      jobs.push(
        fetchWithTimeout(url, opts)
          .then(r => {
            metrics.http.total++;
            // 200, 400, 401, 409 — ожидаемые; 5xx/таймаут — плохо
            if (r.status < 500) metrics.http.ok++;
            else metrics.http.err++;
          })
          .catch(() => { metrics.http.timeouts++; metrics.http.total++; })
      );
    }
  }
  const t0 = Date.now();
  await Promise.all(jobs);
  metrics.http.durMs = Date.now() - t0;
}

// ---------- фаза 3: WebSocket-шторм ----------
async function wsStorm(users) {
  const peers = users.map(u => u.username);
  const jobs = [];
  const t0 = Date.now();
  for (let c = 0; c < WS_CONNECTIONS; c++) {
    const u = users[c % users.length];
    const ws = new WebSocket(`${WS_URL}?token=${u.token}`);
    jobs.push(new Promise((resolve) => {
      const state = { connected: false, sent: 0, acked: 0, failed: 0, ready: false };
      const timer = setTimeout(() => { try { ws.terminate(); } catch {} resolve(state); }, 30000);
      ws.on('open', () => {
        state.connected = true;
        metrics.ws.connOk++;
        state.ready = true;
        pump();
      });
      ws.on('message', (raw) => {
        try {
          const m = JSON.parse(raw);
          if (m.type === 'ack') {
            state.acked++;
            metrics.ws.acked++;
            metrics.ws.lat.push(Date.now() - state.lastSent);
          }
          if (m.type === 'ready' && !state.ready) { state.ready = true; pump(); }
        } catch { /* ignore */ }
      });
      ws.on('close', (code) => {
        if (!state.connected) { metrics.ws.connFail++; }
        clearTimeout(timer);
        resolve(state);
      });
      ws.on('error', () => {
        if (!state.connected) metrics.ws.connFail++;
      });
      function pump() {
        if (!state.ready) return;
        if (state.sent >= WS_MSGS_PER_CONN) {
          setTimeout(() => { try { ws.close(); } catch {} }, 200);
          return;
        }
        const peer = peers[(c + state.sent + 1) % peers.length];
        state.lastSent = Date.now();
        state.sent++;
        metrics.ws.sent++;
        try { ws.send(JSON.stringify({ type: 'msg', to: peer, text: `stress ${c}-${state.sent}` })); } catch { state.failed++; }
        setTimeout(pump, 5 + Math.random() * 15);
      }
      // если не открылся за 8с — считаем фейлом
      setTimeout(() => { if (!state.connected && state.sent === 0) { try { ws.terminate(); } catch {} } }, 8000);
    }));
  }
  await Promise.all(jobs);
  metrics.ws.durMs = Date.now() - t0;
}

// ---------- фаза 4: смешанный пик ----------
async function mixedPeak(users, seconds) {
  const t0 = Date.now();
  const tokens = users.map(u => u.token);
  const conns = [];
  for (let c = 0; c < 25; c++) {
    const u = users[c % users.length];
    const ws = new WebSocket(`${WS_URL}?token=${u.token}`);
    const st = { ready: false, n: 0 };
    ws.on('message', (raw) => {
      try { const m = JSON.parse(raw); if (m.type === 'ready') { st.ready = true; pump(); } } catch {}
    });
    ws.on('open', () => {});
    function pump() {
      if (!st.ready || Date.now() - t0 > seconds * 1000) return;
      const peer = users[(c + st.n + 2) % users.length].username;
      st.n++;
      metrics.ws.sent++;
      try { ws.send(JSON.stringify({ type: 'msg', to: peer, text: 'пик ' + st.n })); } catch {}
      setTimeout(pump, 5 + Math.random() * 10);
    }
    conns.push(ws);
  }
  // параллельно HTTP-цикл
  const httpLoop = (async () => {
    while (Date.now() - t0 < seconds * 1000) {
      const t = tokens[Math.floor(Math.random() * tokens.length)];
      const kind = Math.floor(Math.random() * 4);
      const urls = [
        `${BASE}/api/me`,
        `${BASE}/api/users/search?q=stress`,
        `${BASE}/api/contacts`,
        `${BASE}/api/history?with=${users[0].username}`
      ];
      try {
        const r = await fetchWithTimeout(urls[kind], { headers: { Authorization: `Bearer ${t}` } }, 3000);
        metrics.http.total++;
        if (r.status < 500) metrics.http.ok++; else metrics.http.err++;
      } catch { metrics.http.timeouts++; metrics.http.total++; }
    }
  })();
  await Promise.all([httpLoop, sleep(seconds * 1000 + 500)]);
  conns.forEach(c => { try { c.terminate(); } catch {} });
}

// ---------- health-чеки в фоне ----------
async function healthLoop(ms) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    try {
      const r = await fetchWithTimeout(`${BASE}/api/me`, {}, 1500);
      if (r.status === 401) metrics.health.ok++; else metrics.health.fail++;
    } catch { metrics.health.fail++; }
    await sleep(HEALTH_INTERVAL);
  }
}

// ---------- main ----------
async function main() {
  console.log('== SparkMessenger stress test ==');
  console.log(`Параметры: HTTP ${HTTP_CLIENTS}×${HTTP_PER_CLIENT} | WS ${WS_CONNECTIONS}×${WS_MSGS_PER_CONN} | пик ${STORM_SECONDS}s`);
  console.log('Стартую сервер на порту ' + PORT + '...');

  const up = await waitServer();
  if (!up) {
    console.log('СЕРВЕР НЕ ПОДНЯЛСЯ. stderr:');
    console.log(serverErr.slice(-2000));
    child.kill('SIGKILL');
    process.exit(1);
  }
  console.log('Сервер готов. Регистрирую пул юзеров...');

  const users = await createUsers(60);
  console.log(`Пул: ${users.length} юзеров.`);

  const healthP = healthLoop((STORM_SECONDS + 6) * 1000);

  console.log(`HTTP-шторм (${HTTP_CLIENTS} клиентов × ${HTTP_PER_CLIENT} запросов)...`);
  const t1 = Date.now();
  await httpStorm(users);
  console.log(`  готово за ${fmt(Date.now() - t1)}`);

  console.log(`WebSocket-шторм (${WS_CONNECTIONS} соединений × ${WS_MSGS_PER_CONN} сообщений)...`);
  const t2 = Date.now();
  await wsStorm(users);
  console.log(`  готово за ${fmt(Date.now() - t2)}`);

  console.log(`Смешанный пик (${STORM_SECONDS}s)...`);
  await mixedPeak(users, STORM_SECONDS);
  console.log('  готово.');

  await sleep(500);
  await healthP;

  // финальная проверка живости
  let alive = false;
  try {
    const r = await fetchWithTimeout(`${BASE}/api/me`, {}, 2000);
    alive = r.status === 401;
  } catch {}
  const aliveAfter = alive ? 'ДА' : 'НЕТ (сервер упал!)';

  console.log('\n================= ОТЧЁТ =================');
  console.log(`Сервер жив после нагрузки: ${aliveAfter}`);
  console.log(`Health-чеки: ${metrics.health.ok} ок / ${metrics.health.fail} провалов`);
  console.log(`--- HTTP ---`);
  const ht = metrics.http;
  console.log(`Запросов: ${ht.total} | успешных: ${ht.ok} | ошибок(5xx/упал): ${ht.err} | таймаутов: ${ht.timeouts}`);
  if (ht.durMs) console.log(`Время: ${fmt(ht.durMs)} | RPS: ${Math.round(ht.total / (ht.durMs / 1000))}`);
  console.log(`--- WebSocket ---`);
  const ws = metrics.ws;
  console.log(`Соединений: ${ws.connOk} ок / ${ws.connFail} фейлов`);
  console.log(`Сообщений отправлено: ${ws.sent} | подтверждено (ack): ${ws.acked} | потеряно: ${ws.sent - ws.acked}`);
  console.log(`Латентность доставки: avg ${fmt(ws.lat.reduce((a, b) => a + b, 0) / Math.max(1, ws.lat.length))} | p95 ${fmt(pct(ws.lat, 0.95))}`);
  if (serverErr.trim()) console.log('--- stderr сервера ---\n' + serverErr.slice(-1500));
  console.log('=========================================');

  // уборка: убить сервер, стереть тестовые данные
  child.kill('SIGKILL');
  try { fs.rmSync(DATA_DIR, { recursive: true, force: true }); } catch {}
  console.log('Тестовые данные удалены. Сервер остановлен.');

  process.exit(alive ? 0 : 2);
}

main().catch(e => {
  console.error('Критическая ошибка теста:', e.message);
  try { child.kill('SIGKILL'); } catch {}
  try { fs.rmSync(DATA_DIR, { recursive: true, force: true }); } catch {}
  process.exit(3);
});

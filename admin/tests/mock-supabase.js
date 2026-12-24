/* RIDEON · admin/tests/mock-supabase.js
 * Local mock of the Supabase endpoints used by the admin panel, plus a static
 * server for admin/. Used by the E2E test only — never part of production.
 *
 *   node admin/tests/mock-supabase.js [port]   → serves admin/ + mock API
 */
'use strict';

const http = require('http');
const fs = require('fs');
const path = require('path');

const ADMIN_DIR = path.join(__dirname, '..');

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.svg': 'image/svg+xml'
};

function freshDb() {
  return {
    staff: [
      { id: '11111111-1111-4111-8111-111111111111', email: 'admin@rideon.test', password: 'admin-pass-123', token: 'tok-admin', role: 'admin', name: 'Алексей Админ', username: 'alex_admin' },
      { id: '22222222-2222-4222-8222-222222222222', email: 'mod@rideon.test', password: 'mod-pass-123', token: 'tok-mod', role: 'moderator', name: 'Мария Модератор', username: 'mary_mod' }
    ],
    plainUser: { id: '33333333-3333-4333-8333-333333333333', email: 'user@rideon.test', password: 'user-pass-123', token: 'tok-user' },
    stats: {
      riders: 42, blocked: 1, staff: 2, posts: 3, comments: 2, trips: 128, clubs: 3, places: 4,
      meets: 5, routes: 7, quests: 9, bikes: 31, messages: 87, voice_rooms: 2, help_open: 1,
      reports_pending: 1, reports_total: 3
    },
    reports: [
      {
        id: 'r-1', reporter_id: '33333333-3333-4333-8333-333333333333', reporter_name: 'Иван Райдер',
        target_type: 'post', target_id: 'aaaaaaaa-0000-4000-8000-000000000001',
        reason: 'Спам', comment: 'Реклама в комментариях', status: 'pending',
        created_at: '2026-12-20T09:15:00Z', reviewed_at: null,
        target_preview: 'Продаю гаражные ключи, звоните', target_author: 'Олег Спамер'
      },
      {
        id: 'r-2', reporter_id: '33333333-3333-4333-8333-333333333333', reporter_name: 'Иван Райдер',
        target_type: 'comment', target_id: 'bbbbbbbb-0000-4000-8000-000000000002',
        reason: 'Оскорбление', comment: '', status: 'reviewing',
        created_at: '2026-12-19T18:40:00Z', reviewed_at: null,
        target_preview: 'Ты вообще не шаришь', target_author: 'Пётр Грубый'
      },
      {
        id: 'r-3', reporter_id: '33333333-3333-4333-8333-333333333333', reporter_name: 'Иван Райдер',
        target_type: 'rider', target_id: 'dddddddd-0000-4000-8000-000000000004',
        reason: 'Мошенничество', comment: 'Просил перевести деньги', status: 'actioned',
        created_at: '2026-12-18T11:00:00Z', reviewed_at: '2026-12-18T12:30:00Z',
        target_preview: 'Олег Спамер · @oleg_spam', target_author: 'Олег Спамер'
      }
    ],
    users: [
      { user_id: '11111111-1111-4111-8111-111111111111', email: 'admin@rideon.test', username: 'alex_admin', name: 'Алексей Админ', city: 'Москва', bike: 'Yamaha MT-09', xp: 540, is_blocked: false, blocked_reason: '', blocked_at: null, is_demo: false, role: 'admin', posts_count: 2, created_at: '2026-10-01T10:00:00Z' },
      { user_id: '33333333-3333-4333-8333-333333333333', email: 'user@rideon.test', username: 'ivan_rider', name: 'Иван Райдер', city: 'Санкт-Петербург', bike: 'Honda CB650R', xp: 120, is_blocked: false, blocked_reason: '', blocked_at: null, is_demo: false, role: null, posts_count: 1, created_at: '2026-11-12T14:20:00Z' },
      { user_id: 'dddddddd-0000-4000-8000-000000000004', email: 'oleg@rideon.test', username: 'oleg_spam', name: 'Олег Спамер', city: 'Казань', bike: '', xp: 15, is_blocked: true, blocked_reason: 'Спам и реклама', blocked_at: '2026-12-18T12:00:00Z', is_demo: true, role: null, posts_count: 4, created_at: '2026-11-30T08:05:00Z' }
    ],
    posts: [
      { id: 'aaaaaaaa-0000-4000-8000-000000000001', author_id: 'dddddddd-0000-4000-8000-000000000004', author_name: 'Олег Спамер', author_username: 'oleg_spam', text: 'Продаю гаражные ключи, звоните', visibility: 'public', place_name: 'Казань', media_url: null, likes_count: 0, comments_count: 0, created_at: '2026-12-20T08:00:00Z' },
      { id: 'aaaaaaaa-0000-4000-8000-000000000002', author_id: '33333333-3333-4333-8333-333333333333', author_name: 'Иван Райдер', author_username: 'ivan_rider', text: 'Рассвет над Волгой и пустая трасса — идеальное утро.', visibility: 'public', place_name: 'Волгоград', media_url: null, likes_count: 12, comments_count: 2, created_at: '2026-12-19T06:30:00Z' },
      { id: 'aaaaaaaa-0000-4000-8000-000000000003', author_id: '11111111-1111-4111-8111-111111111111', author_name: 'Алексей Админ', author_username: 'alex_admin', text: 'Проверка XSS: <img src=x onerror="window.__xss=1"> <script>window.__xss=2</script>', visibility: 'followers', place_name: '', media_url: null, likes_count: 3, comments_count: 0, created_at: '2026-12-17T15:10:00Z' }
    ],
    comments: [
      { id: 'bbbbbbbb-0000-4000-8000-000000000002', post_id: 'aaaaaaaa-0000-4000-8000-000000000002', author_id: 'dddddddd-0000-4000-8000-000000000004', author_name: 'Олег Спамер', text: 'Ты вообще не шаришь', post_preview: 'Рассвет над Волгой и пустая трасса — идеальное утро.', created_at: '2026-12-19T18:00:00Z' },
      { id: 'bbbbbbbb-0000-4000-8000-000000000003', post_id: 'aaaaaaaa-0000-4000-8000-000000000002', author_id: '11111111-1111-4111-8111-111111111111', author_name: 'Алексей Админ', text: 'Отличный кадр!', post_preview: 'Рассвет над Волгой и пустая трасса — идеальное утро.', created_at: '2026-12-19T09:00:00Z' }
    ],
    clubs: [
      { id: 'cccccccc-0000-4000-8000-000000000001', name: 'Ночные Волки Севера', city: 'Мурманск', description: 'Катаемся по Кольскому полуострову.', owner_name: 'Алексей Админ', members_count: 18, created_at: '2026-10-10T12:00:00Z' },
      { id: 'cccccccc-0000-4000-8000-000000000002', name: 'Moto Family', city: 'Москва', description: '', owner_name: 'Мария Модератор', members_count: 54, created_at: '2026-11-02T16:45:00Z' }
    ],
    places: [
      { id: 'eeeeeeee-0000-4000-8000-000000000001', name: 'Смотровая на Воробьёвых', category: 'other', address: 'Москва, Воробьёвы горы', description: 'Лучший вид на город ночью.', author_name: 'Иван Райдер', created_at: '2026-11-20T20:00:00Z' }
    ],
    help: [
      { id: 'ffffffff-0000-4000-8000-000000000001', title: 'Пробил колесо на трассе', description: 'Нужен ремонт или эвакуатор.', category: 'breakdown', place_name: 'М-4, 240 км', status: 'open', author_name: 'Иван Райдер', created_at: '2026-12-20T07:40:00Z' }
    ],
    rooms: [
      { id: '99999999-0000-4000-8000-000000000001', title: 'Пятничный эфир', topic: 'Обсуждаем зимнее хранение', is_live: true, host_name: 'Алексей Админ', created_at: '2026-12-19T19:00:00Z' }
    ],
    audit: [
      { id: 'a-1', actor_id: '22222222-2222-4222-8222-222222222222', actor_name: 'Мария Модератор', action: 'report_actioned', target_type: 'rider', target_id: 'dddddddd-0000-4000-8000-000000000004', details: 'rider:dddddddd-0000-4000-8000-000000000004 · Мошенничество', created_at: '2026-12-18T12:30:00Z' }
    ]
  };
}

function sendJson(res, status, data) {
  const body = data === undefined ? '' : JSON.stringify(data);
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Content-Length': Buffer.byteLength(body) });
  res.end(body);
}

function readJson(req) {
  return new Promise((resolve) => {
    let raw = '';
    req.on('data', (c) => { raw += c; });
    req.on('end', () => {
      try { resolve(raw ? JSON.parse(raw) : {}); } catch (e) { resolve({}); }
    });
  });
}

function startMock(port) {
  const calls = [];
  let db = freshDb();
  const tokens = new Map(); // access_token -> { user, staffRole }
  function registerTokens() {
    tokens.clear();
    db.staff.forEach((s) => tokens.set(s.token, { id: s.id, email: s.email, staffRole: s.role }));
    tokens.set(db.plainUser.token, { id: db.plainUser.id, email: db.plainUser.email, staffRole: null });
  }
  registerTokens();

  function authUser(req) {
    const h = req.headers.authorization || '';
    const m = /^Bearer\s+(.+)$/i.exec(h);
    if (!m) return null;
    return tokens.get(m[1]) || null;
  }
  function isStaff(u) { return !!(u && u.staffRole); }
  function isAdmin(u) { return !!(u && u.staffRole === 'admin'); }
  function err(res, status, code, message) {
    sendJson(res, status, { code: code, message: message, details: null, hint: null });
  }
  function logAudit(user, action, targetType, targetId, details) {
    const st = db.staff.find((s) => s.id === user.id);
    db.audit.unshift({
      id: 'a-' + (db.audit.length + 1) + '-' + Date.now(), actor_id: user.id,
      actor_name: st ? st.name : 'staff', action, target_type: targetType, target_id: targetId,
      details: details || '', created_at: new Date().toISOString()
    });
  }

  const server = http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://127.0.0.1');
    const pathname = url.pathname;

    // ---- test control ----
    if (pathname === '/__calls') { sendJson(res, 200, calls); return; }
    if (pathname === '/__state') {
      sendJson(res, 200, { reports: db.reports, users: db.users, posts: db.posts, comments: db.comments, clubs: db.clubs, places: db.places, help: db.help, rooms: db.rooms, audit: db.audit });
      return;
    }
    if (pathname === '/__reset') { db = freshDb(); calls.length = 0; registerTokens(); sendJson(res, 200, { ok: true }); return; }

    // ---- auth ----
    if (pathname === '/auth/v1/token' && req.method === 'POST') {
      const body = await readJson(req);
      const grant = url.searchParams.get('grant_type');
      calls.push({ path: pathname + url.search, body: body });
      if (grant === 'password') {
        const all = db.staff.concat([db.plainUser]);
        const found = all.find((u) => u.email === body.email && u.password === body.password);
        if (!found) {
          sendJson(res, 400, { code: 400, error_code: 'invalid_credentials', msg: 'Invalid login credentials' });
          return;
        }
        sendJson(res, 200, {
          access_token: found.token, token_type: 'bearer', expires_in: 3600,
          expires_at: Math.floor(Date.now() / 1000) + 3600, refresh_token: 'ref-' + found.token,
          user: { id: found.id, email: found.email, aud: 'authenticated', role: 'authenticated' }
        });
        return;
      }
      if (grant === 'refresh_token') {
        const m = /^ref-(.+)$/.exec(body.refresh_token || '');
        const found = m ? db.staff.concat([db.plainUser]).find((u) => u.token === m[1]) : null;
        if (!found) { sendJson(res, 400, { error: 'invalid_grant', error_description: 'Invalid Refresh Token' }); return; }
        const newToken = found.token + '-r' + (Math.floor(Math.random() * 100000));
        tokens.set(newToken, { id: found.id, email: found.email, staffRole: found.role || null });
        sendJson(res, 200, {
          access_token: newToken, token_type: 'bearer', expires_in: 3600, refresh_token: 'ref-' + found.token,
          user: { id: found.id, email: found.email, aud: 'authenticated', role: 'authenticated' }
        });
        return;
      }
      sendJson(res, 400, { error: 'unsupported_grant_type' });
      return;
    }
    if (pathname === '/auth/v1/logout') {
      calls.push({ path: pathname });
      res.writeHead(204); res.end(); return;
    }

    // ---- RPC ----
    if (pathname.startsWith('/rest/v1/rpc/') && req.method === 'POST') {
      const fn = pathname.slice('/rest/v1/rpc/'.length);
      const body = await readJson(req);
      const user = authUser(req);
      calls.push({ path: pathname, fn, body, uid: user ? user.id : null });
      if (!user) { err(res, 401, 'PGRST301', 'JWT expired'); return; }

      if (fn === 'admin_me') {
        if (!isStaff(user)) { sendJson(res, 200, null); return; }
        const st = db.staff.find((s) => s.id === user.id);
        sendJson(res, 200, { user_id: st.id, role: st.role, name: st.name, username: st.username, email: st.email });
        return;
      }
      if (!isStaff(user)) { err(res, 403, '42501', 'STAFF_REQUIRED'); return; }

      switch (fn) {
        case 'admin_stats': {
          const pending = db.reports.filter((r) => r.status === 'pending' || r.status === 'reviewing').length;
          sendJson(res, 200, Object.assign({}, db.stats, {
            blocked: db.users.filter((u) => u.is_blocked).length,
            posts: db.posts.length, comments: db.comments.length,
            reports_pending: pending, reports_total: db.reports.length
          }));
          return;
        }
        case 'admin_list_reports': {
          const st = body.p_status;
          const rows = db.reports.filter((r) => !st || r.status === st).slice().sort((a, b) => (a.created_at < b.created_at ? 1 : -1));
          sendJson(res, 200, rows); return;
        }
        case 'admin_resolve_report': {
          const r = db.reports.find((x) => x.id === body.p_report_id);
          if (!r) { err(res, 400, 'P0002', 'REPORT_NOT_FOUND'); return; }
          if (!['actioned', 'rejected', 'reviewing', 'pending'].includes(body.p_action)) { err(res, 400, '22023', 'INVALID_ACTION'); return; }
          let removed = 0; let kind = '';
          if (body.p_action === 'actioned' && (r.target_type === 'post' || r.target_type === 'comment')) {
            if (r.target_type === 'post') {
              const before = db.posts.length;
              db.posts = db.posts.filter((p) => p.id !== r.target_id);
              removed = before - db.posts.length; kind = 'post';
            } else {
              const before = db.comments.length;
              db.comments = db.comments.filter((c) => c.id !== r.target_id);
              removed = before - db.comments.length; kind = 'comment';
            }
          }
          r.status = body.p_action;
          r.reviewed_at = (body.p_action === 'actioned' || body.p_action === 'rejected') ? new Date().toISOString() : null;
          logAudit(user, 'report_' + body.p_action, 'report', r.id, r.target_type + ':' + r.target_id + (removed ? ' · удалено: ' + kind : '') + (body.p_note ? ' · ' + body.p_note : ''));
          sendJson(res, 200, { ok: true, status: body.p_action, removed, removed_kind: kind }); return;
        }
        case 'admin_list_users': {
          const q = String(body.p_search || '').toLowerCase();
          const rows = db.users.filter((u) => !q || [u.email, u.username, u.name, u.city].some((v) => String(v || '').toLowerCase().includes(q)));
          sendJson(res, 200, rows); return;
        }
        case 'admin_set_user_blocked': {
          if (!isAdmin(user)) { err(res, 403, '42501', 'ADMIN_REQUIRED'); return; }
          if (body.p_user_id === user.id) { err(res, 400, 'P0001', 'CANNOT_BLOCK_SELF'); return; }
          const u = db.users.find((x) => x.user_id === body.p_user_id);
          if (!u) { err(res, 400, 'P0002', 'USER_NOT_FOUND'); return; }
          u.is_blocked = !!body.p_blocked;
          u.blocked_reason = u.is_blocked ? String(body.p_reason || '') : '';
          u.blocked_at = u.is_blocked ? new Date().toISOString() : null;
          logAudit(user, u.is_blocked ? 'user_blocked' : 'user_unblocked', 'rider', u.user_id, u.blocked_reason);
          sendJson(res, 200, { ok: true, is_blocked: u.is_blocked }); return;
        }
        case 'admin_set_user_xp': {
          if (!isAdmin(user)) { err(res, 403, '42501', 'ADMIN_REQUIRED'); return; }
          const xp = body.p_xp;
          if (!Number.isInteger(xp) || xp < 0 || xp > 1000000) { err(res, 400, '22023', 'INVALID_XP'); return; }
          const u = db.users.find((x) => x.user_id === body.p_user_id);
          if (!u) { err(res, 400, 'P0002', 'USER_NOT_FOUND'); return; }
          const prev = u.xp; u.xp = xp;
          logAudit(user, 'xp_set', 'rider', u.user_id, 'XP ' + prev + ' → ' + xp + (body.p_note ? ' · ' + body.p_note : ''));
          sendJson(res, 200, { ok: true, xp, previous: prev }); return;
        }
        case 'admin_list_posts': {
          const q = String(body.p_search || '').toLowerCase();
          const rows = db.posts.filter((p) => !q || [p.text, p.place_name, p.author_name, p.author_username].some((v) => String(v || '').toLowerCase().includes(q)));
          sendJson(res, 200, rows.slice().sort((a, b) => (a.created_at < b.created_at ? 1 : -1))); return;
        }
        case 'admin_list_comments': {
          const q = String(body.p_search || '').toLowerCase();
          const rows = db.comments.filter((c) => !q || [c.text, c.author_name].some((v) => String(v || '').toLowerCase().includes(q)));
          sendJson(res, 200, rows.slice().sort((a, b) => (a.created_at < b.created_at ? 1 : -1))); return;
        }
        case 'admin_list_clubs': sendJson(res, 200, db.clubs); return;
        case 'admin_list_places': sendJson(res, 200, db.places); return;
        case 'admin_list_help': sendJson(res, 200, db.help); return;
        case 'admin_list_rooms': sendJson(res, 200, db.rooms); return;
        case 'admin_delete_entity': {
          const table = { post: 'posts', comment: 'comments', club: 'clubs', place: 'places', help: 'help', room: 'rooms', route: 'routes' }[body.p_kind];
          if (!table) { err(res, 400, '22023', 'UNKNOWN_KIND'); return; }
          let deleted = 0;
          if (db[table]) {
            const before = db[table].length;
            db[table] = db[table].filter((x) => x.id !== body.p_id);
            deleted = before - db[table].length;
          }
          if (deleted > 0) logAudit(user, 'delete_' + body.p_kind, body.p_kind, body.p_id, body.p_kind + ':' + body.p_id);
          sendJson(res, 200, { ok: deleted > 0, deleted }); return;
        }
        case 'admin_list_audit': sendJson(res, 200, db.audit.slice(0, body.p_limit || 100)); return;
        default:
          err(res, 404, 'PGRST202', 'Could not find the function public.' + fn + ' in the schema cache'); return;
      }
    }

    // ---- static files ----
    let rel = pathname === '/' ? '/index.html' : pathname;
    const file = path.join(ADMIN_DIR, path.normalize(rel).replace(/^([/\\])+/, ''));
    if (!file.startsWith(ADMIN_DIR)) { res.writeHead(403); res.end('forbidden'); return; }
    fs.readFile(file, (e, data) => {
      if (e) { res.writeHead(404, { 'Content-Type': 'text/plain' }); res.end('not found'); return; }
      res.writeHead(200, { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
      res.end(data);
    });
  });

  return new Promise((resolve) => {
    server.listen(port || 0, '127.0.0.1', () => {
      const addr = server.address();
      resolve({ url: 'http://127.0.0.1:' + addr.port, server, port: addr.port });
    });
  });
}

module.exports = { startMock };

if (require.main === module) {
  startMock(Number(process.argv[2]) || 8765).then((m) => {
    console.log('RIDEON admin mock + static server: ' + m.url);
  });
}

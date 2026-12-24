/* RIDEON · admin/api.js
 * Thin zero-dependency client for the RIDEON admin RPCs (supabase/migrations/0002_admin.sql).
 * Works in the browser (window.RideOnAdminApi) and in Node (module.exports) for tests.
 *
 * Only the public anon key is used here. Staff rights are enforced on the server
 * by the admin_* functions (they re-check admin_users on every call).
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) {
    module.exports = factory();
  } else {
    root.RideOnAdminApi = factory();
  }
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var SESSION_KEY = 'rideon.admin.session';

  function normalizeUrl(url) {
    var value = String(url == null ? '' : url).trim();
    if (!value) return '';
    value = value.replace(/\/+$/, '');
    value = value.replace(/\/rest\/v1$/i, '');
    value = value.replace(/\/auth\/v1$/i, '');
    return value;
  }

  function isValidProjectUrl(url) {
    var value = normalizeUrl(url);
    if (/^https:\/\/[a-z0-9-]+\.supabase\.co$/i.test(value)) return true;
    if (/^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i.test(value)) return true;
    return false;
  }

  function isValidAnonKey(key) {
    var value = String(key == null ? '' : key).trim();
    // Legacy JWT anon keys (eyJ...) and the newer publishable keys (sb_publishable_...)
    // are both long single tokens without spaces.
    return value.length >= 20 && !/\s/.test(value);
  }

  function translateError(status, code, message) {
    var raw = String(message || '');
    var c = String(code || '');
    var lower = raw.toLowerCase();

    if (/^staff_required$/.test(c) || lower.indexOf('staff_required') >= 0) {
      return 'Недостаточно прав: аккаунт не добавлен в таблицу admin_users.';
    }
    if (/^admin_required$/.test(c) || lower.indexOf('admin_required') >= 0) {
      return 'Это действие доступно только роли admin.';
    }
    if (lower.indexOf('invalid login credentials') >= 0 || lower.indexOf('invalid_grant') >= 0) {
      return 'Неверный e-mail или пароль.';
    }
    if (lower.indexOf('email not confirmed') >= 0) {
      return 'E-mail ещё не подтверждён. Подтвердите его по письму или отключите «Confirm email» в Supabase → Authentication → Providers → Email.';
    }
    if (lower.indexOf('user already registered') >= 0) {
      return 'Пользователь с таким e-mail уже существует.';
    }
    if (lower.indexOf('password should be at least') >= 0) {
      return 'Слишком короткий пароль (нужно не меньше 6 символов).';
    }
    if (lower.indexOf('unable to validate email') >= 0 || lower.indexOf('invalid email') >= 0) {
      return 'Некорректный e-mail.';
    }
    if (lower.indexOf('rate limit') >= 0 || status === 429) {
      return 'Слишком много попыток входа. Подождите минуту и повторите.';
    }
    if (/^user_not_found$/.test(c)) {
      return 'Пользователь не найден (возможно, профиль ещё не создан).';
    }
    if (/^cannot_block_self$/.test(c)) {
      return 'Нельзя заблокировать собственный аккаунт.';
    }
    if (/^invalid_xp$/.test(c)) {
      return 'XP должно быть целым числом от 0 до 1 000 000.';
    }
    if (/^report_not_found$/.test(c)) {
      return 'Жалоба не найдена — возможно, её уже обработали. Обновите список.';
    }
    if (/^invalid_action$/.test(c)) {
      return 'Недопустимое действие для жалобы.';
    }
    if (/^unknown_kind$/.test(c)) {
      return 'Неизвестный тип объекта для удаления.';
    }
    if (c === 'PGRST202' || lower.indexOf('could not find the function') >= 0 || lower.indexOf('schema cache') >= 0) {
      return 'Серверные функции админки не найдены. Примените миграцию supabase/migrations/0002_admin.sql к проекту Supabase.';
    }
    if (lower.indexOf('jwt expired') >= 0 || lower.indexOf('invalid jwt') >= 0 || lower.indexOf('token is expired') >= 0) {
      return 'Сессия истекла — войдите заново.';
    }
    if (lower.indexOf('permission denied') >= 0 || lower.indexOf('row-level security') >= 0) {
      return 'Сервер отклонил действие: недостаточно прав (проверьте RLS и запись в admin_users).';
    }
    if (status === 404) {
      return 'Адрес проекта не найден (404). Проверьте Project URL в настройках Supabase.';
    }
    if (status === 401 || status === 403) {
      return 'Доступ запрещён. Проверьте anon key и права аккаунта.';
    }
    if (raw) {
      return raw.length > 240 ? raw.slice(0, 240) + '…' : raw;
    }
    return 'Ошибка сервера' + (status ? ' (код ' + status + ')' : '') + '.';
  }

  function makeError(status, code, message, rawBody) {
    var err = new Error(translateError(status, code, message));
    err.status = status || 0;
    err.code = code || '';
    err.detail = message || '';
    err.raw = rawBody;
    return err;
  }

  function createClient(options) {
    options = options || {};
    var base = normalizeUrl(options.url);
    var anonKey = String(options.anonKey == null ? '' : options.anonKey).trim();
    var fetchImpl = options.fetchImpl || (typeof fetch === 'function' ? fetch.bind(typeof globalThis !== 'undefined' ? globalThis : null) : null);
    var store = options.storage || null;
    var sessionKey = options.sessionKey || SESSION_KEY;
    var session = null;
    var refreshing = null;

    if (store) {
      try {
        var saved = JSON.parse(store.getItem(sessionKey) || 'null');
        if (saved && saved.access_token && saved.refresh_token) session = saved;
      } catch (e) {
        session = null;
      }
    }

    function saveSession(next) {
      session = next || null;
      if (!store) return;
      try {
        if (session) store.setItem(sessionKey, JSON.stringify(session));
        else store.removeItem(sessionKey);
      } catch (e) {
        /* storage may be unavailable (private mode); the in-memory session still works */
      }
    }

    function sessionFromTokenJson(json, fallbackUser) {
      var expiresIn = Number(json.expires_in);
      if (!isFinite(expiresIn) || expiresIn <= 0) expiresIn = 3600;
      return {
        access_token: json.access_token,
        refresh_token: json.refresh_token || (session && session.refresh_token) || '',
        expires_at: Date.now() + expiresIn * 1000,
        user: json.user || fallbackUser || (session && session.user) || null
      };
    }

    function readBody(res) {
      return res.text().then(function (text) {
        if (!text) return null;
        try {
          return JSON.parse(text);
        } catch (e) {
          return { message: text };
        }
      });
    }

    function networkError(cause) {
      var err = new Error('Нет связи с сервером Supabase. Проверьте интернет и адрес проекта.');
      err.status = 0;
      err.code = 'NETWORK';
      err.cause = cause;
      return err;
    }

    function rawFetch(path, init) {
      if (!fetchImpl) return Promise.reject(makeError(0, 'NO_FETCH', 'Браузер не поддерживает сетевые запросы.'));
      return fetchImpl(base + path, init).catch(function (cause) {
        throw networkError(cause);
      });
    }

    function tokenRequest(grantType, payload) {
      return rawFetch('/auth/v1/token?grant_type=' + encodeURIComponent(grantType), {
        method: 'POST',
        headers: {
          apikey: anonKey,
          'Content-Type': 'application/json',
          Accept: 'application/json'
        },
        body: JSON.stringify(payload)
      }).then(function (res) {
        return readBody(res).then(function (body) {
          if (!res.ok) {
            var msg = (body && (body.error_description || body.msg || body.error || body.message)) || '';
            var code = (body && (body.error_code || body.error || body.code)) || '';
            throw makeError(res.status, code, msg, body);
          }
          if (!body || !body.access_token) {
            throw makeError(res.status, 'BAD_TOKEN_RESPONSE', 'Сервер не вернул токен доступа.', body);
          }
          return body;
        });
      });
    }

    function ensureFreshSession() {
      if (!session) return Promise.resolve(null);
      if (session.expires_at && session.expires_at - 45000 > Date.now()) {
        return Promise.resolve(session);
      }
      if (!refreshing) {
        refreshing = tokenRequest('refresh_token', { refresh_token: session.refresh_token })
          .then(function (json) {
            var next = sessionFromTokenJson(json, session && session.user);
            saveSession(next);
            return next;
          })
          .catch(function (err) {
            // A dead refresh token means the staff member must sign in again.
            saveSession(null);
            throw err;
          })
          .then(function (result) {
            refreshing = null;
            return result;
          }, function (err) {
            refreshing = null;
            throw err;
          });
      }
      return refreshing;
    }

    function rpc(name, args, retried) {
      return ensureFreshSession().then(function (active) {
        if (!active) throw makeError(401, 'NO_SESSION', 'Сессия истекла — войдите заново.');
        return rawFetch('/rest/v1/rpc/' + encodeURIComponent(name), {
          method: 'POST',
          headers: {
            apikey: anonKey,
            Authorization: 'Bearer ' + active.access_token,
            'Content-Type': 'application/json',
            Accept: 'application/json'
          },
          body: JSON.stringify(args || {})
        }).then(function (res) {
          return readBody(res).then(function (body) {
            if (res.status === 401 && !retried && session && session.refresh_token) {
              // Force a refresh and retry once.
              session.expires_at = 0;
              return rpc(name, args, true);
            }
            if (!res.ok) {
              var msg = (body && (body.message || body.error_description || body.error || body.msg)) || '';
              var code = (body && (body.code || body.error_code)) || '';
              throw makeError(res.status, code, msg, body);
            }
            return body;
          });
        });
      });
    }

    function signIn(email, password) {
      if (!base || !anonKey) {
        return Promise.reject(makeError(0, 'NOT_CONFIGURED', 'Сначала укажите Project URL и anon key проекта Supabase.'));
      }
      if (!email || !password) {
        return Promise.reject(makeError(0, 'EMPTY_CREDENTIALS', 'Введите e-mail и пароль сотрудника.'));
      }
      return tokenRequest('password', { email: String(email).trim(), password: String(password) }).then(function (json) {
        saveSession(sessionFromTokenJson(json));
        return session;
      });
    }

    function signOut() {
      var token = session && session.access_token;
      saveSession(null);
      if (!token || !base) return Promise.resolve();
      return rawFetch('/auth/v1/logout', {
        method: 'POST',
        headers: { apikey: anonKey, Authorization: 'Bearer ' + token }
      }).then(function () { return undefined; }, function () { return undefined; });
    }

    return {
      baseUrl: base,
      signIn: signIn,
      signOut: signOut,
      hasSession: function () { return !!session; },
      getSession: function () { return session; },
      rpc: rpc,

      // Typed helpers mirroring supabase/migrations/0002_admin.sql
      adminMe: function () { return rpc('admin_me'); },
      stats: function () { return rpc('admin_stats'); },
      listReports: function (status, limit) { return rpc('admin_list_reports', { p_status: status || null, p_limit: limit || 200 }); },
      resolveReport: function (id, action, note) { return rpc('admin_resolve_report', { p_report_id: id, p_action: action, p_note: note || '' }); },
      listUsers: function (search, limit) { return rpc('admin_list_users', { p_search: search || '', p_limit: limit || 200 }); },
      setUserBlocked: function (userId, blocked, reason) { return rpc('admin_set_user_blocked', { p_user_id: userId, p_blocked: !!blocked, p_reason: reason || '' }); },
      setUserXp: function (userId, xp, note) { return rpc('admin_set_user_xp', { p_user_id: userId, p_xp: xp, p_note: note || '' }); },
      listPosts: function (search, limit) { return rpc('admin_list_posts', { p_search: search || '', p_limit: limit || 200 }); },
      listComments: function (search, limit) { return rpc('admin_list_comments', { p_search: search || '', p_limit: limit || 200 }); },
      listClubs: function (limit) { return rpc('admin_list_clubs', { p_limit: limit || 200 }); },
      listPlaces: function (limit) { return rpc('admin_list_places', { p_limit: limit || 200 }); },
      listHelp: function (limit) { return rpc('admin_list_help', { p_limit: limit || 200 }); },
      listRooms: function (limit) { return rpc('admin_list_rooms', { p_limit: limit || 200 }); },
      deleteEntity: function (kind, id) { return rpc('admin_delete_entity', { p_kind: kind, p_id: id }); },
      listAudit: function (limit) { return rpc('admin_list_audit', { p_limit: limit || 200 }); }
    };
  }

  return {
    SESSION_KEY: SESSION_KEY,
    normalizeUrl: normalizeUrl,
    isValidProjectUrl: isValidProjectUrl,
    isValidAnonKey: isValidAnonKey,
    translateError: translateError,
    createClient: createClient
  };
});

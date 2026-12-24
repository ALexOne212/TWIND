/* RIDEON · admin/app.js
 * UI layer of the staff web panel. Vanilla JS, no build step.
 * All server calls go through RideOnAdminApi (admin/api.js) and the admin_* RPCs
 * from supabase/migrations/0002_admin.sql — rights are enforced on the server.
 */
(function () {
  'use strict';

  var Api = window.RideOnAdminApi;
  var CONN_KEY = 'rideon.admin.conn';

  var state = {
    client: null,
    staff: null,
    page: 'overview',
    reports: [],
    reportFilter: 'all',
    riders: [],
    ridersSearch: '',
    contentTab: 'posts',
    contentSearch: '',
    communityTab: 'clubs'
  };

  // ------------------------------------------------------------------ utils

  function $(sel, root) { return (root || document).querySelector(sel); }
  function $$(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }

  function esc(value) {
    return String(value == null ? '' : value).replace(/[&<>"']/g, function (ch) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch];
    });
  }

  function icon(name, size) {
    var s = size || 16;
    return '<svg width="' + s + '" height="' + s + '" aria-hidden="true"><use href="#i-' + name + '"/></svg>';
  }

  function storeGet(key, storage) {
    try { return (storage || window.localStorage).getItem(key); } catch (e) { return null; }
  }
  function storeSet(key, value, storage) {
    try { (storage || window.localStorage).setItem(key, value); } catch (e) { /* ignore */ }
  }

  function loadConn() {
    try {
      var raw = JSON.parse(storeGet(CONN_KEY) || 'null');
      if (raw && typeof raw === 'object') {
        return { url: String(raw.url || ''), anonKey: String(raw.anonKey || ''), email: String(raw.email || '') };
      }
    } catch (e) { /* ignore */ }
    return { url: '', anonKey: '', email: '' };
  }
  function saveConn(conn) { storeSet(CONN_KEY, JSON.stringify(conn)); }

  function fmtWhen(iso) {
    if (!iso) return '—';
    var d = new Date(iso);
    if (isNaN(d.getTime())) return '—';
    try {
      return new Intl.DateTimeFormat('ru-RU', {
        day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit'
      }).format(d);
    } catch (e) {
      return d.toLocaleString();
    }
  }

  function initials(text) {
    var parts = String(text || '').trim().replace(/^@/, '').split(/[\s._-]+/).filter(Boolean);
    if (!parts.length) return 'R';
    var out = parts[0].charAt(0);
    if (parts.length > 1) out += parts[1].charAt(0);
    return out.toUpperCase();
  }

  function shortId(id) {
    var s = String(id || '');
    return s.length > 10 ? s.slice(0, 8) + '…' : s;
  }

  function plural(n, one, few, many) {
    var abs = Math.abs(Number(n) || 0) % 100;
    var last = abs % 10;
    if (abs > 10 && abs < 20) return many;
    if (last > 1 && last < 5) return few;
    if (last === 1) return one;
    return many;
  }

  function toast(message, kind) {
    var root = $('#toast-root');
    if (!root) return;
    var node = document.createElement('div');
    node.className = 'toast' + (kind === 'err' ? ' err' : kind === 'info' ? ' info' : '');
    node.textContent = message;
    root.appendChild(node);
    setTimeout(function () {
      node.style.opacity = '0';
      node.style.transition = 'opacity .25s';
      setTimeout(function () { if (node.parentNode) node.parentNode.removeChild(node); }, 260);
    }, kind === 'err' ? 5200 : 3400);
  }

  function loadingBlock(text) {
    return '<div class="loading-row"><div class="spinner"></div><span>' + esc(text) + '</span></div>';
  }

  function emptyBlock(iconName, title, text) {
    return '<div class="empty"><div class="ico-wrap">' + icon(iconName, 20) + '</div><strong>' + esc(title) + '</strong>' +
      (text ? '<p>' + esc(text) + '</p>' : '') + '</div>';
  }

  function pill(kind, label) {
    return '<span class="pill ' + kind + '">' + esc(label) + '</span>';
  }

  function resolveMedia(url) {
    var u = String(url || '').trim();
    if (!u) return '';
    if (/^https?:\/\//i.test(u) || /^data:image\//i.test(u)) return u;
    if (/^assets\//i.test(u)) return '../' + u;
    return u;
  }

  function withBusy(btn, fn) {
    if (btn) btn.disabled = true;
    return Promise.resolve().then(fn).then(function (res) {
      if (btn) btn.disabled = false;
      return res;
    }, function (err) {
      if (btn) btn.disabled = false;
      throw err;
    });
  }

  // ------------------------------------------------------------------ labels

  var REPORT_STATUS = {
    pending: { label: 'Ожидает', kind: 'pending' },
    reviewing: { label: 'В работе', kind: 'reviewing' },
    actioned: { label: 'Решено', kind: 'actioned' },
    rejected: { label: 'Отклонена', kind: 'rejected' }
  };
  var REPORT_FILTERS = [
    { key: 'all', label: 'Все' },
    { key: 'pending', label: 'Ожидают' },
    { key: 'reviewing', label: 'В работе' },
    { key: 'actioned', label: 'Решено' },
    { key: 'rejected', label: 'Отклонено' }
  ];
  var TARGET_TYPES = {
    post: 'Пост', comment: 'Комментарий', rider: 'Райдер', message: 'Сообщение',
    club: 'Клуб', route: 'Маршрут', place: 'Место', help: 'Заявка помощи'
  };
  var AUDIT_ACTIONS = {
    report_actioned: 'Жалоба: меры приняты',
    report_rejected: 'Жалоба отклонена',
    report_reviewing: 'Жалоба взята в работу',
    report_pending: 'Жалоба возвращена в ожидание',
    user_blocked: 'Райдер заблокирован',
    user_unblocked: 'Райдер разблокирован',
    xp_set: 'Изменён XP',
    delete_post: 'Удалён пост',
    delete_comment: 'Удалён комментарий',
    delete_club: 'Удалён клуб',
    delete_place: 'Удалено место',
    delete_help: 'Удалена заявка помощи',
    delete_room: 'Удалена голосовая комната',
    delete_route: 'Удалён маршрут'
  };
  var HELP_STATUS = {
    open: { label: 'Открыта', kind: 'pending' },
    onway: { label: 'Кто-то в пути', kind: 'reviewing' },
    resolved: { label: 'Решена', kind: 'actioned' }
  };
  var PLACE_CATEGORIES = {
    fuel: 'Заправка', service: 'Сервис', tire: 'Шиномонтаж', cafe: 'Кафе',
    moto_shop: 'Магазин', wash: 'Мойка', parking: 'Парковка', other: 'Другое'
  };
  var HELP_CATEGORIES = {
    breakdown: 'Поломка', fuel: 'Закончилось топливо', accident: 'ДТП',
    tire: 'Колесо', battery: 'Аккумулятор', other: 'Другое'
  };

  function categoryLabel(map, value) {
    return map[value] || String(value || '—');
  }

  function auditLabel(action) {
    return AUDIT_ACTIONS[action] || String(action || '—');
  }

  // ------------------------------------------------------------------ modals

  function openModal(html, onReady) {
    var root = $('#modal-root');
    var prev = document.activeElement;
    var wrap = document.createElement('div');
    wrap.className = 'modal-backdrop';
    wrap.innerHTML = html;
    var closed = false;
    function onKey(e) { if (e.key === 'Escape') close(null); }
    function close(result) {
      if (closed) return;
      closed = true;
      document.removeEventListener('keydown', onKey);
      if (wrap.parentNode) wrap.parentNode.removeChild(wrap);
      if (prev && prev.focus) { try { prev.focus(); } catch (e) { /* ignore */ } }
      if (resolveFn) resolveFn(result);
    }
    var resolveFn = null;
    wrap.addEventListener('mousedown', function (e) { if (e.target === wrap) close(null); });
    document.addEventListener('keydown', onKey);
    root.appendChild(wrap);
    if (onReady) onReady(wrap, close);
    return { wrap: wrap, close: close, setResolver: function (fn) { resolveFn = fn; } };
  }

  function confirmDialog(opts) {
    return new Promise(function (resolve) {
      var m = openModal(
        '<div class="modal" role="dialog" aria-modal="true">' +
          '<h3>' + esc(opts.title || 'Подтвердите действие') + '</h3>' +
          '<p class="modal-text">' + esc(opts.text || '') + '</p>' +
          '<div class="modal-actions">' +
            '<button class="btn btn-ghost" type="button" data-modal="cancel">' + esc(opts.cancelLabel || 'Отмена') + '</button>' +
            '<button class="btn ' + (opts.danger ? 'btn-danger' : 'btn-primary') + '" type="button" data-modal="ok">' + esc(opts.confirmLabel || 'Подтвердить') + '</button>' +
          '</div>' +
        '</div>'
      );
      m.setResolver(resolve);
      m.wrap.addEventListener('click', function (e) {
        var t = e.target.closest('[data-modal]');
        if (!t) return;
        m.close(t.getAttribute('data-modal') === 'ok');
      });
      var ok = $('[data-modal="ok"]', m.wrap);
      if (ok) ok.focus();
    });
  }

  /**
   * Prompt dialog. Resolves with { value, extra } or null when cancelled.
   * opts.validate(value) may return an error string to block submission.
   */
  function promptDialog(opts) {
    return new Promise(function (resolve) {
      var extraHtml = '';
      if (opts.extraLabel) {
        extraHtml =
          '<div class="form-row" style="margin:12px 0 0">' +
            '<label for="modal-extra">' + esc(opts.extraLabel) + '</label>' +
            '<input id="modal-extra" class="input" type="' + esc(opts.extraType || 'text') + '" ' +
              'maxlength="' + (opts.extraMaxLength || 200) + '" placeholder="' + esc(opts.extraPlaceholder || '') + '" value="' + esc(opts.extraValue || '') + '">' +
          '</div>';
      }
      var m = openModal(
        '<form class="modal" role="dialog" aria-modal="true" novalidate>' +
          '<h3>' + esc(opts.title || '') + '</h3>' +
          (opts.text ? '<p class="modal-text">' + esc(opts.text) + '</p>' : '') +
          '<div class="form-row" style="margin:0">' +
            '<label for="modal-input">' + esc(opts.label || 'Значение') + '</label>' +
            '<input id="modal-input" class="input" type="' + esc(opts.inputType || 'text') + '" ' +
              'placeholder="' + esc(opts.placeholder || '') + '" value="' + esc(opts.value == null ? '' : opts.value) + '" ' +
              'maxlength="' + (opts.maxLength || 300) + '" ' + (opts.inputMode ? 'inputmode="' + esc(opts.inputMode) + '" ' : '') + 'required>' +
            (opts.hint ? '<span class="field-hint">' + esc(opts.hint) + '</span>' : '') +
          '</div>' +
          extraHtml +
          '<div class="alert alert-error hidden" data-modal-error style="margin:12px 0 0"></div>' +
          '<div class="modal-actions">' +
            '<button class="btn btn-ghost" type="button" data-modal="cancel">Отмена</button>' +
            '<button class="btn ' + (opts.danger ? 'btn-danger' : 'btn-primary') + '" type="submit">' + esc(opts.confirmLabel || 'Сохранить') + '</button>' +
          '</div>' +
        '</form>', function (wrap) { /* focus after resolver set below */ }
      );
      m.setResolver(resolve);
      var form = $('form', m.wrap);
      var input = $('#modal-input', m.wrap);
      var extra = $('#modal-extra', m.wrap);
      var errBox = $('[data-modal-error]', m.wrap);
      if (input) setTimeout(function () { try { input.focus(); if (opts.value != null) input.select(); } catch (e) {} }, 20);
      m.wrap.addEventListener('click', function (e) {
        var t = e.target.closest('[data-modal]');
        if (t && t.getAttribute('data-modal') === 'cancel') m.close(null);
      });
      form.addEventListener('submit', function (e) {
        e.preventDefault();
        var value = input.value.trim();
        var extraValue = extra ? extra.value.trim() : '';
        var problem = opts.validate ? opts.validate(value, extraValue) : (!value ? 'Заполните поле.' : null);
        if (problem) {
          errBox.textContent = problem;
          errBox.classList.remove('hidden');
          try { input.focus(); } catch (err) { /* ignore */ }
          return;
        }
        m.close({ value: value, extra: extraValue });
      });
    });
  }

  // ------------------------------------------------------------------ auth / boot

  function createApi(conn) {
    return Api.createClient({
      url: conn.url,
      anonKey: conn.anonKey,
      storage: window.sessionStorage,
      sessionKey: Api.SESSION_KEY
    });
  }

  function loginAlert(message, deniedUser) {
    var box = $('#login-alert');
    var html = icon('alert', 16) + '<div><div>' + esc(message) + '</div>';
    if (deniedUser) {
      var idPart = deniedUser.id ? "where id = '" + esc(deniedUser.id) + "'" : "where email = '" + esc(deniedUser.email || '') + "'";
      html += '<div style="margin-top:8px">Ваш аккаунт ещё не является сотрудником. Выдайте себе роль в SQL Editor Supabase:</div>' +
        '<pre class="code-block" style="white-space:pre-wrap">insert into public.admin_users (user_id, role)\nselect id, \'admin\' from auth.users\n' + idPart + '\non conflict (user_id) do update set role = \'admin\';</pre>' +
        '<div style="margin-top:6px">Затем нажмите «Войти в панель» ещё раз.</div>';
    }
    html += '</div>';
    box.innerHTML = html;
    box.classList.remove('hidden');
  }

  function clearLoginAlert() { $('#login-alert').classList.add('hidden'); }

  function showLogin(message, deniedUser) {
    state.staff = null;
    state.reports = [];
    state.riders = [];
    $('#app-view').classList.add('hidden');
    $('#login-view').classList.remove('hidden');
    $('#boot').classList.add('hidden');
    var pass = $('#in-pass');
    if (pass) pass.value = '';
    if (message) loginAlert(message, deniedUser); else clearLoginAlert();
  }

  function enterApp(me) {
    state.staff = me;
    $('#login-view').classList.add('hidden');
    $('#boot').classList.add('hidden');
    $('#app-view').classList.remove('hidden');
    var name = me.name || me.username || me.email || 'Сотрудник';
    $('#side-avatar').textContent = initials(name);
    $('#side-avatar').className = 'avatar' + (me.role === 'admin' ? '' : ' alt');
    $('#side-name').textContent = name;
    $('#side-role').textContent = me.role === 'admin' ? 'Администратор' : 'Модератор';
    renderSettings();
    navigate('overview');
  }

  function dropSession(err) {
    var sess = state.client && state.client.getSession();
    var user = sess && sess.user ? { id: sess.user.id, email: sess.user.email } : null;
    var message = (err && err.message) || 'Сессия истекла — войдите заново.';
    if (state.client) { try { state.client.signOut(); } catch (e) { /* ignore */ } }
    showLogin(message, user);
  }

  function handleAuthFailure(err) {
    if (!err) return false;
    var detail = String(err.detail || '');
    if (err.status === 401 || err.code === 'NO_SESSION' || detail.indexOf('STAFF_REQUIRED') >= 0 ||
        (err.status === 403 && /jwt|token/i.test(detail))) {
      dropSession(err);
      return true;
    }
    return false;
  }

  function boot() {
    renderFilterChips();
    bindEvents();
    var conn = loadConn();
    $('#in-url').value = conn.url;
    $('#in-key').value = conn.anonKey;
    $('#in-email').value = conn.email;
    state.client = createApi(conn);
    if (conn.url && conn.anonKey && state.client.hasSession()) {
      state.client.adminMe().then(function (me) {
        if (me) { enterApp(me); return; }
        var sess = state.client.getSession();
        var user = sess && sess.user ? { id: sess.user.id, email: sess.user.email } : null;
        return state.client.signOut().then(function () {
          showLogin('Сохранённая сессия больше не активна: аккаунт не числится среди сотрудников.', user);
        });
      }).catch(function (err) {
        var sess = state.client.getSession();
        var user = sess && sess.user ? { id: sess.user.id, email: sess.user.email } : null;
        state.client.signOut().catch(function () {});
        showLogin(err.message || 'Не удалось проверить доступ.', err.status === 403 ? user : null);
      });
    } else {
      showLogin(null, null);
    }
  }

  function onLoginSubmit(e) {
    e.preventDefault();
    clearLoginAlert();
    var url = $('#in-url').value.trim();
    var anonKey = $('#in-key').value.trim();
    var email = $('#in-email').value.trim();
    var password = $('#in-pass').value;

    if (!Api.isValidProjectUrl(url)) {
      loginAlert('Проверьте Project URL: ожидается адрес вида https://ваш-проект.supabase.co (без /rest/v1).', null);
      $('#in-url').focus();
      return;
    }
    if (!Api.isValidAnonKey(anonKey)) {
      loginAlert('Проверьте anon key: это длинный публичный ключ из Project Settings → API (не service_role).', null);
      $('#in-key').focus();
      return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      loginAlert('Введите корректный e-mail сотрудника.', null);
      $('#in-email').focus();
      return;
    }
    if (!password) {
      loginAlert('Введите пароль.', null);
      $('#in-pass').focus();
      return;
    }

    var btn = $('#btn-login');
    var label = $('span', btn);
    btn.disabled = true;
    label.textContent = 'Входим…';
    var conn = { url: url, anonKey: anonKey, email: email };
    state.client = createApi(conn);

    state.client.signIn(email, password).then(function () {
      return state.client.adminMe();
    }).then(function (me) {
      if (!me) {
        var sess = state.client.getSession();
        var user = sess && sess.user ? { id: sess.user.id, email: sess.user.email } : { email: email };
        return state.client.signOut().then(function () {
          btn.disabled = false;
          label.textContent = 'Войти в панель';
          $('#in-pass').value = '';
          loginAlert('Вход выполнен, но у аккаунта ' + email + ' нет доступа к панели: он не добавлен в admin_users.', user);
        });
      }
      saveConn(conn);
      btn.disabled = false;
      label.textContent = 'Войти в панель';
      enterApp(me);
    }).catch(function (err) {
      btn.disabled = false;
      label.textContent = 'Войти в панель';
      loginAlert(err.message || 'Не удалось войти.', null);
    });
  }

  function signOut() {
    var client = state.client;
    state.staff = null;
    if (client) client.signOut().catch(function () {});
    showLogin(null, null);
  }

  // ------------------------------------------------------------------ navigation

  var PAGE_TITLES = {
    overview: 'Дашборд', reports: 'Жалобы', riders: 'Райдеры', content: 'Контент',
    community: 'Сообщества', audit: 'Журнал', settings: 'Настройки'
  };

  function navigate(page) {
    if (!PAGE_TITLES[page]) page = 'overview';
    state.page = page;
    $$('.nav-item').forEach(function (btn) {
      btn.classList.toggle('active', btn.getAttribute('data-nav') === page);
    });
    $$('.page').forEach(function (sec) {
      sec.classList.toggle('active', sec.getAttribute('data-page') === page);
    });
    if (page === 'settings') renderSettings();
    var loader = PAGE_LOADERS[page];
    if (loader) loader();
  }

  function setBadge(count) {
    var badge = $('#badge-reports');
    if (!badge) return;
    var n = Number(count) || 0;
    badge.textContent = n > 99 ? '99+' : String(n);
    badge.classList.toggle('zero', n <= 0);
  }

  function refreshStatsSilently() {
    if (!state.client || !state.staff) return;
    if (state.page === 'overview') { loadOverview(); return; }
    state.client.stats().then(function (s) {
      if (s) setBadge(s.reports_pending);
    }).catch(function () { /* non-critical */ });
  }

  // ------------------------------------------------------------------ overview

  function loadOverview() {
    var statsEl = $('#overview-stats');
    var miniEl = $('#overview-mini');
    var auditEl = $('#overview-audit');
    var alertEl = $('#overview-alert');
    alertEl.classList.add('hidden');
    statsEl.innerHTML = loadingBlock('Считаем показатели…');
    miniEl.innerHTML = '';
    auditEl.innerHTML = loadingBlock('Загружаем журнал…');
    return Promise.all([state.client.stats(), state.client.listAudit(8)]).then(function (res) {
      if (state.page !== 'overview') return;
      renderOverview(res[0] || {}, res[1] || []);
    }).catch(function (err) {
      if (handleAuthFailure(err)) return;
      statsEl.innerHTML = '';
      miniEl.innerHTML = '';
      auditEl.innerHTML = '';
      alertEl.textContent = err.message || 'Не удалось загрузить показатели.';
      alertEl.classList.remove('hidden');
    });
  }

  function renderOverview(s, audit) {
    setBadge(s.reports_pending);
    var big = [
      { num: s.riders, label: 'Райдеров в сообществе', ico: 'users', tint: 'var(--orange)', glow: 'rgba(255,91,32,.22)' },
      { num: s.reports_pending, label: 'Жалоб ждут решения', ico: 'flag', tint: 'var(--yellow)', glow: 'rgba(255,194,75,.18)', accent: (s.reports_pending || 0) > 0 },
      { num: s.posts, label: 'Постов', ico: 'image', tint: 'var(--green)', glow: 'rgba(73,229,165,.16)' },
      { num: s.comments, label: 'Комментариев', ico: 'chat', tint: 'var(--purple)', glow: 'rgba(179,152,255,.18)' }
    ];
    $('#overview-stats').innerHTML = big.map(function (c) {
      return '<div class="stat' + (c.accent ? ' accent' : '') + '" style="--tint:' + c.tint + ';--glow:' + c.glow + '">' +
        '<div class="stat-ico">' + icon(c.ico, 17) + '</div>' +
        '<div><div class="num">' + Number(c.num || 0) + '</div><div class="lbl">' + esc(c.label) + '</div></div>' +
        '</div>';
    }).join('');

    var mini = [
      ['Заблокировано', s.blocked], ['Сотрудников', s.staff], ['Поездок', s.trips], ['Мотоциклов', s.bikes],
      ['Клубов', s.clubs], ['Мест на карте', s.places], ['Сборов', s.meets], ['Маршрутов', s.routes],
      ['Квестов', s.quests], ['Сообщений', s.messages], ['Голосовых комнат', s.voice_rooms],
      ['Открытых заявок помощи', s.help_open], ['Жалоб всего', s.reports_total]
    ];
    $('#overview-mini').innerHTML = mini.map(function (row) {
      return '<div class="mini"><span>' + esc(row[0]) + '</span><strong>' + Number(row[1] || 0) + '</strong></div>';
    }).join('');

    var auditEl = $('#overview-audit');
    if (!audit.length) {
      auditEl.innerHTML = emptyBlock('list', 'Пока пусто', 'Действия сотрудников появятся здесь после первой операции.');
    } else {
      auditEl.innerHTML = '<div class="stack">' + audit.map(function (a) {
        return '<div class="item" style="padding:12px 14px">' +
          '<div class="item-top" style="margin-bottom:4px">' +
            '<span class="pill ghost no-dot">' + esc(auditLabel(a.action)) + '</span>' +
            '<span class="item-meta">' + esc(a.actor_name || 'Сотрудник') + '</span>' +
            '<span class="item-meta" style="margin-left:auto">' + esc(fmtWhen(a.created_at)) + '</span>' +
          '</div>' +
          (a.details ? '<div class="item-text" style="margin-top:4px;color:var(--dim)">' + esc(a.details) + '</div>' : '') +
        '</div>';
      }).join('') + '</div>';
    }
  }

  // ------------------------------------------------------------------ reports

  function countReports(filter) {
    if (filter === 'all') return state.reports.length;
    return state.reports.filter(function (r) { return r.status === filter; }).length;
  }

  function renderFilterChips() {
    var el = $('#report-filters');
    if (!el) return;
    el.innerHTML = REPORT_FILTERS.map(function (f) {
      return '<button type="button" class="chip' + (state.reportFilter === f.key ? ' active' : '') + '" data-filter="' + f.key + '">' +
        esc(f.label) + ' <span class="count">' + countReports(f.key) + '</span></button>';
    }).join('');
  }

  function loadReports() {
    var list = $('#reports-list');
    list.innerHTML = loadingBlock('Загружаем жалобы…');
    return state.client.listReports(null, 200).then(function (rows) {
      state.reports = Array.isArray(rows) ? rows : [];
      renderFilterChips();
      renderReports();
    }).catch(function (err) {
      if (handleAuthFailure(err)) return;
      list.innerHTML = '<div class="alert alert-error">' + icon('alert', 16) + '<span>' + esc(err.message || 'Не удалось загрузить жалобы.') + '</span></div>';
    });
  }

  function renderReports() {
    var list = $('#reports-list');
    var rows = state.reports.filter(function (r) {
      return state.reportFilter === 'all' || r.status === state.reportFilter;
    });
    if (!rows.length) {
      list.innerHTML = emptyBlock('flag', 'Жалоб нет', state.reportFilter === 'all'
        ? 'Когда райдеры начнут отправлять жалобы из приложения, они появятся здесь.'
        : 'В этой категории сейчас пусто. Переключите фильтр выше.');
      return;
    }
    list.innerHTML = rows.map(renderReportCard).join('');
  }

  function renderReportCard(r) {
    var st = REPORT_STATUS[r.status] || { label: r.status || '—', kind: 'neutral' };
    var destructive = r.target_type === 'post' || r.target_type === 'comment';
    var preview = r.target_preview || ('ID объекта: ' + (r.target_id || '—'));
    var buttons = [];
    if (r.status === 'pending' || r.status === 'reviewing') {
      if (r.status === 'pending') {
        buttons.push('<button type="button" class="btn btn-ghost btn-sm" data-report-action="reviewing">' + icon('clock', 14) + ' Взять в работу</button>');
      }
      var actionLabel = r.target_type === 'post' ? 'Удалить пост и закрыть'
        : r.target_type === 'comment' ? 'Удалить комментарий и закрыть'
        : 'Принять меры и закрыть';
      buttons.push('<button type="button" class="btn ' + (destructive ? 'btn-danger' : 'btn-success') + ' btn-sm" data-report-action="actioned">' +
        icon(destructive ? 'trash' : 'check', 14) + ' ' + actionLabel + '</button>');
      buttons.push('<button type="button" class="btn btn-ghost btn-sm" data-report-action="rejected">' + icon('x', 14) + ' Отклонить</button>');
    } else {
      buttons.push('<button type="button" class="btn btn-ghost btn-sm" data-report-action="reviewing">' + icon('refresh', 14) + ' Переоткрыть</button>');
    }
    return '<article class="item" data-report-id="' + esc(r.id) + '">' +
      '<div class="item-top">' +
        pill(st.kind, st.label) +
        '<span class="tag">' + esc(TARGET_TYPES[r.target_type] || r.target_type || 'Объект') + '</span>' +
        '<span class="item-meta" style="margin-left:auto">' + icon('clock', 13) + ' ' + esc(fmtWhen(r.created_at)) + '</span>' +
      '</div>' +
      '<h4 class="item-title">' + esc(preview) + '</h4>' +
      '<div class="item-meta" style="margin-top:6px">' +
        '<span>Причина: <strong style="color:#FFB594">' + esc(r.reason || '—') + '</strong></span>' +
        (r.target_author ? '<span class="dot">Автор: ' + esc(r.target_author) + '</span>' : '') +
        '<span class="dot">Пожаловался: ' + esc(r.reporter_name || 'Райдер') + '</span>' +
      '</div>' +
      (r.comment ? '<div class="item-quote">' + esc(r.comment) + '</div>' : '') +
      '<div class="item-actions">' +
        '<input class="input note-input" type="text" maxlength="200" placeholder="Комментарий модератора (необязательно)" autocomplete="off">' +
        '<span class="spacer"></span>' + buttons.join('') +
      '</div>' +
    '</article>';
  }

  function onReportAction(btn) {
    var card = btn.closest('[data-report-id]');
    if (!card) return;
    var id = card.getAttribute('data-report-id');
    var action = btn.getAttribute('data-report-action');
    var report = state.reports.filter(function (r) { return String(r.id) === String(id); })[0];
    if (!report) return;
    var noteInput = $('.note-input', card);
    var note = noteInput ? noteInput.value.trim() : '';
    var destructive = action === 'actioned' && (report.target_type === 'post' || report.target_type === 'comment');

    var confirmPromise;
    if (action === 'actioned') {
      var text = destructive
        ? 'Объект «' + (report.target_type === 'post' ? 'Пост' : 'Комментарий') + '» будет удалён безвозвратно, жалоба закрыта как решённая.'
        : 'Жалоба будет закрыта как решённая. Сам объект автоматически не удаляется: при необходимости удалите его в разделе «Контент» или «Сообщества».';
      confirmPromise = confirmDialog({
        title: destructive ? 'Удалить и закрыть жалобу?' : 'Принять меры по жалобе?',
        text: text + '\n\nОбъект: ' + (report.target_preview || report.target_id) + '\nПричина: ' + report.reason,
        confirmLabel: destructive ? 'Удалить и закрыть' : 'Закрыть как решённую',
        danger: destructive
      }).then(function (ok) { return ok ? true : false; });
    } else {
      confirmPromise = Promise.resolve(true);
    }

    confirmPromise.then(function (ok) {
      if (!ok) return;
      var buttons = $$('button', card);
      buttons.forEach(function (b) { b.disabled = true; });
      return state.client.resolveReport(id, action, note).then(function (res) {
        res = res || {};
        var labels = { reviewing: 'Жалоба взята в работу.', pending: 'Жалоба возвращена в ожидание.', actioned: 'Жалоба закрыта как решённая.', rejected: 'Жалоба отклонена.' };
        var msg = labels[action] || 'Готово.';
        if (res.removed > 0) {
          msg = 'Удалено объектов: ' + res.removed + '. Жалоба закрыта как решённая.';
        }
        toast(msg, action === 'rejected' ? 'info' : undefined);
        return loadReports().then(refreshStatsSilently);
      }).catch(function (err) {
        buttons.forEach(function (b) { b.disabled = false; });
        if (handleAuthFailure(err)) return;
        toast(err.message || 'Не удалось выполнить действие.', 'err');
      });
    });
  }

  // ------------------------------------------------------------------ riders

  function loadRiders() {
    var list = $('#riders-list');
    list.innerHTML = loadingBlock('Загружаем райдеров…');
    return state.client.listUsers(state.ridersSearch, 200).then(function (rows) {
      state.riders = Array.isArray(rows) ? rows : [];
      renderRiders();
    }).catch(function (err) {
      if (handleAuthFailure(err)) return;
      list.innerHTML = '<div class="alert alert-error">' + icon('alert', 16) + '<span>' + esc(err.message || 'Не удалось загрузить список.') + '</span></div>';
    });
  }

  function renderRiders() {
    var list = $('#riders-list');
    if (!state.riders.length) {
      list.innerHTML = emptyBlock('users', 'Никого не найдено', state.ridersSearch
        ? 'Попробуйте изменить поисковый запрос.'
        : 'Зарегистрированные райдеры появятся здесь (после подключения мобильного клиента к Supabase).');
      return;
    }
    var me = state.staff || {};
    var isAdmin = me.role === 'admin';
    list.innerHTML = state.riders.map(function (u) {
      var display = u.name || u.username || u.email || 'Райдер';
      var self = String(u.user_id) === String(me.user_id);
      var rolePill = u.role === 'admin' ? pill('orange', 'admin')
        : u.role === 'moderator' ? pill('reviewing no-dot', 'модератор') : '';
      var actions = '';
      if (isAdmin) {
        if (self) {
          actions += '<span class="locked-note">' + icon('shield', 14) + ' Это вы</span>';
        } else if (u.is_blocked) {
          actions += '<button type="button" class="btn btn-success btn-sm" data-rider-action="unblock" data-user="' + esc(u.user_id) + '">' + icon('check', 14) + ' Разблокировать</button>';
        } else {
          actions += '<button type="button" class="btn btn-danger btn-sm" data-rider-action="block" data-user="' + esc(u.user_id) + '">' + icon('lock', 14) + ' Заблокировать</button>';
        }
        actions += '<button type="button" class="btn btn-ghost btn-sm" data-rider-action="xp" data-user="' + esc(u.user_id) + '">' + icon('zap', 14) + ' XP</button>';
      } else {
        actions = '<span class="locked-note">' + icon('lock', 14) + ' Действия доступны роли admin</span>';
      }
      return '<div class="user-row" data-user-id="' + esc(u.user_id) + '">' +
        '<div class="user-main">' +
          '<div class="avatar sm' + (u.role === 'admin' ? '' : ' alt') + '">' + esc(initials(display)) + '</div>' +
          '<div class="who-text">' +
            '<div class="who-name">' + esc(display) + (u.username ? ' <span class="faint" style="font-weight:600">@' + esc(u.username) + '</span>' : '') + '</div>' +
            '<div class="user-lines">' + esc(u.email || 'e-mail скрыт') + '</div>' +
            '<div class="user-lines">' + esc([u.city, u.bike].filter(Boolean).join(' · ') || 'Город и мотоцикл не указаны') + '</div>' +
            (u.is_blocked && u.blocked_reason ? '<div class="user-lines" style="color:#FF8A95">Причина блокировки: ' + esc(u.blocked_reason) + '</div>' : '') +
          '</div>' +
        '</div>' +
        '<div class="user-stats">' +
          '<span class="xp-chip">' + Number(u.xp || 0) + ' XP</span>' +
          '<span class="tag">постов: ' + Number(u.posts_count || 0) + '</span>' +
          rolePill +
          (u.is_blocked ? pill('blocked', 'Заблокирован') : '') +
          (u.is_demo ? '<span class="tag">демо</span>' : '') +
        '</div>' +
        '<div class="user-actions">' + actions + '</div>' +
      '</div>';
    }).join('');
  }

  function findRider(id) {
    return state.riders.filter(function (u) { return String(u.user_id) === String(id); })[0] || null;
  }

  function onRiderAction(btn) {
    var id = btn.getAttribute('data-user');
    var action = btn.getAttribute('data-rider-action');
    var user = findRider(id);
    if (!user) return;
    var display = user.name || user.username || user.email || 'Райдер';

    if (action === 'unblock') {
      withBusy(btn, function () {
        return state.client.setUserBlocked(id, false, '').then(function () {
          toast('Райдер ' + display + ' разблокирован.');
          return loadRiders().then(refreshStatsSilently);
        });
      }).catch(function (err) {
        if (handleAuthFailure(err)) return;
        toast(err.message || 'Не удалось разблокировать.', 'err');
      });
      return;
    }

    if (action === 'block') {
      promptDialog({
        title: 'Заблокировать райдера?',
        text: 'Аккаунт ' + display + ' (' + (user.email || user.username || shortId(id)) + ') будет помечен как заблокированный. Причина попадёт в журнал действий.',
        label: 'Причина блокировки',
        placeholder: 'Например: спам и оскорбления',
        confirmLabel: 'Заблокировать',
        danger: true,
        maxLength: 200,
        validate: function (v) { return v ? null : 'Укажите причину блокировки.'; }
      }).then(function (res) {
        if (!res) return;
        return withBusy(btn, function () {
          return state.client.setUserBlocked(id, true, res.value).then(function () {
            toast('Райдер ' + display + ' заблокирован.');
            return loadRiders().then(refreshStatsSilently);
          });
        });
      }).catch(function (err) {
        if (handleAuthFailure(err)) return;
        toast(err.message || 'Не удалось заблокировать.', 'err');
      });
      return;
    }

    if (action === 'xp') {
      promptDialog({
        title: 'Изменить XP вручную',
        text: 'Райдер: ' + display + '. Текущее значение: ' + Number(user.xp || 0) + ' XP. Новое значение фиксируется в журнале действий.',
        label: 'Новое значение XP (0 – 1 000 000)',
        inputType: 'number',
        inputMode: 'numeric',
        value: String(Number(user.xp || 0)),
        confirmLabel: 'Сохранить XP',
        extraLabel: 'Комментарий (необязательно)',
        extraPlaceholder: 'Например: компенсация за сбой',
        validate: function (v) {
          if (!/^\d+$/.test(v)) return 'Введите целое неотрицательное число.';
          var n = parseInt(v, 10);
          if (n < 0 || n > 1000000) return 'XP должно быть от 0 до 1 000 000.';
          return null;
        }
      }).then(function (res) {
        if (!res) return;
        return withBusy(btn, function () {
          return state.client.setUserXp(id, parseInt(res.value, 10), res.extra).then(function (out) {
            var prev = out && out.previous != null ? out.previous : user.xp;
            toast('XP изменено: ' + Number(prev || 0) + ' → ' + Number(res.value));
            return loadRiders().then(refreshStatsSilently);
          });
        });
      }).catch(function (err) {
        if (handleAuthFailure(err)) return;
        toast(err.message || 'Не удалось изменить XP.', 'err');
      });
    }
  }

  // ------------------------------------------------------------------ content

  function loadContent() {
    var list = $('#content-list');
    list.innerHTML = loadingBlock(state.contentTab === 'posts' ? 'Загружаем посты…' : 'Загружаем комментарии…');
    var tab = state.contentTab;
    var p = tab === 'posts'
      ? state.client.listPosts(state.contentSearch, 200)
      : state.client.listComments(state.contentSearch, 200);
    return p.then(function (rows) {
      if (state.contentTab !== tab) return;
      list.innerHTML = rows && rows.length ? rows.map(tab === 'posts' ? renderPostCard : renderCommentCard).join('')
        : emptyBlock(tab === 'posts' ? 'image' : 'chat', tab === 'posts' ? 'Постов пока нет' : 'Комментариев пока нет',
            state.contentSearch ? 'По этому запросу ничего не найдено.' : 'Контент появится здесь, когда райдеры начнут публиковать его из приложения.');
    }).catch(function (err) {
      if (handleAuthFailure(err)) return;
      list.innerHTML = '<div class="alert alert-error">' + icon('alert', 16) + '<span>' + esc(err.message || 'Не удалось загрузить контент.') + '</span></div>';
    });
  }

  function renderPostCard(p) {
    var media = resolveMedia(p.media_url);
    return '<article class="item">' +
      '<div class="item-top">' +
        '<span class="tag">Пост</span>' +
        '<span class="item-meta"><strong style="color:var(--text)">' + esc(p.author_name || 'Райдер') + '</strong>' + (p.author_username ? ' @' + esc(p.author_username) : '') + '</span>' +
        '<span class="item-meta">' + icon('clock', 13) + ' ' + esc(fmtWhen(p.created_at)) + '</span>' +
        '<span class="item-meta" style="margin-left:auto">' +
          '<span class="tag">' + (p.visibility === 'followers' ? 'Подписчики' : 'Публичный') + '</span>' +
          (p.place_name ? '<span class="tag">' + esc(p.place_name) + '</span>' : '') +
        '</span>' +
      '</div>' +
      '<div class="item-media">' +
        (media ? '<img class="thumb" loading="lazy" src="' + esc(media) + '" alt="Медиа поста" onerror="this.style.display=\'none\'">' : '') +
        '<div class="item-text">' + (p.text ? esc(p.text) : '<span class="faint">Без текста</span>') + '</div>' +
      '</div>' +
      '<div class="item-meta" style="margin-top:10px">Лайков: ' + Number(p.likes_count || 0) + ' · Комментариев: ' + Number(p.comments_count || 0) + '</div>' +
      '<div class="item-actions">' +
        '<button type="button" class="btn btn-danger btn-sm" data-delete-kind="post" data-id="' + esc(p.id) + '" data-delete-label="' + esc(p.author_name || 'Райдер') + '">' +
          icon('trash', 14) + ' Удалить пост</button>' +
      '</div>' +
    '</article>';
  }

  function renderCommentCard(c) {
    return '<article class="item">' +
      '<div class="item-top">' +
        '<span class="tag">Комментарий</span>' +
        '<span class="item-meta"><strong style="color:var(--text)">' + esc(c.author_name || 'Райдер') + '</strong></span>' +
        '<span class="item-meta">' + icon('clock', 13) + ' ' + esc(fmtWhen(c.created_at)) + '</span>' +
      '</div>' +
      (c.post_preview ? '<div class="item-quote" style="margin-top:0">Пост: ' + esc(c.post_preview) + '</div>' : '') +
      '<div class="item-text">' + esc(c.text || '') + '</div>' +
      '<div class="item-actions">' +
        '<button type="button" class="btn btn-danger btn-sm" data-delete-kind="comment" data-id="' + esc(c.id) + '" data-delete-label="' + esc(c.author_name || 'Райдер') + '">' +
          icon('trash', 14) + ' Удалить комментарий</button>' +
      '</div>' +
      '</article>';
  }

  // ------------------------------------------------------------------ community

  function loadCommunity() {
    var list = $('#community-list');
    list.innerHTML = loadingBlock('Загружаем данные…');
    var tab = state.communityTab;
    var p;
    if (tab === 'clubs') p = state.client.listClubs(200);
    else if (tab === 'places') p = state.client.listPlaces(200);
    else if (tab === 'help') p = state.client.listHelp(200);
    else p = state.client.listRooms(200);
    return p.then(function (rows) {
      if (state.communityTab !== tab) return;
      rows = Array.isArray(rows) ? rows : [];
      if (!rows.length) {
        var titles = { clubs: ['Клубов пока нет', 'user'], places: ['Мест пока нет', 'pin'], help: ['Заявок помощи нет', 'buoy'], rooms: ['Голосовых комнат нет', 'mic'] };
        var t = titles[tab];
        list.innerHTML = emptyBlock(t[1], t[0], 'Записи появятся здесь после подключения мобильного клиента к Supabase.');
        return;
      }
      var renderers = { clubs: renderClubCard, places: renderPlaceCard, help: renderHelpCard, rooms: renderRoomCard };
      list.innerHTML = rows.map(renderers[tab]).join('');
    }).catch(function (err) {
      if (handleAuthFailure(err)) return;
      list.innerHTML = '<div class="alert alert-error">' + icon('alert', 16) + '<span>' + esc(err.message || 'Не удалось загрузить данные.') + '</span></div>';
    });
  }

  function deleteButton(kind, id, label, title) {
    return '<button type="button" class="btn btn-danger btn-sm" data-delete-kind="' + kind + '" data-id="' + esc(id) + '" data-delete-label="' + esc(title) + '">' +
      icon('trash', 14) + ' ' + esc(label) + '</button>';
  }

  function renderClubCard(c) {
    return '<article class="item">' +
      '<div class="item-top">' +
        '<span class="tag">Клуб</span>' +
        '<h4 class="item-title">' + esc(c.name || 'Без названия') + '</h4>' +
        (c.city ? '<span class="tag">' + esc(c.city) + '</span>' : '') +
        '<span class="item-meta" style="margin-left:auto">' + icon('clock', 13) + ' ' + esc(fmtWhen(c.created_at)) + '</span>' +
      '</div>' +
      (c.description ? '<div class="item-text">' + esc(c.description) + '</div>' : '') +
      '<div class="item-meta" style="margin-top:8px">Участников: ' + Number(c.members_count || 0) + (c.owner_name ? ' · Владелец: ' + esc(c.owner_name) : '') + '</div>' +
      '<div class="item-actions">' + deleteButton('club', c.id, 'Удалить клуб', c.name || 'Клуб') + '</div>' +
    '</article>';
  }

  function renderPlaceCard(p) {
    return '<article class="item">' +
      '<div class="item-top">' +
        '<span class="tag">Место</span>' +
        '<h4 class="item-title">' + esc(p.name || 'Без названия') + '</h4>' +
        '<span class="tag">' + esc(categoryLabel(PLACE_CATEGORIES, p.category)) + '</span>' +
        '<span class="item-meta" style="margin-left:auto">' + icon('clock', 13) + ' ' + esc(fmtWhen(p.created_at)) + '</span>' +
      '</div>' +
      '<div class="item-meta">' + (p.address ? esc(p.address) + ' · ' : '') + 'Добавил: ' + esc(p.author_name || '—') + '</div>' +
      (p.description ? '<div class="item-text">' + esc(p.description) + '</div>' : '') +
      '<div class="item-actions">' + deleteButton('place', p.id, 'Удалить место', p.name || 'Место') + '</div>' +
    '</article>';
  }

  function renderHelpCard(h) {
    var st = HELP_STATUS[h.status] || { label: h.status || '—', kind: 'neutral' };
    return '<article class="item">' +
      '<div class="item-top">' +
        pill(st.kind, st.label) +
        '<h4 class="item-title">' + esc(h.title || 'Заявка помощи') + '</h4>' +
        '<span class="tag">' + esc(categoryLabel(HELP_CATEGORIES, h.category)) + '</span>' +
        '<span class="item-meta" style="margin-left:auto">' + icon('clock', 13) + ' ' + esc(fmtWhen(h.created_at)) + '</span>' +
      '</div>' +
      '<div class="item-meta">' + (h.place_name ? 'Место: ' + esc(h.place_name) + ' · ' : '') + 'Автор: ' + esc(h.author_name || '—') + '</div>' +
      (h.description ? '<div class="item-text">' + esc(h.description) + '</div>' : '') +
      '<div class="item-actions">' + deleteButton('help', h.id, 'Удалить заявку', h.title || 'Заявка помощи') + '</div>' +
    '</article>';
  }

  function renderRoomCard(r) {
    return '<article class="item">' +
      '<div class="item-top">' +
        (r.is_live ? pill('ok', 'В эфире') : pill('neutral', 'Не в эфире')) +
        '<h4 class="item-title">' + esc(r.title || 'Комната') + '</h4>' +
        '<span class="item-meta" style="margin-left:auto">' + icon('clock', 13) + ' ' + esc(fmtWhen(r.created_at)) + '</span>' +
      '</div>' +
      (r.topic ? '<div class="item-text">' + esc(r.topic) + '</div>' : '') +
      '<div class="item-meta" style="margin-top:8px">Хост: ' + esc(r.host_name || '—') + '</div>' +
      '<div class="item-actions">' + deleteButton('room', r.id, 'Удалить комнату', r.title || 'Комната') + '</div>' +
    '</article>';
  }

  function onDeleteEntity(btn) {
    var kind = btn.getAttribute('data-delete-kind');
    var id = btn.getAttribute('data-id');
    var label = btn.getAttribute('data-delete-label') || '';
    var kindLabels = { post: 'Пост', comment: 'Комментарий', club: 'Клуб', place: 'Место', help: 'Заявка помощи', room: 'Голосовая комната' };
    var text = kind === 'post'
      ? 'Пост будет удалён безвозвратно вместе с комментариями, лайками и сохранениями.'
      : kind === 'comment' ? 'Комментарий будет удалён безвозвратно.'
      : kind === 'club' ? 'Клуб будет удалён. Участники и связанные встречи/комнаты потеряют привязку к клубу.'
      : kind === 'place' ? 'Место будет удалено с карты безвозвратно.'
      : kind === 'help' ? 'Заявка помощи будет удалена безвозвратно.'
      : 'Голосовая комната будет удалена безвозвратно.';
    confirmDialog({
      title: 'Удалить: ' + (kindLabels[kind] || kind) + '?',
      text: text + (label ? '\n\nОбъект: ' + label : ''),
      confirmLabel: 'Удалить',
      danger: true
    }).then(function (ok) {
      if (!ok) return;
      return withBusy(btn, function () {
        return state.client.deleteEntity(kind, id).then(function (res) {
          res = res || {};
          if (res.deleted > 0) {
            var done = {
              post: 'Пост удалён.', comment: 'Комментарий удалён.', club: 'Клуб удалён.',
              place: 'Место удалено.', help: 'Заявка помощи удалена.', room: 'Голосовая комната удалена.'
            };
            toast(done[kind] || 'Объект удалён.');
          } else {
            toast('Объект уже был удалён — список обновлён.', 'info');
          }
          if (state.page === 'content') return loadContent().then(refreshStatsSilently);
          if (state.page === 'community') return loadCommunity().then(refreshStatsSilently);
        });
      });
    }).catch(function (err) {
      if (handleAuthFailure(err)) return;
      toast(err.message || 'Не удалось удалить объект.', 'err');
    });
  }

  // ------------------------------------------------------------------ audit

  function loadAudit() {
    var box = $('#audit-list');
    box.innerHTML = loadingBlock('Загружаем журнал…');
    return state.client.listAudit(200).then(function (rows) {
      rows = Array.isArray(rows) ? rows : [];
      if (!rows.length) {
        box.innerHTML = emptyBlock('list', 'Журнал пуст', 'Здесь появятся все действия сотрудников: жалобы, блокировки, XP, удаления.');
        return;
      }
      box.innerHTML = '<div class="table-wrap"><table class="table">' +
        '<thead><tr><th>Когда</th><th>Сотрудник</th><th>Действие</th><th>Объект</th><th>Детали</th></tr></thead><tbody>' +
        rows.map(function (a) {
          return '<tr>' +
            '<td class="when">' + esc(fmtWhen(a.created_at)) + '</td>' +
            '<td>' + esc(a.actor_name || 'Сотрудник') + '</td>' +
            '<td><span class="pill ghost no-dot">' + esc(auditLabel(a.action)) + '</span></td>' +
            '<td class="nowrap">' + esc(TARGET_TYPES[a.target_type] || a.target_type || '—') +
              ' <span class="mono faint" title="' + esc(a.target_id || '') + '">' + esc(shortId(a.target_id)) + '</span></td>' +
            '<td class="details">' + (a.details ? esc(a.details) : '<span class="faint">—</span>') + '</td>' +
          '</tr>';
        }).join('') +
        '</tbody></table></div>';
    }).catch(function (err) {
      if (handleAuthFailure(err)) return;
      box.innerHTML = '<div class="alert alert-error">' + icon('alert', 16) + '<span>' + esc(err.message || 'Не удалось загрузить журнал.') + '</span></div>';
    });
  }

  // ------------------------------------------------------------------ settings

  function renderSettings() {
    var me = state.staff;
    if (!me) return;
    var roleLabel = me.role === 'admin' ? 'Администратор (admin)' : 'Модератор (moderator)';
    $('#settings-staff').innerHTML =
      '<dt>Имя</dt><dd>' + esc(me.name || '—') + '</dd>' +
      '<dt>Логин</dt><dd>' + (me.username ? '@' + esc(me.username) : '—') + '</dd>' +
      '<dt>E-mail</dt><dd>' + esc(me.email || '—') + '</dd>' +
      '<dt>Роль</dt><dd>' + pill(me.role === 'admin' ? 'orange' : 'reviewing', roleLabel) + '</dd>' +
      '<dt>user_id</dt><dd class="mono" style="font-size:12px">' + esc(me.user_id || '—') + '</dd>';

    var conn = loadConn();
    var key = conn.anonKey || '';
    var maskedKey = key.length > 16 ? key.slice(0, 8) + '…' + key.slice(-4) : (key ? 'задан' : '—');
    var url = state.client && state.client.baseUrl ? state.client.baseUrl : conn.url;
    $('#settings-conn').innerHTML =
      '<dt>Project URL</dt><dd class="mono" style="font-size:12px">' + esc(url || '—') + '</dd>' +
      '<dt>anon key</dt><dd class="mono" style="font-size:12px" title="Публичный ключ проекта, хранится локально в браузере">' + esc(maskedKey) + '</dd>' +
      '<dt>Сессия</dt><dd>доступна только до закрытия вкладки (sessionStorage)</dd>' +
      '<dt>Версия панели</dt><dd>RIDEON Admin 0.1.0</dd>';
  }

  // ------------------------------------------------------------------ events

  var PAGE_LOADERS = {
    overview: loadOverview,
    reports: loadReports,
    riders: loadRiders,
    content: loadContent,
    community: loadCommunity,
    audit: loadAudit,
    settings: function () { renderSettings(); return Promise.resolve(); }
  };

  function bindEvents() {
    $('#login-form').addEventListener('submit', onLoginSubmit);
    $('#btn-signout').addEventListener('click', signOut);
    $('#btn-signout-2').addEventListener('click', signOut);

    document.addEventListener('click', function (e) {
      var nav = e.target.closest('[data-nav]');
      if (nav) { navigate(nav.getAttribute('data-nav')); return; }

      var refresh = e.target.closest('[data-refresh]');
      if (refresh) {
        var page = refresh.getAttribute('data-refresh');
        var loader = PAGE_LOADERS[page];
        if (loader) {
          refresh.disabled = true;
          Promise.resolve(loader()).then(function () { refresh.disabled = false; }, function () { refresh.disabled = false; });
        }
        return;
      }

      var chip = e.target.closest('[data-filter]');
      if (chip) {
        state.reportFilter = chip.getAttribute('data-filter');
        renderFilterChips();
        renderReports();
        return;
      }

      var rAction = e.target.closest('[data-report-action]');
      if (rAction) { onReportAction(rAction); return; }

      var uAction = e.target.closest('[data-rider-action]');
      if (uAction) { onRiderAction(uAction); return; }

      var del = e.target.closest('[data-delete-kind]');
      if (del) { onDeleteEntity(del); return; }

      var cTab = e.target.closest('[data-content-tab]');
      if (cTab) {
        state.contentTab = cTab.getAttribute('data-content-tab');
        $$('#content-tabs .tab').forEach(function (t) { t.classList.toggle('active', t === cTab); });
        $('#content-search').placeholder = state.contentTab === 'posts' ? 'Поиск по тексту, месту или автору' : 'Поиск по тексту или автору';
        loadContent();
        return;
      }

      var mTab = e.target.closest('[data-community-tab]');
      if (mTab) {
        state.communityTab = mTab.getAttribute('data-community-tab');
        $$('#community-tabs .tab').forEach(function (t) { t.classList.toggle('active', t === mTab); });
        loadCommunity();
      }
    });

    $('#riders-search-form').addEventListener('submit', function (e) {
      e.preventDefault();
      state.ridersSearch = $('#riders-search').value.trim();
      loadRiders();
    });

    $('#content-search-form').addEventListener('submit', function (e) {
      e.preventDefault();
      state.contentSearch = $('#content-search').value.trim();
      loadContent();
    });
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();
})();

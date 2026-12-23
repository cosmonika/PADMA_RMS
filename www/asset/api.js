'use strict';

const PADMA_REMOTE_ORIGIN = 'https://padma.cosmonika.com';
const PADMA_FALLBACK_TZ = 'Asia/Kolkata';

function isValidTimeZone(tz) {
  if (!tz || typeof tz !== 'string') return false;
  const s = tz.trim();
  if (!s) return false;
  if (/^[+-](?:[01]\d|2[0-3]):[0-5]\d$/.test(s)) return true;
  try {
    Intl.DateTimeFormat('en-US', { timeZone: s });
    return true;
  } catch (e) {
    return false;
  }
}

function resolveServerUrl(relPath) {
  try {
    const host = (window.location && window.location.hostname) || '';
    if (host === 'padma.cosmonika.com') {
      return relPath;
    }
  } catch (e) {}
  const clean = String(relPath || '').replace(/^\/+/, '');
  return PADMA_REMOTE_ORIGIN + '/' + clean;
}
window.resolveServerUrl = resolveServerUrl;

function getClientTimezone() {
  try {
    if (window.PadmaTZ && typeof window.PadmaTZ.get === 'function') {
      const tz = String(window.PadmaTZ.get() || '').trim();
      if (isValidTimeZone(tz)) return tz;
    }
  } catch (e) {}

  try {
    const autoRaw = localStorage.getItem('padma_tz_auto');
    const autoEnabled = !(autoRaw === '0' || autoRaw === 'false');
    if (autoEnabled && typeof Intl !== 'undefined' && typeof Intl.DateTimeFormat === 'function') {
      const sysTz = String(Intl.DateTimeFormat().resolvedOptions().timeZone || '').trim();
      if (isValidTimeZone(sysTz)) return sysTz;
    }
  } catch (e) {}

  try {
    const saved = String(localStorage.getItem('padma_tz') || '').trim();
    if (isValidTimeZone(saved)) return saved;
  } catch (e) {}

  try {
    if (typeof Intl !== 'undefined' && typeof Intl.DateTimeFormat === 'function') {
      const sysTz = String(Intl.DateTimeFormat().resolvedOptions().timeZone || '').trim();
      if (isValidTimeZone(sysTz)) return sysTz;
    }
  } catch (e) {}

  return PADMA_FALLBACK_TZ;
}

function getTimezoneAutoFlag() {
  try {
    if (window.PadmaTZ && typeof window.PadmaTZ.isAuto === 'function') {
      return !!window.PadmaTZ.isAuto();
    }
  } catch (e) {}
  try {
    const raw = localStorage.getItem('padma_tz_auto');
    if (raw === '0' || raw === 'false') return false;
    if (raw === '1' || raw === 'true') return true;
  } catch (e) {}
  return true;
}

async function parseJsonResponse(res) {
  let raw = '';
  try {
    raw = await res.text();
  } catch (e) {
    throw new Error('Network error — unable to read server response');
  }
  const trimmed = String(raw || '').trim();
  if (!trimmed) {
    throw new Error('Server returned HTTP ' + res.status + ' with empty body');
  }
  try {
    return JSON.parse(trimmed);
  } catch (e) {
    const snippet = trimmed.replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 120);
    throw new Error(
      snippet
        ? ('Server error (HTTP ' + res.status + '): ' + snippet)
        : ('Invalid server response (HTTP ' + res.status + ')')
    );
  }
}

const API = {
  base: 'api.php',
  token: null,
  tzHeaderSupported: null,

  loadToken() {
    try { this.token = localStorage.getItem('padma_token') || null; } catch (e) { this.token = null; }
  },
  saveToken(t) {
    this.token = t;
    try { localStorage.setItem('padma_token', t); } catch (e) {}
  },
  clearToken() {
    this.token = null;
    try { localStorage.removeItem('padma_token'); } catch (e) {}
  },

  async _postJson(url, payload, extraHeaders) {
    const headers = Object.assign({ 'Content-Type': 'application/json' }, extraHeaders || {});
    return fetch(url, {
      method: 'POST',
      headers,
      body: JSON.stringify(payload || {}),
      credentials: 'omit'
    });
  },

  async call(endpoint, data, opts) {
    opts = opts || {};
    const tz = getClientTimezone();
    const autoTz = getTimezoneAutoFlag();
    const method = opts.method || 'POST';

    let url = resolveServerUrl(this.base) + '?endpoint=' + encodeURIComponent(endpoint);
    if (method === 'GET') {
      url += '&tz=' + encodeURIComponent(tz);
    }

    const baseHeaders = {};
    if (this.token) baseHeaders['Authorization'] = 'Bearer ' + this.token;

    let body;
    if (opts.form && data instanceof FormData) {
      if (!data.has('timezone')) data.append('timezone', tz);
      if (!data.has('autoTimezone')) data.append('autoTimezone', autoTz ? '1' : '0');
      body = data;
    } else if (method === 'GET') {
      body = null;
    } else {
      baseHeaders['Content-Type'] = 'application/json';
      body = JSON.stringify(Object.assign({ timezone: tz, autoTimezone: autoTz }, data || {}));
    }

    const sendRequest = async (withTzHeader) => {
      const headers = Object.assign({}, baseHeaders);
      if (withTzHeader) headers['X-Timezone'] = tz;
      return fetch(url, {
        method,
        headers,
        body,
        credentials: 'omit'
      });
    };

    let res;
    const includeHeader = this.tzHeaderSupported !== false;
    try {
      res = await sendRequest(includeHeader);
      if (includeHeader && (res.status === 400 || res.status === 403 || res.status === 404)) {
        const probe = await res.clone().text();
        if (/header|cors|timezone/i.test(probe)) {
          this.tzHeaderSupported = false;
          res = await sendRequest(false);
        }
      }
    } catch (e) {
      if (includeHeader) {
        this.tzHeaderSupported = false;
        try {
          res = await sendRequest(false);
        } catch (e2) {
          throw new Error('Network error — check your connection');
        }
      } else {
        throw new Error('Network error — check your connection');
      }
    }

    if (res.status === 401) {
      this.clearToken();
      try { localStorage.removeItem('padma_staff_session'); } catch (e) {}
      if (typeof Auth !== 'undefined' && typeof Auth.showOverlay === 'function') {
        Auth.showOverlay();
      }
      throw new Error('Session expired. Please log in again.');
    }

    const json = await parseJsonResponse(res);
    if (!json || json.ok !== true) {
      throw new Error((json && json.message) || 'Request failed');
    }
    return json.data;
  },

  async staffLogin(staffLoginId, mobile) {
    const url = resolveServerUrl(this.base) + '?endpoint=staff.login';
    let res;
    try {
      res = await this._postJson(url, {
        staffLoginId,
        mobile,
        timezone: getClientTimezone(),
        autoTimezone: getTimezoneAutoFlag()
      });
    } catch (e) {
      throw new Error('Network error — check your connection');
    }
    const json = await parseJsonResponse(res);
    if (!res.ok || !json || json.ok !== true) {
      throw new Error((json && json.message) || 'Invalid Staff ID or mobile number');
    }
    if (json.data && json.data.token) {
      this.saveToken(json.data.token);
    }
    return json.data;
  },

  async selfRegister(payload) {
    const url = resolveServerUrl('auth.php?action=self-register');
    const bodyData = Object.assign(
      { timezone: getClientTimezone(), autoTimezone: getTimezoneAutoFlag() },
      payload || {}
    );
    let res;
    try {
      res = await this._postJson(url, bodyData);
    } catch (e) {
      throw new Error('Network error — check your connection');
    }
    const json = await parseJsonResponse(res);
    if (!res.ok || !json || json.ok !== true) {
      throw new Error((json && json.message) || 'Registration failed');
    }
    return json.data;
  },

  bootstrap() { return this.call('bootstrap', {}); },
  saveSale(sale) { return this.call('sale.create', { sale }); },
  sendSaleEmail(saleId, email) { return this.call('sale.email', { saleId, email }); },
  cancelSale(id) { return this.call('sale.cancel', { id }); },
  saveSaleReturn(saleReturn) { return this.call('sale.return', { saleReturn }); },
  saveDayClose(dayClose) { return this.call('dayclose.save', { dayClose }); },
  savePurchase(purchase) { return this.call('purchase.create', { purchase }); },
  crud(entity, op, id, data) { return this.call('crud', { entity, op, id, data: data || {} }); },
  purchasePayment(id, amount, method, reference) { return this.call('purchase.payment', { id, amount, method, reference }); },
  attendanceBulk(records) { return this.call('attendance.bulk', { records }); },
  payrollGenerate(month, year, recoverAdvances, rows) {
    return this.call('payroll.generate', {
      month,
      year,
      recoverAdvances: recoverAdvances || [],
      rows: rows || []
    });
  },
  payrollPay(id) { return this.call('payroll.pay', { id }); },
  updateSettings(shop, settings) {
    const mergedSettings = Object.assign(
      { timezone: getClientTimezone(), autoTimezone: getTimezoneAutoFlag() },
      settings || {}
    );
    return this.call('settings.update', { shop: shop || {}, settings: mergedSettings });
  },
  upload(file, purpose) {
    const fd = new FormData();
    fd.append('file', file);
    fd.append('purpose', purpose || 'logo');
    return this.call('upload', fd, { form: true });
  },
  syncChanges(since) { return this.call('sync.changes', { since }); },
  exportAll() { return this.call('export', {}); },
  notificationsList() { return this.call('notifications.list', {}); },
  ticketsList() { return this.call('tickets.list', {}); },
  ticketsCreate(subject, priority, message) { return this.call('tickets.create', { subject, priority, message }); },
  ticketsReopen(ticketId, reason) { return this.call('tickets.reopen', { ticketId, reason }); }
};

const Auth = {
  overlay: null,
  _inited: false,

  init() {
    if (this._inited) return;
    this._inited = true;
    this.overlay = document.getElementById('auth-overlay');
    const form = document.getElementById('auth-form');
    if (form) form.addEventListener('submit', e => { e.preventDefault(); this.handleLogin(); });
    const f = document.getElementById('auth-forgot');
    if (f) f.addEventListener('click', e => { e.preventDefault(); this.handleForgot(); });
  },

  _resetLoginUI() {
    const btn = document.getElementById('auth-login-btn');
    if (btn) { btn.disabled = false; btn.textContent = 'Login'; }
    const err = document.getElementById('auth-err');
    if (err) err.textContent = '';
    const sBtn = document.getElementById('staff-login-submit');
    if (sBtn) { sBtn.disabled = false; sBtn.textContent = 'Sign in as Staff'; }
    const sErr = document.getElementById('staff-login-err');
    if (sErr) sErr.textContent = '';
    const sModal = document.getElementById('staff-login-modal');
    if (sModal) sModal.classList.remove('open');
  },

  async handleLogin() {
    const sid = document.getElementById('auth-shopid').value.trim();
    const em  = document.getElementById('auth-email').value.trim();
    const pw  = document.getElementById('auth-pass').value;
    const err = document.getElementById('auth-err');
    err.textContent = '';
    const btn = document.getElementById('auth-login-btn');
    if (!sid || !em || !pw) { err.textContent = 'Please fill all fields'; return; }

    btn.disabled = true;
    btn.textContent = 'Signing in...';
    try {
      const r = await API._postJson(resolveServerUrl('auth.php?action=login'), {
        shop_id: sid,
        email: em,
        password: pw,
        timezone: getClientTimezone(),
        autoTimezone: getTimezoneAutoFlag()
      });
      const j = await parseJsonResponse(r);
      if (!j.ok) throw new Error(j.message || 'Login failed');
      try { localStorage.removeItem('padma_staff_session'); } catch (e) {}
      if (window.StaffAuth && typeof window.StaffAuth.clearSession === 'function') {
        window.StaffAuth.clearSession();
      }
      API.saveToken(j.data.token);
      document.getElementById('auth-shopid').value = '';
      document.getElementById('auth-email').value = '';
      document.getElementById('auth-pass').value = '';
      await window.bootApp();
    } catch (e) {
      err.textContent = e.message;
    } finally {
      btn.disabled = false;
      btn.textContent = 'Login';
    }
  },

  async handleForgot() {
    const sid = prompt('Enter your Shop ID (e.g. PAD-100001):');
    if (!sid) return;
    const em = prompt('Enter the registered email:');
    if (!em) return;
    try {
      const r = await API._postJson(resolveServerUrl('auth.php?action=forgot'), {
        shop_id: sid.trim(),
        email: em.trim()
      });
      const j = await parseJsonResponse(r);
      alert(j.ok ? j.data.message : (j.message || 'Request failed'));
    } catch (e) {
      alert(e.message || 'Network error');
    }
  },

  async logout() {
    const tok = API.token || '';
    API.clearToken();
    try { localStorage.removeItem('padma_staff_session'); } catch (e) {}
    if (window.StaffAuth && typeof window.StaffAuth.clearSession === 'function') {
      window.StaffAuth.clearSession();
    }
    if (window.__padma_sync_timer) { clearInterval(window.__padma_sync_timer); window.__padma_sync_timer = null; }
    document.body.classList.remove('pos-active');
    const c = document.getElementById('page-content');
    if (c) { c.classList.remove('pos-active'); c.innerHTML = ''; }
    const n = document.getElementById('nav'); if (n) n.innerHTML = '';
    const sb = document.getElementById('sidebar'); if (sb) sb.classList.remove('open');
    const am = document.getElementById('avatar-menu'); if (am) am.classList.remove('open');
    if (window.Store) Store.data = window.DEFAULTS ? window.DEFAULTS() : {};
    this.showOverlay();
    if (tok) {
      try {
        await fetch(resolveServerUrl('auth.php?action=logout'), {
          method: 'POST',
          credentials: 'omit',
          headers: { Authorization: 'Bearer ' + tok }
        });
      } catch (e) {}
    }
  },

  showOverlay() {
    this._resetLoginUI();
    const el = document.getElementById('auth-overlay');
    if (el) el.style.display = 'flex';
    document.body.style.overflow = 'hidden';
  },

  hideOverlay() {
    const el = document.getElementById('auth-overlay');
    if (el) el.style.display = 'none';
    document.body.style.overflow = '';
  },

  openRegister() {
    const m = document.getElementById('selfreg-modal');
    if (m) m.style.display = 'flex';
  },

  closeRegister() {
    const m = document.getElementById('selfreg-modal');
    if (m) m.style.display = 'none';
  }
};
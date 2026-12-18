'use strict';

const PADMA_REMOTE_ORIGIN = 'https://padma.cosmonika.com';

function resolveServerUrl(relPath){
  try {
    const host = (window.location && window.location.hostname) || '';
    if (host === 'padma.cosmonika.com'){
      return relPath;
    }
  } catch(e){}
  const clean = String(relPath || '').replace(/^\/+/, '');
  return PADMA_REMOTE_ORIGIN + '/' + clean;
}

async function parseJsonResponse(res){
  let raw = '';
  try {
    raw = await res.text();
  } catch(e){
    throw new Error('Network error — unable to read server response');
  }
  const trimmed = String(raw || '').trim();
  if (!trimmed){
    throw new Error('Server returned HTTP ' + res.status + ' with empty body');
  }
  try {
    return JSON.parse(trimmed);
  } catch(e){
    const snippet = trimmed.replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 120);
    throw new Error(snippet ? ('Server error (HTTP ' + res.status + '): ' + snippet) : ('Invalid server response (HTTP ' + res.status + ')'));
  }
}

const API = {
  base: 'api.php',
  token: null,
  loadToken(){ try{ this.token = localStorage.getItem('padma_token') || null; }catch(e){ this.token=null; } },
  saveToken(t){ this.token=t; try{ localStorage.setItem('padma_token', t); }catch(e){} },
  clearToken(){ this.token=null; try{ localStorage.removeItem('padma_token'); }catch(e){} },

  async call(endpoint, data, opts){
    opts = opts || {};
    const url = resolveServerUrl(this.base) + '?endpoint=' + encodeURIComponent(endpoint);
    const headers = {};
    if (this.token) headers['Authorization'] = 'Bearer ' + this.token;
    let body;
    if (opts.form && data instanceof FormData) body = data;
    else if (opts.method === 'GET') body = null;
    else { headers['Content-Type']='application/json'; body = JSON.stringify(data||{}); }

    let res;
    try { res = await fetch(url, { method: opts.method||'POST', headers, body, credentials:'omit' }); }
    catch(e){ throw new Error('Network error — check your connection'); }

    if (res.status === 401) {
      this.clearToken();
      try { localStorage.removeItem('padma_staff_session'); } catch(e){}
      Auth.showOverlay();
      throw new Error('Session expired. Please log in again.');
    }
    const json = await parseJsonResponse(res);
    if (!json || json.ok !== true) throw new Error((json && json.message) || 'Request failed');
    return json.data;
  },

  async staffLogin(staffLoginId, mobile){
    const url = resolveServerUrl(this.base) + '?endpoint=staff.login';
    let res;
    try {
      res = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ staffLoginId, mobile }),
        credentials: 'omit'
      });
    } catch(e){
      throw new Error('Network error — check your connection');
    }
    const json = await parseJsonResponse(res);
    if (!res.ok || !json || json.ok !== true){
      throw new Error((json && json.message) || 'Invalid Staff ID or mobile number');
    }
    if (json.data && json.data.token){
      this.saveToken(json.data.token);
    }
    return json.data;
  },

  bootstrap(){ return this.call('bootstrap', {}); },
  saveSale(sale){ return this.call('sale.create', {sale}); },
  cancelSale(id){ return this.call('sale.cancel', {id}); },
  saveSaleReturn(saleReturn){ return this.call('sale.return', {saleReturn}); },
  saveDayClose(dayClose){ return this.call('dayclose.save', {dayClose}); },
  savePurchase(purchase){ return this.call('purchase.create', {purchase}); },
  crud(entity, op, id, data){ return this.call('crud', {entity, op, id, data: data||{}}); },
  purchasePayment(id, amount, method, reference){ return this.call('purchase.payment', {id, amount, method, reference}); },
  attendanceBulk(records){ return this.call('attendance.bulk', {records}); },
  payrollGenerate(month, year, recoverAdvances, rows){ return this.call('payroll.generate', {month, year, recoverAdvances: recoverAdvances||[], rows: rows||[]}); },
  payrollPay(id){ return this.call('payroll.pay', {id}); },
  updateSettings(shop, settings){ return this.call('settings.update', {shop: shop||{}, settings: settings||{}}); },
  upload(file, purpose){ const fd = new FormData(); fd.append('file', file); fd.append('purpose', purpose||'logo'); return this.call('upload', fd, {form:true}); },
  syncChanges(since){ return this.call('sync.changes', {since}); },
  exportAll(){ return this.call('export', {}); },
};

const Auth = {
  overlay: null,
  _inited: false,
  init(){
    if (this._inited) return;
    this._inited = true;
    this.overlay = document.getElementById('auth-overlay');
    const form = document.getElementById('auth-form');
    if (form) form.addEventListener('submit', e => { e.preventDefault(); this.handleLogin(); });
    const reg = document.getElementById('auth-register-btn');
    if (reg) reg.addEventListener('click', () => this.openRegister());
    const f = document.getElementById('auth-forgot');
    if (f) f.addEventListener('click', e => { e.preventDefault(); this.handleForgot(); });
  },
  _resetLoginUI(){
    const btn = document.getElementById('auth-login-btn');
    if (btn){ btn.disabled = false; btn.textContent = 'Login'; }
    const err = document.getElementById('auth-err');
    if (err) err.textContent = '';
    const sBtn = document.getElementById('staff-login-submit');
    if (sBtn){ sBtn.disabled = false; sBtn.textContent = 'Sign in as Staff'; }
    const sErr = document.getElementById('staff-login-err');
    if (sErr) sErr.textContent = '';
    const sModal = document.getElementById('staff-login-modal');
    if (sModal) sModal.classList.remove('open');
  },
  async handleLogin(){
    const sid = document.getElementById('auth-shopid').value.trim();
    const em  = document.getElementById('auth-email').value.trim();
    const pw  = document.getElementById('auth-pass').value;
    const err = document.getElementById('auth-err'); err.textContent = '';
    const btn = document.getElementById('auth-login-btn');
    if (!sid || !em || !pw){ err.textContent='Please fill all fields'; return; }
    btn.disabled = true; btn.textContent = 'Signing in...';
    try {
      const r = await fetch(resolveServerUrl('auth.php?action=login'), {
        method:'POST',
        headers:{'Content-Type':'application/json'},
        credentials:'omit',
        body: JSON.stringify({shop_id:sid, email:em, password:pw})
      });
      const j = await parseJsonResponse(r);
      if (!j.ok) throw new Error(j.message || 'Login failed');
      try { localStorage.removeItem('padma_staff_session'); } catch(e){}
      if (window.StaffAuth && typeof window.StaffAuth.clearSession === 'function'){
        window.StaffAuth.clearSession();
      }
      API.saveToken(j.data.token);
      document.getElementById('auth-shopid').value='';
      document.getElementById('auth-email').value='';
      document.getElementById('auth-pass').value='';
      await window.bootApp();
    } catch(e){
      err.textContent = e.message;
    } finally {
      btn.disabled = false;
      btn.textContent = 'Login';
    }
  },
  async handleForgot(){
    const sid = prompt('Enter your Shop ID (e.g. PAD-100001):'); if (!sid) return;
    const em = prompt('Enter the registered email:'); if (!em) return;
    try {
      const r = await fetch(resolveServerUrl('auth.php?action=forgot'), {
        method:'POST',
        headers:{'Content-Type':'application/json'},
        credentials:'omit',
        body: JSON.stringify({shop_id:sid.trim(), email:em.trim()})
      });
      const j = await parseJsonResponse(r);
      alert(j.ok ? j.data.message : (j.message || 'Request failed'));
    } catch(e){ alert(e.message || 'Network error'); }
  },
  async logout(){
    const tok = API.token || '';
    API.clearToken();
    try { localStorage.removeItem('padma_staff_session'); } catch(e){}
    if (window.StaffAuth && typeof window.StaffAuth.clearSession === 'function'){
      window.StaffAuth.clearSession();
    }
    if (window.__padma_sync_timer){ clearInterval(window.__padma_sync_timer); window.__padma_sync_timer = null; }
    document.body.classList.remove('pos-active');
    const c = document.getElementById('page-content');
    if (c){ c.classList.remove('pos-active'); c.innerHTML=''; }
    const n = document.getElementById('nav'); if (n) n.innerHTML='';
    const sb = document.getElementById('sidebar'); if (sb) sb.classList.remove('open');
    const am = document.getElementById('avatar-menu'); if (am) am.classList.remove('open');
    if (window.Store) Store.data = window.DEFAULTS ? window.DEFAULTS() : {};
    this.showOverlay();
    if (tok){
      try {
        await fetch(resolveServerUrl('auth.php?action=logout'), {
          method:'POST',
          credentials:'omit',
          headers:{'Authorization':'Bearer '+tok}
        });
      } catch(e){}
    }
  },
  showOverlay(){
    this._resetLoginUI();
    const el = document.getElementById('auth-overlay');
    if (el) el.style.display='flex';
    document.body.style.overflow='hidden';
  },
  hideOverlay(){
    const el = document.getElementById('auth-overlay');
    if (el) el.style.display='none';
    document.body.style.overflow='';
  },

  openRegister(){
    const m = document.getElementById('reg-modal'); if (m) m.style.display='flex';
    this._resetReg(); this._bindReg();
  },
  closeRegister(){ const m = document.getElementById('reg-modal'); if (m) m.style.display='none'; },
  _resetReg(){
    document.getElementById('reg-step1').style.display='';
    document.getElementById('reg-step2').style.display='none';
    document.getElementById('reg-shopid').value='';
    document.getElementById('reg-pass1').value='';
    document.getElementById('reg-pass2').value='';
    document.getElementById('reg-err').textContent='';
    document.getElementById('reg-info').textContent='';
    document.querySelectorAll('.reg-tab').forEach(t => t.classList.toggle('active', t.dataset.tab === 'have'));
    document.getElementById('reg-panel-have').style.display='';
    document.getElementById('reg-panel-buy').style.display='none';
  },
  _bindReg(){
    document.querySelectorAll('.reg-tab').forEach(t => {
      t.onclick = () => {
        document.querySelectorAll('.reg-tab').forEach(x => x.classList.remove('active'));
        t.classList.add('active');
        document.getElementById('reg-panel-have').style.display = t.dataset.tab==='have'?'':'none';
        document.getElementById('reg-panel-buy').style.display  = t.dataset.tab==='buy'?'':'none';
      };
    });
    document.getElementById('reg-close').onclick = () => this.closeRegister();
    document.getElementById('reg-backdrop').onclick = () => this.closeRegister();
    document.getElementById('reg-continue').onclick = async () => {
      const sid = document.getElementById('reg-shopid').value.trim();
      const err = document.getElementById('reg-err'); err.textContent='';
      if (!sid){ err.textContent='Enter your Shop ID'; return; }
      try {
        const r = await fetch(resolveServerUrl('auth.php?action=check-shop'), {
          method:'POST',
          headers:{'Content-Type':'application/json'},
          credentials:'omit',
          body: JSON.stringify({shop_id: sid})
        });
        const j = await parseJsonResponse(r);
        if (!j.ok) throw new Error(j.message || 'Invalid Shop ID');
        if (j.data.has_password) { err.textContent = 'Password already set. Use login or Forgot password.'; return; }
        document.getElementById('reg-info').textContent = 'Shop: '+j.data.shop_name+' · Email: '+j.data.email_masked+' · Mobile: '+j.data.mobile_masked;
        document.getElementById('reg-step1').style.display='none';
        document.getElementById('reg-step2').style.display='';
        document.getElementById('reg-step2').dataset.shopId = sid;
        document.getElementById('reg-pass1').focus();
      } catch(e){ err.textContent = e.message; }
    };
    document.getElementById('reg-save').onclick = async () => {
      const s2 = document.getElementById('reg-step2'); const sid = s2.dataset.shopId;
      const p1 = document.getElementById('reg-pass1').value, p2 = document.getElementById('reg-pass2').value;
      const err = document.getElementById('reg-err'); err.textContent='';
      if (p1.length < 8){ err.textContent='Password must be at least 8 characters'; return; }
      if (p1 !== p2){ err.textContent='Passwords do not match'; return; }
      try {
        const r = await fetch(resolveServerUrl('auth.php?action=set-password'), {
          method:'POST',
          headers:{'Content-Type':'application/json'},
          credentials:'omit',
          body: JSON.stringify({shop_id: sid, password:p1, password2:p2})
        });
        const j = await parseJsonResponse(r);
        if (!j.ok) throw new Error(j.message || 'Failed');
        this.closeRegister();
        document.getElementById('auth-shopid').value = sid;
        document.getElementById('auth-pass').focus();
        alert('Password set. You can now log in.');
      } catch(e){ err.textContent = e.message; }
    };
  },
};

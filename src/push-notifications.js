\'use strict\';

/**
 * PADMA RMS — Instant Foreground + Native Background Notifications & Daily 9:00 AM Report
 *
 * - Requests Android 13+ notification permission once
 * - Registers "View" and "Close" action buttons on EVERY notification
 * - Syncs auth token & seen IDs to Native Android Background Poller so notifications
 *   fire even when the app is closed / swiped away
 * - Notifies on:
 *     • System Admin Notifications (instant push)
 *     • New Sales (single or batch summary)
 *     • Low Stock & Out of Stock alerts (auto-resets on restock)
 *     • Overdue & Due-Today Tasks (local timezone)
 *     • Salary / Payroll Settlements & Generation
 *     • New Expenses & Salary Advances
 *     • New Purchases
 *     • File Exports / Backups (tap View to open file)
 *     • Daily 9:00 AM Yesterday's Sales Report (tap View to download CSV)
 */

(function () {
  const isNative = window.Capacitor &&
                   typeof window.Capacitor.isNativePlatform === 'function' &&
                   window.Capacitor.isNativePlatform();
  if (!isNative) return;

  const LN = window.Capacitor.Plugins && window.Capacitor.Plugins.LocalNotifications;
  if (!LN) {
    console.warn('[notify] LocalNotifications plugin not available');
    return;
  }

  const CHANNEL_ID = 'padma_default';
  const ACTION_TYPE_ID = 'PADMA_ACTIONS';
  const DAILY_REPORT_ID = 9000900;
  const SEED_FLAG = 'padma_notif_seeded_v3';

  // ---- Local Date Helpers (never UTC) ----
  function localDateStr(d) {
    if (!(d instanceof Date)) d = new Date(d);
    if (isNaN(d.getTime())) return '';
    const y = d.getFullYear();
    const m = String(d.getMonth() + 1).padStart(2, '0');
    const day = String(d.getDate()).padStart(2, '0');
    return y + '-' + m + '-' + day;
  }

  function yesterdayDateStr() {
    const d = new Date();
    d.setDate(d.getDate() - 1);
    return localDateStr(d);
  }

  // ---- Permission ----
  async function ensurePermission() {
    try {
      const perm = await LN.checkPermissions();
      if (perm.display === 'granted') return true;
      const req = await LN.requestPermissions();
      return req.display === 'granted';
    } catch (e) {
      console.warn('[notify] permission check failed:', e.message);
      return false;
    }
  }

  // ---- Action Buttons ("View" and "Close") ----
  async function registerActions() {
    try {
      await LN.registerActionTypes({
        types: [
          {
            id: ACTION_TYPE_ID,
            actions: [
              { id: 'view', title: 'View', foreground: true },
              { id: 'close', title: 'Close', destructive: true }
            ]
          }
        ]
      });
    } catch (e) {
      console.warn('[notify] registerActionTypes failed:', e.message);
    }
  }

  // ---- Persistent Seen Tracking (shared with Native Android Background Poller) ----
  function seen(key) {
    try {
      const raw = localStorage.getItem('padma_seen_' + key);
      const parsed = raw ? JSON.parse(raw) : {};
      return (parsed && typeof parsed === 'object') ? parsed : {};
    } catch (e) {
      return {};
    }
  }

  function saveSeenMap(key, map) {
    try {
      const entries = Object.entries(map)
        .sort(function (a, b) { return (b[1] || 0) - (a[1] || 0); })
        .slice(0, 1500);
      localStorage.setItem('padma_seen_' + key, JSON.stringify(Object.fromEntries(entries)));
    } catch (e) {}
  }

  function pushSeenToNative(key, ids) {
    try {
      if (window.PadmaNativePrint && typeof window.PadmaNativePrint.markSeenNative === 'function' && ids && ids.length) {
        window.PadmaNativePrint.markSeenNative(String(key), JSON.stringify(ids.map(String)));
      }
    } catch (e) {}
  }

  function markSeen(key, ids) {
    if (!ids || !ids.length) return;
    const m = seen(key);
    const now = Date.now();
    ids.forEach(function (id) {
      if (id != null && id !== '') m[String(id)] = now;
    });
    saveSeenMap(key, m);
    pushSeenToNative(key, ids);
  }

  function unmarkSeen(key, ids) {
    if (!ids || !ids.length) return;
    const m = seen(key);
    let changed = false;
    ids.forEach(function (id) {
      if (m[String(id)]) {
        delete m[String(id)];
        changed = true;
      }
    });
    if (changed) saveSeenMap(key, m);
    try {
      if (window.PadmaNativePrint && typeof window.PadmaNativePrint.unmarkSeenNative === 'function') {
        window.PadmaNativePrint.unmarkSeenNative(String(key), JSON.stringify(ids.map(String)));
      }
    } catch (e) {}
  }

  // Sync auth token & currency to Native Android Background Service
  function syncNativeBackgroundConfig() {
    try {
      if (!window.PadmaNativePrint || typeof window.PadmaNativePrint.configureBackgroundSync !== 'function') return;
      const tok = (window.API && API.token) || localStorage.getItem('padma_token') || '';
      const sym = (window.Store && Store.data && Store.data.shop && Store.data.shop.currencySymbol) || '₹';
      window.PadmaNativePrint.configureBackgroundSync(String(tok), String(sym));
    } catch (e) {}
  }

  // Stable positive 31-bit integer ID for Android NotificationManager
  function hashId(str) {
    let h = 0;
    const s = String(str || '');
    for (let i = 0; i < s.length; i++) {
      h = ((h << 5) - h + s.charCodeAt(i)) | 0;
    }
    return (h & 0x7fffffff) || 1;
  }

  function money(n) {
    const num = Number(n || 0);
    const sym = (window.Store && Store.data && Store.data.shop && Store.data.shop.currencySymbol) || '₹';
    return sym + num.toLocaleString('en-IN', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2
    });
  }

  // ---- Fire a Single Notification with View & Close Buttons ----
  async function notify(title, body, data, customId) {
    let id;
    if (typeof title === 'number') {
      id = title;
      title = body;
      body = data;
      data = customId || {};
    } else {
      id = customId || hashId(title + '|' + body + '|' + Math.floor(Date.now() / 2000));
    }

    try {
      await LN.schedule({
        notifications: [
          {
            id: id,
            title: String(title || 'PADMA RMS'),
            body: String(body || ''),
            smallIcon: 'ic_stat_padma',
            iconColor: '#6366f1',
            actionTypeId: ACTION_TYPE_ID,
            schedule: { at: new Date(Date.now() + 100) },
            extra: data || {},
            channelId: CHANNEL_ID
          }
        ]
      });
    } catch (e) {
      console.warn('[notify] schedule failed:', e.message);
    }
  }

  // ---- Android 8+ Notification Channel ----
  async function ensureChannel() {
    try {
      await LN.createChannel({
        id: CHANNEL_ID,
        name: 'PADMA Alerts',
        description: 'Sales, stock, admin alerts, payroll, expenses, tasks & daily reports',
        importance: 4,
        visibility: 1,
        vibration: true,
        lights: true,
        lightColor: '#6366f1'
      });
    } catch (e) {}
  }

  // ---- Schedule Next-Day 9:00 AM Daily Sales Report ----
  async function scheduleDaily9AMReport() {
    try {
      const now = new Date();
      const target = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 9, 0, 0, 0);
      if (target.getTime() <= now.getTime()) {
        target.setDate(target.getDate() + 1);
      }

      try {
        await LN.cancel({ notifications: [{ id: DAILY_REPORT_ID }] });
      } catch (e) {}

      await LN.schedule({
        notifications: [
          {
            id: DAILY_REPORT_ID,
            title: 'Daily Sales Report Ready',
            body: "Yesterday's sales & profit report is ready. Tap View to download CSV.",
            smallIcon: 'ic_stat_padma',
            iconColor: '#6366f1',
            actionTypeId: ACTION_TYPE_ID,
            schedule: {
              at: target,
              repeats: true,
              every: 'day',
              allowWhileIdle: true
            },
            extra: {
              action: 'daily_report',
              route: 'analytics'
            },
            channelId: CHANNEL_ID
          }
        ]
      });
    } catch (e) {
      console.warn('[notify] daily 9AM schedule failed:', e.message);
    }
  }

  // ---- Poll System Admin Notifications (instant push when admin sends one) ----
  async function pollAdminNotifications(seedOnly) {
    if (!window.API || !API.token || typeof API.notificationsList !== 'function') return;
    try {
      const res = await API.notificationsList();
      const list = (res && Array.isArray(res.notifications)) ? res.notifications : [];
      if (!list.length) return;
      const seenAdmin = seen('admin_notifs');
      if (seedOnly) {
        markSeen('admin_notifs', list.map(function (n) { return n.id; }));
        return;
      }
      const fresh = list.filter(function (n) {
        return n && n.id != null && !seenAdmin[String(n.id)];
      });
      if (fresh.length) {
        markSeen('admin_notifs', fresh.map(function (n) { return n.id; }));
        fresh.slice(0, 5).forEach(function (n) {
          notify(
            n.title || 'Admin Announcement',
            n.message || '',
            { route: 'dashboard', adminNotifId: n.id },
            hashId('admin_notif_' + n.id)
          );
        });
      }
    } catch (e) {}
  }

  // ---- Seed Baseline Once So Existing History Never Spams ----
  function seedBaselineIfNeeded() {
    if (!window.Store || !Store.data || !Store.data.serverTime) return false;
    syncNativeBackgroundConfig();
    try {
      if (localStorage.getItem(SEED_FLAG) === '1') return true;
    } catch (e) {}

    const D = Store.data;
    markSeen('sales', (D.sales || []).map(function (s) { return s.id; }));
    markSeen('purchases', (D.purchases || []).map(function (p) { return p.id; }));
    markSeen('expenses', (D.expenses || []).map(function (e) { return e.id; }));

    const paidPayroll = (D.payroll || []).filter(function (p) { return p.status === 'paid'; });
    const genPayroll = (D.payroll || []).filter(function (p) { return p.status !== 'paid'; });
    markSeen('payroll_paid', paidPayroll.map(function (p) { return p.id; }));
    markSeen('payroll_gen', genPayroll.map(function (p) { return p.id; }));

    const lowItems = (D.products || []).filter(function (p) {
      return p.status !== 'archived' && Number(p.stock || 0) <= Number(p.minStock || 0);
    });
    markSeen('lowstock', lowItems.map(function (p) { return p.id; }));

    const today = localDateStr(new Date());
    const taskAlerts = (D.tasks || []).filter(function (t) {
      return t.status !== 'Completed' && t.status !== 'Cancelled' && t.dueDate && t.dueDate <= today;
    });
    markSeen('tasks', taskAlerts.map(function (t) { return t.id + '_' + t.dueDate; }));

    pollAdminNotifications(true);

    try {
      localStorage.setItem(SEED_FLAG, '1');
    } catch (e) {}
    return true;
  }

  // ---- Scan for New Events (Only Unseen Items) ----
  let scanning = false;
  function scanAndNotify() {
    if (scanning) return;
    if (!window.Store || !Store.data || !Store.data.serverTime) return;
    if (!seedBaselineIfNeeded()) return;

    scanning = true;
    try {
      syncNativeBackgroundConfig();
      const D = Store.data;

      // 1. New Sales
      const seenSales = seen('sales');
      const newSales = (D.sales || []).filter(function (s) {
        return s.id && s.invoiceNo && s.status !== 'cancelled' && !seenSales[String(s.id)];
      });
      if (newSales.length) {
        markSeen('sales', newSales.map(function (s) { return s.id; }));
        if (newSales.length <= 3) {
          newSales.forEach(function (s) {
            notify(
              'New Sale · ' + s.invoiceNo,
              (s.customerName || 'Walk-in') + ' · ' + money(s.total),
              { route: 'sales', saleId: s.id },
              hashId('sale_' + s.id)
            );
          });
        } else {
          const batchTotal = newSales.reduce(function (acc, s) { return acc + (Number(s.total) || 0); }, 0);
          notify(
            newSales.length + ' New Sales Synced',
            'Total revenue: ' + money(batchTotal),
            { route: 'sales' },
            hashId('sales_batch_' + newSales[0].id)
          );
        }
      }

      // 2. Low Stock & Out of Stock (auto-clears if restocked)
      const seenLow = seen('lowstock');
      const restockedIds = [];
      const newLow = [];
      (D.products || []).forEach(function (p) {
        if (!p.id || p.status === 'archived') return;
        const stock = Number(p.stock || 0);
        const min = Number(p.minStock || 0);
        if (stock <= min) {
          if (!seenLow[String(p.id)]) newLow.push(p);
        } else if (seenLow[String(p.id)]) {
          restockedIds.push(p.id);
        }
      });
      if (restockedIds.length) unmarkSeen('lowstock', restockedIds);
      if (newLow.length) {
        markSeen('lowstock', newLow.map(function (p) { return p.id; }));
        newLow.slice(0, 3).forEach(function (p) {
          const stock = Number(p.stock || 0);
          notify(
            stock <= 0 ? 'Out of Stock Alert' : 'Low Stock Alert',
            p.name + ' · ' + stock + ' ' + (p.unit || 'pcs') + ' left',
            { route: 'inventory', id: p.id },
            hashId('low_' + p.id)
          );
        });
      }

      // 3. Overdue & Due-Today Tasks (local date)
      const today = localDateStr(new Date());
      const seenTasks = seen('tasks');
      const alertTasks = (D.tasks || []).filter(function (t) {
        if (!t.id || t.status === 'Completed' || t.status === 'Cancelled' || !t.dueDate) return false;
        const key = String(t.id) + '_' + t.dueDate;
        return t.dueDate <= today && !seenTasks[key];
      });
      if (alertTasks.length) {
        markSeen('tasks', alertTasks.map(function (t) { return String(t.id) + '_' + t.dueDate; }));
        alertTasks.slice(0, 3).forEach(function (t) {
          const isOverdue = t.dueDate < today;
          notify(
            isOverdue ? 'Task Overdue' : 'Task Due Today',
            t.title + (t.priority ? ' · ' + t.priority : ''),
            { route: 'tasks', id: t.id },
            hashId('task_' + t.id + '_' + t.dueDate)
          );
        });
      }

      // 4. Salary / Payroll Settled & Generated
      const seenPaid = seen('payroll_paid');
      const newlyPaid = (D.payroll || []).filter(function (p) {
        return p.id && p.status === 'paid' && !seenPaid[String(p.id)];
      });
      if (newlyPaid.length) {
        markSeen('payroll_paid', newlyPaid.map(function (p) { return p.id; }));
        newlyPaid.slice(0, 3).forEach(function (p) {
          const staffObj = (D.staff || []).find(function (s) { return String(s.id) === String(p.staffId); });
          const name = staffObj ? staffObj.name : (p.staffName || 'Employee');
          const amt = Number(p.netPay || p.net || 0);
          notify(
            'Salary Settled · ' + name,
            money(amt) + ' paid',
            { route: 'payroll', id: p.id },
            hashId('pay_paid_' + p.id)
          );
        });
      }

      const seenGen = seen('payroll_gen');
      const newlyGen = (D.payroll || []).filter(function (p) {
        return p.id && p.status !== 'paid' && !seenGen[String(p.id)];
      });
      if (newlyGen.length) {
        markSeen('payroll_gen', newlyGen.map(function (p) { return p.id; }));
        const totalNet = newlyGen.reduce(function (acc, p) { return acc + (Number(p.netPay || p.net || 0)); }, 0);
        notify(
          'Payroll Generated',
          newlyGen.length + ' staff salary pending · ' + money(totalNet),
          { route: 'payroll' },
          hashId('pay_gen_' + newlyGen[0].id)
        );
      }

      // 5. New Expenses & Salary Advances
      const seenExp = seen('expenses');
      const newExp = (D.expenses || []).filter(function (e) {
        return e.id && e.category !== 'Salary' && !seenExp[String(e.id)];
      });
      if (newExp.length) {
        markSeen('expenses', newExp.map(function (e) { return e.id; }));
        newExp.slice(0, 3).forEach(function (e) {
          notify(
            'New Expense · ' + (e.category || 'General'),
            (e.description || e.category || 'Expense') + ' · ' + money(e.amount),
            { route: 'expenses', id: e.id },
            hashId('exp_' + e.id)
          );
        });
      }

      // 6. New Purchases
      const seenPur = seen('purchases');
      const newPur = (D.purchases || []).filter(function (p) {
        return p.id && !seenPur[String(p.id)];
      });
      if (newPur.length) {
        markSeen('purchases', newPur.map(function (p) { return p.id; }));
        newPur.slice(0, 3).forEach(function (p) {
          notify(
            'New Purchase · ' + (p.invoiceNo || ''),
            (p.supplierName || 'Supplier') + ' · ' + money(p.total),
            { route: 'purchases', id: p.id },
            hashId('pur_' + p.id)
          );
        });
      }

      // 7. System Admin Notifications
      pollAdminNotifications(false);
    } finally {
      scanning = false;
    }
  }

  // ---- Handle "View" & "Close" Button Taps ----
  LN.addListener('localNotificationActionPerformed', async function (ev) {
    const actionId = ev.actionId || 'tap';
    const notif = ev.notification || {};
    const extra = notif.extra || {};

    if (notif.id != null) {
      try {
        await LN.removeDeliveredNotifications({ notifications: [{ id: notif.id }] });
      } catch (e) {}
    }

    if (actionId === 'close') {
      return;
    }

    if (extra.action === 'open_file') {
      if (extra.uri && window.PadmaNativePrint && typeof window.PadmaNativePrint.openSavedFile === 'function') {
        window.PadmaNativePrint.openSavedFile(extra.uri, extra.mimeType || 'text/csv');
      }
      return;
    }

    if (extra.action === 'daily_report') {
      const reportDate = extra.reportDate || yesterdayDateStr();
      if (window.__padmaBootReady && typeof window.downloadDailySalesReport === 'function') {
        if (typeof window.navigate === 'function') window.navigate('analytics');
        setTimeout(function () {
          window.downloadDailySalesReport(reportDate);
        }, 200);
      } else {
        window.__padmaPendingNotif = { action: 'daily_report', reportDate: reportDate, route: 'analytics' };
      }
      return;
    }

    if (extra.route) {
      if (window.__padmaBootReady && typeof window.navigate === 'function') {
        window.navigate(extra.route);
      } else {
        window.__padmaPendingNotif = { route: extra.route, id: extra.id };
      }
    }
  });

  // ---- Boot ----
  async function boot() {
    const ok = await ensurePermission();
    if (!ok) {
      console.warn('[notify] notification permission denied by user');
      return;
    }
    await ensureChannel();
    await registerActions();
    await scheduleDaily9AMReport();

    window.PadmaNotify = notify;
    window.PadmaScanNotifications = scanAndNotify;

    syncNativeBackgroundConfig();

    window.addEventListener('padma-boot-ready', scanAndNotify);
    window.addEventListener('padma-data-synced', scanAndNotify);
    window.addEventListener('padma-sale-completed', scanAndNotify);

    if (window.__padmaBootReady) {
      scanAndNotify();
    }
    setInterval(scanAndNotify, 20000);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot);
  } else {
    boot();
  }
})();

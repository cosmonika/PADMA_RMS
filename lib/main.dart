import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:usb_serial/usb_serial.dart';

// ============================================================================
// PADMA RMS — UNIVERSAL FLUTTER EDITION (Android, Windows, Web)
// Matches `www/asset/api.js`:
//   - `api.php?endpoint=<name>` with `{ ok: true, data: ... }`
//   - `auth.php?action=login|check-shop|set-password|forgot|logout`
// ============================================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  await LocalNotificationService.instance.init();
  await PadmaStore.instance.init();
  runApp(const PadmaRmsApp());
}

// ============================================================================
// 1. DESIGN SYSTEM & PALETTE
// ============================================================================
class PadmaTheme {
  static const Color primary = Color(0xFF6366F1);
  static const Color primaryDark = Color(0xFF4F46E5);
  static const Color primarySoft = Color(0xFFEEF2FF);
  static const Color success = Color(0xFF10B981);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoSoft = Color(0xFFDBEAFE);

  static const List<List<Color>> pastels = [
    [Color(0xFFE9DFFF), Color(0xFF7C3AED)],
    [Color(0xFFDCEBFF), Color(0xFF2563EB)],
    [Color(0xFFD9F3E5), Color(0xFF059669)],
    [Color(0xFFFFE3D5), Color(0xFFEA580C)],
    [Color(0xFFF8DFEA), Color(0xFFDB2777)],
    [Color(0xFFFFF0C2), Color(0xFFA16207)],
    [Color(0xFFD7F2F0), Color(0xFF0891B2)],
    [Color(0xFFE8E2FA), Color(0xFF7C3AED)],
    [Color(0xFFF8D8D2), Color(0xFFDC2626)],
    [Color(0xFFDFEBDD), Color(0xFF16A34A)],
  ];

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        primary: primary,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE5E8EE)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF111827),
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF3F5F9),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE5E8EE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE5E8EE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF818CF8),
        brightness: Brightness.dark,
        primary: const Color(0xFF818CF8),
        surface: const Color(0xFF15181E),
      ),
      scaffoldBackgroundColor: const Color(0xFF0D0F13),
      cardTheme: CardThemeData(
        color: const Color(0xFF15181E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF252B36)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF15181E),
        foregroundColor: Color(0xFFE7E9EE),
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1B1F27),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF252B36)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF252B36)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF818CF8), width: 1.5),
        ),
      ),
    );
  }
}

// ============================================================================
// 2. HELPERS & FORMATTERS
// ============================================================================
String uid([String prefix = 'id']) {
  final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
  final rnd = (10000 + math.Random().nextInt(89999)).toRadixString(36);
  return '${prefix}_$ts$rnd';
}

String todayISO() => DateFormat('yyyy-MM-dd').format(DateTime.now());
String nowISO() => DateTime.now().toUtc().toIso8601String();

String fmtDate(dynamic d) {
  if (d == null || d.toString().isEmpty) return '—';
  final dt = DateTime.tryParse(d.toString());
  if (dt == null) return d.toString();
  return DateFormat('dd MMM yyyy').format(dt.toLocal());
}

String fmtDateTime(dynamic d) {
  if (d == null || d.toString().isEmpty) return '—';
  final dt = DateTime.tryParse(d.toString());
  if (dt == null) return d.toString();
  return DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());
}

String fmtMoney(num? n, [String sym = '₹']) {
  final v = (n ?? 0).toDouble();
  return '$sym${NumberFormat('#,##,##0.00', 'en_IN').format(v)}';
}

String fmtMoneyK(num? n, [String sym = '₹']) {
  final v = (n ?? 0).toDouble();
  final a = v.abs();
  if (a >= 1e7) return '$sym${(v / 1e7).toStringAsFixed(2)}Cr';
  if (a >= 1e5) return '$sym${(v / 1e5).toStringAsFixed(2)}L';
  if (a >= 1e3) return '$sym${(v / 1e3).toStringAsFixed(1)}K';
  return '$sym${v.toStringAsFixed(0)}';
}

double toD(dynamic v, [double fallback = 0.0]) {
  if (v == null) return fallback;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? fallback;
}

int toI(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

// ============================================================================
// 3. LOCAL PUSH NOTIFICATIONS SERVICE
// ============================================================================
class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );
      await _plugin.initialize(settings);
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.requestNotificationsPermission();
      }
      _ready = true;
    } catch (_) {}
  }

  Future<void> notify(String title, String body) async {
    if (kIsWeb || !_ready) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'padma_rms_alerts',
          'PADMA RMS Alerts',
          channelDescription: 'Stock alerts, sales receipts and sync updates',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        details,
      );
    } catch (_) {}
  }
}

// ============================================================================
// 4. NATIVE HARDWARE BRIDGE (Bluetooth Thermal + USB Serial + Local Files)
// ============================================================================
class HardwareService {
  HardwareService._();
  static final HardwareService instance = HardwareService._();

  Future<List<BluetoothInfo>> getPairedBluetoothPrinters() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return [];
    try {
      final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      if (!granted) return [];
      return await PrintBluetoothThermal.pairedBluetooths;
    } catch (_) {
      return [];
    }
  }

  Future<bool> printReceiptBluetooth({
    required String macAddress,
    required Map<String, dynamic> sale,
    required Map<String, dynamic> shop,
    required Map<String, dynamic> settings,
    bool is80mm = false,
  }) async {
    if (kIsWeb) return false;
    try {
      bool connected = await PrintBluetoothThermal.connectionStatus;
      if (!connected) {
        connected = await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
      }
      if (!connected) return false;

      final bytes = await _buildEscPosBytes(sale, shop, settings, is80mm: is80mm);
      return await PrintBluetoothThermal.writeBytes(bytes);
    } catch (_) {
      return false;
    }
  }

  Future<List<UsbDevice>> getUsbDevices() async {
    if (kIsWeb || !Platform.isAndroid) return [];
    try {
      return await UsbSerial.listDevices();
    } catch (_) {
      return [];
    }
  }

  Future<bool> printReceiptUsb({
    required UsbDevice device,
    required Map<String, dynamic> sale,
    required Map<String, dynamic> shop,
    required Map<String, dynamic> settings,
    bool is80mm = false,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    UsbPort? port;
    try {
      port = await device.create();
      if (port == null) return false;
      if (!await port.open()) return false;
      await port.setDTR(true);
      await port.setRTS(true);
      await port.setPortParameters(
        9600,
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );
      final bytes = await _buildEscPosBytes(sale, shop, settings, is80mm: is80mm);
      await port.write(Uint8List.fromList(bytes));
      await port.close();
      return true;
    } catch (_) {
      try {
        await port?.close();
      } catch (_) {}
      return false;
    }
  }

  Future<List<int>> _buildEscPosBytes(
    Map<String, dynamic> sale,
    Map<String, dynamic> shop,
    Map<String, dynamic> settings, {
    bool is80mm = false,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(is80mm ? PaperSize.mm80 : PaperSize.mm58, profile);
    List<int> bytes = [];

    bytes += generator.reset();
    bytes += generator.text(
      (shop['name'] ?? 'PADMA STORE').toString().toUpperCase(),
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size1,
      ),
    );
    if ((shop['address'] ?? '').toString().isNotEmpty) {
      bytes += generator.text(shop['address'].toString(), styles: const PosStyles(align: PosAlign.center));
    }
    if ((shop['phone'] ?? '').toString().isNotEmpty) {
      bytes += generator.text('Ph: ${shop['phone']}', styles: const PosStyles(align: PosAlign.center));
    }
    if ((shop['gstin'] ?? '').toString().isNotEmpty) {
      bytes += generator.text('GSTIN: ${shop['gstin']}', styles: const PosStyles(align: PosAlign.center));
    }
    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(text: 'Inv: ${sale['invoiceNo'] ?? ''}', width: 7, styles: const PosStyles(bold: true)),
      PosColumn(text: fmtDate(sale['date']), width: 5, styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += generator.text('To: ${sale['customerName'] ?? 'Walk-in'}');
    bytes += generator.hr();

    final items = (sale['items'] as List?) ?? [];
    for (final raw in items) {
      final it = Map<String, dynamic>.from(raw as Map);
      final qty = toD(it['qty']);
      final price = toD(it['price']);
      final lineTotal = toD(it['lineTotal'], qty * price);
      bytes += generator.text(it['name'].toString(), styles: const PosStyles(bold: true));
      bytes += generator.row([
        PosColumn(text: '  ${qty.toStringAsFixed(qty % 1 == 0 ? 0 : 2)} x ${price.toStringAsFixed(2)}', width: 7),
        PosColumn(text: lineTotal.toStringAsFixed(2), width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
    }
    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(text: 'Subtotal', width: 6),
      PosColumn(text: toD(sale['subtotal']).toStringAsFixed(2), width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    if (toD(sale['discount']) > 0) {
      bytes += generator.row([
        PosColumn(text: 'Discount', width: 6),
        PosColumn(text: '-${toD(sale['discount']).toStringAsFixed(2)}', width: 6, styles: const PosStyles(align: PosAlign.right)),
      ]);
    }
    if (toD(sale['totalGST'] ?? sale['tax']) > 0) {
      bytes += generator.row([
        PosColumn(text: 'GST / Tax', width: 6),
        PosColumn(text: toD(sale['totalGST'] ?? sale['tax']).toStringAsFixed(2), width: 6, styles: const PosStyles(align: PosAlign.right)),
      ]);
    }
    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(text: 'TOTAL', width: 6, styles: const PosStyles(bold: true, height: PosTextSize.size2)),
      PosColumn(
        text: toD(sale['total']).toStringAsFixed(2),
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true, height: PosTextSize.size2),
      ),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Paid', width: 6),
      PosColumn(text: toD(sale['amountPaid']).toStringAsFixed(2), width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    if (toD(sale['balance']) > 0) {
      bytes += generator.row([
        PosColumn(text: 'Balance Due', width: 6, styles: const PosStyles(bold: true)),
        PosColumn(text: toD(sale['balance']).toStringAsFixed(2), width: 6, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
    }
    bytes += generator.hr();
    bytes += generator.text(
      (settings['invoiceFooter'] ?? 'Thank you for shopping with us!').toString(),
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.feed(3);
    bytes += generator.cut();
    return bytes;
  }

  Future<Uint8List> buildInvoicePdfBytes(
    Map<String, dynamic> sale,
    Map<String, dynamic> shop,
    Map<String, dynamic> settings,
  ) async {
    final pdf = pw.Document();
    final isGST = (sale['gstMode'] ?? settings['gstMode'] ?? 'none') == 'regular';
    final items = (sale['items'] as List?) ?? [];

    pw.MemoryImage? logoImg;
    try {
      final byteData = await rootBundle.load('padma.png');
      logoImg = pw.MemoryImage(byteData.buffer.asUint8List());
    } catch (_) {}

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  if (logoImg != null)
                    pw.Container(
                      width: 48,
                      height: 48,
                      margin: const pw.EdgeInsets.only(right: 12),
                      child: pw.Image(logoImg),
                    ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        (shop['name'] ?? 'PADMA STORE').toString().toUpperCase(),
                        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                      ),
                      if ((shop['address'] ?? '').toString().isNotEmpty)
                        pw.Text('${shop['address']} ${shop['city'] ?? ''} ${shop['state'] ?? ''}'),
                      if ((shop['phone'] ?? '').toString().isNotEmpty)
                        pw.Text('Phone: ${shop['phone']}'),
                      if (isGST && (shop['gstin'] ?? '').toString().isNotEmpty)
                        pw.Text('GSTIN: ${shop['gstin']}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    color: PdfColors.indigo,
                    child: pw.Text(
                      isGST ? 'TAX INVOICE' : 'RETAIL INVOICE',
                      style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text('Invoice: ${sale['invoiceNo'] ?? ''}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text(fmtDateTime(sale['date'])),
                ],
              ),
            ],
          ),
          pw.Divider(thickness: 1.5),
          pw.SizedBox(height: 6),
          pw.Text('Bill To: ${sale['customerName'] ?? 'Walk-in'}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo700),
            cellAlignment: pw.Alignment.centerLeft,
            cellAlignments: {
              0: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            headers: ['#', 'Item Description', 'Qty', 'Rate', 'Amount'],
            data: List<List<String>>.generate(items.length, (i) {
              final it = Map<String, dynamic>.from(items[i] as Map);
              final q = toD(it['qty']);
              final r = toD(it['price']);
              final amt = toD(it['lineTotal'], q * r);
              return [
                '${i + 1}',
                it['name'].toString(),
                q.toStringAsFixed(q % 1 == 0 ? 0 : 2),
                r.toStringAsFixed(2),
                amt.toStringAsFixed(2),
              ];
            }),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Container(
                width: 220,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  children: [
                    _pdfTotalRow('Subtotal', toD(sale['subtotal']).toStringAsFixed(2)),
                    if (toD(sale['discount']) > 0)
                      _pdfTotalRow('Discount', '-${toD(sale['discount']).toStringAsFixed(2)}'),
                    if (toD(sale['totalGST'] ?? sale['tax']) > 0)
                      _pdfTotalRow('GST / Tax', toD(sale['totalGST'] ?? sale['tax']).toStringAsFixed(2)),
                    if (toD(sale['additionalCharges']) > 0)
                      _pdfTotalRow('Additional', toD(sale['additionalCharges']).toStringAsFixed(2)),
                    pw.Divider(),
                    _pdfTotalRow('TOTAL', toD(sale['total']).toStringAsFixed(2), bold: true),
                    _pdfTotalRow('Paid', toD(sale['amountPaid']).toStringAsFixed(2)),
                    _pdfTotalRow('Balance Due', toD(sale['balance']).toStringAsFixed(2), bold: true),
                  ],
                ),
              ),
            ],
          ),
          pw.Spacer(),
          pw.Divider(),
          pw.Center(
            child: pw.Text(
              (settings['invoiceFooter'] ?? 'Thank you for shopping with us!').toString(),
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  pw.Widget _pdfTotalRow(String label, String val, {bool bold = false}) {
    final style = pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, fontSize: bold ? 12 : 10);
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [pw.Text(label, style: style), pw.Text('Rs. $val', style: style)],
      ),
    );
  }

  Future<File?> saveBytesLocally(Uint8List bytes, String filename) async {
    if (kIsWeb) return null;
    try {
      Directory? dir;
      if (Platform.isAndroid) {
        dir = Directory('/storage/emulated/0/Download');
        if (!await dir.exists()) {
          dir = await getExternalStorageDirectory();
        }
      } else {
        dir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      }
      if (dir == null) return null;
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes, flush: true);
      await LocalNotificationService.instance.notify(
        'File Saved',
        '$filename saved to ${dir.path}',
      );
      return file;
    } catch (_) {
      return null;
    }
  }
}

// ============================================================================
// 5. CLOUD API CLIENT — Exact match to `www/asset/api.js`
//    - Data endpoint: `api.php?endpoint=<endpoint>` -> `{ ok: true, data: ... }`
//    - Auth endpoint: `auth.php?action=login|check-shop|set-password|forgot|logout`
// ============================================================================
class PadmaApi {
  static const String origin = 'https://padma.cosmonika.com';
  String dataBase = '$origin/api.php';
  String authBase = '$origin/auth.php';
  String? token;

  Future<void> syncConfigFromApiJs() async {
    String? jsText;
    try {
      jsText = await rootBundle.loadString('www/asset/api.js');
    } catch (_) {}

    if (jsText == null || jsText.isEmpty) {
      for (final candidate in [
        '$origin/www/asset/api.js',
        '$origin/asset/api.js',
      ]) {
        try {
          final r = await http.get(Uri.parse(candidate)).timeout(const Duration(seconds: 6));
          if (r.statusCode == 200 && r.body.isNotEmpty) {
            jsText = r.body;
            break;
          }
        } catch (_) {}
      }
    }

    if (jsText != null && jsText.isNotEmpty) {
      final baseMatch = RegExp("base\\s*:\\s*['\"]([^'\"]+)['\"]").firstMatch(jsText);
      if (baseMatch != null && baseMatch.group(1) != null && baseMatch.group(1)!.trim().isNotEmpty) {
        dataBase = _resolveUrl(baseMatch.group(1)!.trim());
      }
      final authMatch = RegExp("auth\\.php").firstMatch(jsText);
      if (authMatch != null) {
        authBase = '$origin/auth.php';
      }
    }
  }

  String _resolveUrl(String raw) {
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('/')) return '$origin$raw';
    return '$origin/$raw';
  }

  Map<String, dynamic> _unwrapResponse(http.Response res) {
    Map<String, dynamic>? json;
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) json = decoded;
    } catch (_) {
      throw Exception('Invalid server response (${res.statusCode})');
    }

    final msg = (json?['message'] ?? json?['error'] ?? '').toString().trim();
    if (res.statusCode == 401) {
      throw Exception(msg.isNotEmpty ? msg : '401 Unauthorized');
    }
    if (json == null || json['ok'] != true) {
      throw Exception(msg.isNotEmpty ? msg : 'Request failed (${res.statusCode})');
    }
    final payload = json['data'];
    if (payload is Map<String, dynamic>) return payload;
    return <String, dynamic>{'data': payload, 'ok': true};
  }

  // Matches `API.call(endpoint, data)` -> `POST api.php?endpoint=<endpoint>`
  Future<Map<String, dynamic>> call(String endpoint, [dynamic data, bool isForm = false]) async {
    final uri = Uri.parse('$dataBase?endpoint=${Uri.encodeComponent(endpoint)}');
    final headers = <String, String>{};
    if (token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    Object? body;
    if (isForm && data is Map<String, String>) {
      final req = http.MultipartRequest('POST', uri);
      req.headers.addAll(headers);
      if (data['filePath'] != null) {
        req.files.add(await http.MultipartFile.fromPath('file', data['filePath']!));
      }
      if (data['purpose'] != null) {
        req.fields['purpose'] = data['purpose']!;
      }
      final streamed = await req.send().timeout(const Duration(seconds: 25));
      final res = await http.Response.fromStream(streamed);
      return _unwrapResponse(res);
    } else {
      headers['Content-Type'] = 'application/json';
      body = jsonEncode(data ?? {});
      final res = await http
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 20));
      return _unwrapResponse(res);
    }
  }

  // Matches `auth.php?action=<action>`
  Future<Map<String, dynamic>> postAuthAction(String action, Map<String, dynamic> body, {bool withAuth = false}) async {
    await syncConfigFromApiJs();
    final uri = Uri.parse('$authBase?action=${Uri.encodeComponent(action)}');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (withAuth && token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    final res = await http
        .post(uri, headers: headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 20));
    return _unwrapResponse(res);
  }

  Future<Map<String, dynamic>> login(String shopId, String email, String password) async {
    final data = await postAuthAction('login', {
      'shop_id': shopId.trim(),
      'email': email.trim(),
      'password': password,
    });
    token = (data['token'] ?? '').toString();
    return data;
  }

  Future<Map<String, dynamic>> checkShop(String shopId) =>
      postAuthAction('check-shop', {'shop_id': shopId.trim()});

  Future<Map<String, dynamic>> setPassword(String shopId, String password, String password2) =>
      postAuthAction('set-password', {
        'shop_id': shopId.trim(),
        'password': password,
        'password2': password2,
      });

  Future<Map<String, dynamic>> forgotPassword(String shopId, String email) =>
      postAuthAction('forgot', {
        'shop_id': shopId.trim(),
        'email': email.trim(),
      });

  Future<void> logoutRemote() async {
    try {
      await postAuthAction('logout', {}, withAuth: true);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> bootstrap() => call('bootstrap', {});
  Future<Map<String, dynamic>> saveSale(Map<String, dynamic> sale) => call('sale.create', {'sale': sale});
  Future<Map<String, dynamic>> cancelSale(String id) => call('sale.cancel', {'id': id});
  Future<Map<String, dynamic>> savePurchase(Map<String, dynamic> purchase) => call('purchase.create', {'purchase': purchase});
  Future<Map<String, dynamic>> crud(String entity, String op, [String? id, Map<String, dynamic>? data]) =>
      call('crud', {'entity': entity, 'op': op, 'id': id, 'data': data ?? {}});
  Future<Map<String, dynamic>> purchasePayment(String id, double amount, String method, String reference) =>
      call('purchase.payment', {'id': id, 'amount': amount, 'method': method, 'reference': reference});
  Future<Map<String, dynamic>> attendanceBulk(List<Map<String, dynamic>> records) =>
      call('attendance.bulk', {'records': records});
  Future<Map<String, dynamic>> payrollGenerate(int month, int year, List<Map<String, dynamic>> recoverAdvances, List<Map<String, dynamic>> rows) =>
      call('payroll.generate', {'month': month, 'year': year, 'recoverAdvances': recoverAdvances, 'rows': rows});
  Future<Map<String, dynamic>> payrollPay(dynamic id) => call('payroll.pay', {'id': id});
  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> shop, Map<String, dynamic> settings) =>
      call('settings.update', {'shop': shop, 'settings': settings});
  Future<Map<String, dynamic>> syncChanges(String? since) => call('sync.changes', {'since': since});
  Future<Map<String, dynamic>> exportAll() => call('export', {});
}

// ============================================================================
// 6. OFFLINE-FIRST STATE STORE & AUTO-SYNC ENGINE
// ============================================================================
class PadmaStore extends ChangeNotifier {
  PadmaStore._();
  static final PadmaStore instance = PadmaStore._();

  final PadmaApi api = PadmaApi();
  late SharedPreferences _prefs;

  bool isAuthenticated = false;
  bool isOnline = true;
  bool isSyncing = false;
  String? lastSync;
  String activeRoute = 'dashboard';
  ThemeMode themeMode = ThemeMode.light;

  Map<String, dynamic> data = _defaultData();
  List<Map<String, dynamic>> syncQueue = [];
  List<Map<String, dynamic>> posCart = [];
  String posCustomerId = '';
  double posDiscount = 0;
  double posAdditional = 0;

  Timer? _syncTimer;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  static Map<String, dynamic> _defaultData() => {
        'shop': {
          'id': null,
          'shopId': '',
          'name': 'PADMA Store',
          'ownerName': '',
          'phone': '',
          'email': '',
          'address': '',
          'city': '',
          'state': '',
          'pincode': '',
          'country': 'India',
          'gstin': '',
          'currency': 'INR',
          'currencySymbol': '₹',
          'invoicePrefix': 'INV',
          'invoiceNext': 1,
          'logo': null,
        },
        'settings': {
          'theme': 'light',
          'lowStockThreshold': 5,
          'allowNegativeStock': false,
          'gstMode': 'none',
          'gstPriceMode': 'exclusive',
          'invoiceFooter': 'Thank you for shopping with us!',
        },
        'categories': <Map<String, dynamic>>[],
        'products': <Map<String, dynamic>>[],
        'customers': <Map<String, dynamic>>[],
        'suppliers': <Map<String, dynamic>>[],
        'staff': <Map<String, dynamic>>[],
        'sales': <Map<String, dynamic>>[],
        'purchases': <Map<String, dynamic>>[],
        'stockMovements': <Map<String, dynamic>>[],
        'attendance': <Map<String, dynamic>>[],
        'payroll': <Map<String, dynamic>>[],
        'cashTxns': <Map<String, dynamic>>[],
        'expenses': <Map<String, dynamic>>[],
        'tasks': <Map<String, dynamic>>[],
        'events': <Map<String, dynamic>>[],
      };

  Map<String, dynamic> get shop => Map<String, dynamic>.from((data['shop'] as Map?) ?? {});
  Map<String, dynamic> get settings => Map<String, dynamic>.from((data['settings'] as Map?) ?? {});
  String get sym => (shop['currencySymbol'] ?? '₹').toString();

  List<Map<String, dynamic>> listOf(String key) {
    final norm = key == 'cash_txns'
        ? 'cashTxns'
        : key == 'stock_movements'
            ? 'stockMovements'
            : key;
    final raw = data[norm];
    if (raw is List) {
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final savedTheme = _prefs.getString('padma_theme');
    if (savedTheme == 'dark') themeMode = ThemeMode.dark;

    await api.syncConfigFromApiJs();
    api.token = _prefs.getString('padma_token');
    _loadQueue();

    final cachedRaw = _prefs.getString('padma_snapshot');
    if (cachedRaw != null) {
      try {
        final decoded = jsonDecode(cachedRaw);
        if (decoded is Map<String, dynamic>) {
          data = {..._defaultData(), ...decoded};
        }
      } catch (_) {}
    }

    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final onlineNow = results.any((r) => r != ConnectivityResult.none);
      if (onlineNow != isOnline) {
        isOnline = onlineNow;
        notifyListeners();
        if (isOnline && isAuthenticated) {
          flushQueue().then((_) => syncNow());
        }
      }
    });

    if (api.token != null && api.token!.isNotEmpty) {
      isAuthenticated = true;
      await boot();
    }
  }

  void setRoute(String route) {
    activeRoute = route;
    notifyListeners();
  }

  void toggleTheme() {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final tStr = themeMode == ThemeMode.dark ? 'dark' : 'light';
    _prefs.setString('padma_theme', tStr);
    (data['settings'] as Map)['theme'] = tStr;
    _saveSnapshot();
    notifyListeners();
    if (isAuthenticated && isOnline) {
      api.updateSettings({}, {'theme': tStr}).catchError((_) => <String, dynamic>{});
    }
  }

  Future<void> login(String shopId, String email, String password) async {
    final res = await api.login(shopId, email, password);
    if (api.token != null && api.token!.isNotEmpty) {
      await _prefs.setString('padma_token', api.token!);
      isAuthenticated = true;
      await boot();
    } else {
      throw Exception(res['message'] ?? res['error'] ?? 'Login failed');
    }
  }

  Future<void> logout() async {
    _syncTimer?.cancel();
    await api.logoutRemote();
    api.token = null;
    isAuthenticated = false;
    await _prefs.remove('padma_token');
    data = _defaultData();
    posCart.clear();
    notifyListeners();
  }

  Future<void> boot() async {
    try {
      if (syncQueue.isNotEmpty) {
        await flushQueue();
      }
      final bootRes = await api.bootstrap();
      _applyBootstrap(bootRes);
      isOnline = true;
      lastSync = bootRes['serverTime']?.toString() ?? nowISO();
    } catch (e) {
      if (e.toString().contains('401') || e.toString().toLowerCase().contains('session expired')) {
        await logout();
        rethrow;
      }
      isOnline = false;
    }
    _startSyncLoop();
    notifyListeners();
  }

  void _applyBootstrap(Map<String, dynamic> boot) {
    final next = _defaultData();
    if (boot['shop'] is Map) {
      next['shop'] = {...(next['shop'] as Map), ...(boot['shop'] as Map)};
    }
    if (boot['settings'] is Map) {
      next['settings'] = {...(next['settings'] as Map), ...(boot['settings'] as Map)};
    }
    for (final k in [
      'categories',
      'products',
      'customers',
      'suppliers',
      'staff',
      'sales',
      'purchases',
      'stockMovements',
      'attendance',
      'payroll',
      'cashTxns',
      'expenses',
      'tasks',
      'events'
    ]) {
      if (boot[k] is List) {
        next[k] = (boot[k] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    }
    next['serverTime'] = boot['serverTime'] ?? nowISO();
    data = next;
    _hydrateSalesFromLedger();
    _saveSnapshot();
  }

  void _hydrateSalesFromLedger() {
    final sales = data['sales'] as List;
    final txns = data['cashTxns'] as List;
    final ledgerPays = txns.where((t) =>
        t is Map &&
        t['category'] == 'Customer Credit Payment' &&
        t['type'] == 'in').toList();

    for (final rawS in sales) {
      if (rawS is! Map || rawS['status'] == 'cancelled') continue;
      rawS['_basePaid'] ??= toD(rawS['amountPaid']);
      final basePaid = toD(rawS['_basePaid']);
      final matching = ledgerPays.where((tx) {
        final m = tx as Map;
        if (m['linkedSaleId'] != null && m['linkedSaleId'].toString() == rawS['id'].toString()) return true;
        if (m['reference'] != null && rawS['invoiceNo'] != null && m['reference'].toString().trim() == rawS['invoiceNo'].toString().trim()) return true;
        return false;
      });
      double extra = 0;
      for (final m in matching) {
        extra += toD((m as Map)['amount']);
      }
      final tot = toD(rawS['total']);
      final combined = math.min(tot, basePaid + extra);
      rawS['amountPaid'] = combined;
      rawS['balance'] = math.max(0.0, tot - combined);
    }
  }

  void _saveSnapshot() {
    try {
      _prefs.setString('padma_snapshot', jsonEncode(data));
    } catch (_) {}
  }

  void _loadQueue() {
    try {
      final raw = _prefs.getString('padma_sync_queue');
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          syncQueue = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    } catch (_) {
      syncQueue = [];
    }
  }

  void _saveQueue() {
    try {
      _prefs.setString('padma_sync_queue', jsonEncode(syncQueue));
    } catch (_) {}
  }

  void _enqueue(Map<String, dynamic> item) {
    item['qid'] = uid('q');
    item['queuedAt'] = nowISO();
    syncQueue.add(item);
    _saveQueue();
    _saveSnapshot();
    notifyListeners();
  }

  Future<int> flushQueue() async {
    if (isSyncing || syncQueue.isEmpty || api.token == null) return 0;
    isSyncing = true;
    notifyListeners();
    int count = 0;
    try {
      while (syncQueue.isNotEmpty) {
        final item = syncQueue.first;
        final op = item['op'];
        if (op == 'crud') {
          await api.crud(item['entity'], item['crudOp'], item['id'], item['data']);
        } else if (op == 'sale.create') {
          await api.saveSale(Map<String, dynamic>.from(item['sale']));
        } else if (op == 'sale.cancel') {
          await api.cancelSale(item['id'].toString());
        } else if (op == 'purchase.create') {
          await api.savePurchase(Map<String, dynamic>.from(item['purchase']));
        } else if (op == 'purchase.payment') {
          await api.purchasePayment(item['id'].toString(), toD(item['amount']), item['method'].toString(), item['reference'].toString());
        } else if (op == 'attendance.bulk') {
          await api.attendanceBulk(List<Map<String, dynamic>>.from(item['records']));
        } else if (op == 'payroll.generate') {
          await api.payrollGenerate(toI(item['month']), toI(item['year']), List<Map<String, dynamic>>.from(item['recoverAdvances']), List<Map<String, dynamic>>.from(item['rows']));
        } else if (op == 'payroll.pay') {
          await api.payrollPay(item['id']);
        }
        syncQueue.removeAt(0);
        _saveQueue();
        count++;
        isOnline = true;
      }
    } catch (_) {
      isOnline = false;
    } finally {
      isSyncing = false;
      notifyListeners();
    }
    return count;
  }

  Future<void> syncNow() async {
    if (!isAuthenticated || isSyncing) return;
    await flushQueue();
    try {
      final res = await api.syncChanges(lastSync);
      isOnline = true;
      if (res['changed'] == true && res['bootstrap'] is Map<String, dynamic>) {
        _applyBootstrap(res['bootstrap']);
      }
      lastSync = res['serverTime']?.toString() ?? nowISO();
    } catch (_) {
      isOnline = false;
    }
    notifyListeners();
  }

  void _startSyncLoop() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 20), (_) => syncNow());
  }

  void addRecord(String collection, Map<String, dynamic> rec) {
    final norm = collection == 'cash_txns' ? 'cashTxns' : collection;
    rec['id'] ??= uid(collection.substring(0, math.min(4, collection.length)));
    rec['createdAt'] ??= nowISO();
    (data[norm] as List).insert(0, rec);
    _saveSnapshot();
    notifyListeners();

    api.crud(collection, 'create', rec['id'].toString(), rec).then((res) {
      if (res['record'] is Map) {
        final idx = (data[norm] as List).indexWhere((e) => e['id'] == rec['id']);
        if (idx > -1) {
          (data[norm] as List)[idx] = {...rec, ...(res['record'] as Map)};
          _saveSnapshot();
          notifyListeners();
        }
      }
      isOnline = true;
    }).catchError((_) {
      isOnline = false;
      _enqueue({'op': 'crud', 'entity': collection, 'crudOp': 'create', 'id': rec['id'], 'data': rec});
    });
  }

  void updateRecord(String collection, String id, Map<String, dynamic> patch) {
    final norm = collection == 'cash_txns' ? 'cashTxns' : collection;
    final list = data[norm] as List;
    final idx = list.indexWhere((e) => e['id'].toString() == id);
    if (idx > -1) {
      list[idx] = {...Map<String, dynamic>.from(list[idx]), ...patch, 'updatedAt': nowISO()};
      _saveSnapshot();
      notifyListeners();
    }
    api.crud(collection, 'update', id, patch).then((_) {
      isOnline = true;
    }).catchError((_) {
      isOnline = false;
      _enqueue({'op': 'crud', 'entity': collection, 'crudOp': 'update', 'id': id, 'data': patch});
    });
  }

  void removeRecord(String collection, String id) {
    final norm = collection == 'cash_txns' ? 'cashTxns' : collection;
    (data[norm] as List).removeWhere((e) => e['id'].toString() == id);
    _saveSnapshot();
    notifyListeners();

    api.crud(collection, 'delete', id).then((_) {
      isOnline = true;
    }).catchError((_) {
      isOnline = false;
      _enqueue({'op': 'crud', 'entity': collection, 'crudOp': 'delete', 'id': id, 'data': null});
    });
  }

  void addToCart(Map<String, dynamic> prod) {
    final idx = posCart.indexWhere((e) => e['productId'] == prod['id']);
    if (idx > -1) {
      posCart[idx]['qty'] = toD(posCart[idx]['qty']) + 1;
    } else {
      posCart.add({
        'productId': prod['id'],
        'name': prod['name'],
        'hsn': prod['hsn'] ?? '',
        'unit': prod['unit'] ?? 'pcs',
        'price': toD(prod['sellingPrice']),
        'cost': toD(prod['purchasePrice']),
        'tax': toD(prod['tax']),
        'qty': 1.0,
        'discount': 0.0,
      });
    }
    notifyListeners();
  }

  double get posSubtotal => posCart.fold(0.0, (s, it) => s + (toD(it['price']) * toD(it['qty']) - toD(it['discount'])));
  double get posTax {
    if (settings['gstMode'] != 'regular') return 0.0;
    return posCart.fold(0.0, (s, it) {
      final line = toD(it['price']) * toD(it['qty']) - toD(it['discount']);
      return s + (line * (toD(it['tax']) / 100.0));
    });
  }

  double get posGrandTotal => math.max(0.0, posSubtotal - posDiscount + posTax + posAdditional);

  Future<Map<String, dynamic>> completeSale({
    required String method,
    required double amountPaid,
    String reference = '',
    String notes = '',
  }) async {
    final cust = posCustomerId.isEmpty
        ? null
        : listOf('customers').cast<Map<String, dynamic>?>().firstWhere((c) => c?['id'] == posCustomerId, orElse: () => null);
    final total = posGrandTotal;
    final isCredit = method == 'Credit';
    final paid = isCredit ? 0.0 : math.min(amountPaid, total);
    final bal = isCredit ? total : math.max(0.0, total - amountPaid);

    final prefix = (shop['invoicePrefix'] ?? 'INV').toString();
    final nextNum = toI(shop['invoiceNext'], 1);
    final invNo = '$prefix-${nextNum.toString().padLeft(5, '0')}';

    final sale = <String, dynamic>{
      'id': uid('sale'),
      'invoiceNo': invNo,
      'date': nowISO(),
      'customerId': posCustomerId.isEmpty ? null : posCustomerId,
      'customerName': cust != null ? cust['name'] : 'Walk-in',
      'items': posCart.map((it) {
        final q = toD(it['qty']);
        final p = toD(it['price']);
        return {
          ...it,
          'lineTotal': double.parse((q * p).toStringAsFixed(2)),
        };
      }).toList(),
      'subtotal': posSubtotal,
      'discount': posDiscount,
      'tax': posTax,
      'totalGST': posTax,
      'additionalCharges': posAdditional,
      'total': total,
      'gstMode': settings['gstMode'] ?? 'none',
      'payments': [
        {
          'method': method,
          'amount': paid,
          'reference': reference,
          'date': nowISO(),
        }
      ],
      'amountPaid': paid,
      'balance': bal,
      'status': 'completed',
      'notes': notes,
    };

    (data['sales'] as List).insert(0, sale);
    (data['shop'] as Map)['invoiceNext'] = nextNum + 1;
    for (final it in posCart) {
      final pIdx = (data['products'] as List).indexWhere((p) => p['id'] == it['productId']);
      if (pIdx > -1) {
        final p = (data['products'] as List)[pIdx];
        p['stock'] = math.max(0, toI(p['stock']) - toI(it['qty']));
        if (toI(p['stock']) <= toI(p['minStock'])) {
          LocalNotificationService.instance.notify(
            'Low Stock Alert',
            '${p['name']} has only ${p['stock']} left!',
          );
        }
      }
    }
    if (method == 'Cash' && paid > 0) {
      (data['cashTxns'] as List).insert(0, {
        'id': uid('cash'),
        'type': 'in',
        'amount': paid,
        'method': 'Cash',
        'category': 'Sale',
        'reference': invNo,
        'description': 'Sale $invNo',
        'date': sale['date'],
      });
    }
    if (cust != null) {
      final cIdx = (data['customers'] as List).indexWhere((c) => c['id'] == cust['id']);
      if (cIdx > -1) {
        (data['customers'] as List)[cIdx]['totalPurchases'] = toD(cust['totalPurchases']) + total;
        if (isCredit) {
          (data['customers'] as List)[cIdx]['balance'] = toD(cust['balance']) + total;
        }
      }
    }

    posCart.clear();
    posDiscount = 0;
    posAdditional = 0;
    posCustomerId = '';
    _saveSnapshot();
    notifyListeners();

    try {
      final res = await api.saveSale(sale);
      isOnline = true;
      if (res['sale'] is Map) {
        final sIdx = (data['sales'] as List).indexWhere((s) => s['id'] == sale['id']);
        if (sIdx > -1) {
          (data['sales'] as List)[sIdx] = Map<String, dynamic>.from(res['sale']);
          _saveSnapshot();
          notifyListeners();
          return (data['sales'] as List)[sIdx];
        }
      }
    } catch (_) {
      isOnline = false;
      _enqueue({'op': 'sale.create', 'sale': sale});
    }
    return sale;
  }

  double get todaySalesTotal {
    final t = todayISO();
    return listOf('sales')
        .where((s) => s['status'] != 'cancelled' && (s['date'] ?? '').toString().startsWith(t))
        .fold(0.0, (a, s) => a + toD(s['total']));
  }

  double get totalRevenue => listOf('sales')
      .where((s) => s['status'] != 'cancelled')
      .fold(0.0, (a, s) => a + toD(s['total']));

  double get totalExpenses => listOf('expenses').fold(0.0, (a, e) => a + toD(e['amount']));

  double get totalReceivables => listOf('customers').fold(0.0, (a, c) => a + math.max(0.0, toD(c['balance'])));

  double get totalPayables => listOf('suppliers').fold(0.0, (a, s) => a + math.max(0.0, toD(s['balance'])));

  double get inventoryValue => listOf('products')
      .where((p) => p['status'] != 'archived')
      .fold(0.0, (a, p) => a + (toD(p['stock']) * toD(p['purchasePrice'])));

  double get cashBalance => listOf('cashTxns').fold(0.0, (a, t) {
        if (t['method'] != null && t['method'] != 'Cash') return a;
        return a + ((t['type'] == 'in' ? 1 : -1) * toD(t['amount']));
      });
}

// ============================================================================
// 7. ROOT APP & AUTH SCREEN (Matches `api.js` Auth Flow + Separate Buy License)
// ============================================================================
class PadmaRmsApp extends StatelessWidget {
  const PadmaRmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PadmaStore.instance,
      builder: (context, _) {
        final store = PadmaStore.instance;
        return MaterialApp(
          title: 'PADMA RMS',
          debugShowCheckedModeBanner: false,
          theme: PadmaTheme.light(),
          darkTheme: PadmaTheme.dark(),
          themeMode: store.themeMode,
          home: store.isAuthenticated ? const MainShell() : const AuthScreen(),
        );
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _shopCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    if (_shopCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _error = 'Please fill all fields');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await PadmaStore.instance.login(_shopCtrl.text, _emailCtrl.text, _passCtrl.text);
      if (mounted) {
        _shopCtrl.clear();
        _emailCtrl.clear();
        _passCtrl.clear();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleForgot() async {
    final sidCtrl = TextEditingController(text: _shopCtrl.text.trim());
    final emCtrl = TextEditingController(text: _emailCtrl.text.trim());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forgot Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: sidCtrl, decoration: const InputDecoration(labelText: 'Shop ID', hintText: 'PAD-100001')),
            const SizedBox(height: 10),
            TextField(controller: emCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Registered Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (sidCtrl.text.trim().isEmpty || emCtrl.text.trim().isEmpty) return;
              try {
                final res = await PadmaStore.instance.api.forgotPassword(sidCtrl.text, emCtrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text((res['message'] ?? 'Reset instructions sent').toString())),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                  );
                }
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<void> _openWhatsAppContact() async {
    final uri = Uri.parse(
      'https://wa.me/919751191709?text=${Uri.encodeComponent('Hi, I want to buy a PADMA RMS license.')}',
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp: +91 97511 91709')),
        );
      }
    }
  }

  void _openRegisterModal() {
    final regShopCtrl = TextEditingController();
    final pass1Ctrl = TextEditingController();
    final pass2Ctrl = TextEditingController();
    int tab = 0; // 0 = I have a Shop ID, 1 = Buy License (WhatsApp)
    bool step2 = false;
    String infoText = '';
    String? regErr;
    bool busy = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Register'),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(value: 0, label: Text('I have a Shop ID')),
                    ButtonSegment<int>(value: 1, label: Text('Buy License')),
                  ],
                  selected: {tab},
                  onSelectionChanged: (sel) => setS(() {
                    tab = sel.first;
                    regErr = null;
                  }),
                ),
                const SizedBox(height: 16),
                if (tab == 0) ...[
                  if (!step2) ...[
                    TextField(
                      controller: regShopCtrl,
                      decoration: const InputDecoration(labelText: 'Shop ID', hintText: 'PAD-100001'),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PadmaTheme.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(infoText, style: const TextStyle(color: PadmaTheme.primaryDark, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: pass1Ctrl, obscureText: true, decoration: const InputDecoration(labelText: 'New Password (min 8 chars)')),
                    const SizedBox(height: 10),
                    TextField(controller: pass2Ctrl, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm Password')),
                  ],
                  if (regErr != null) ...[
                    const SizedBox(height: 10),
                    Text(regErr!, style: const TextStyle(color: PadmaTheme.danger, fontSize: 12.5, fontWeight: FontWeight.w500)),
                  ],
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: PadmaTheme.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Purchase a PADMA RMS License', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: PadmaTheme.primaryDark)),
                        SizedBox(height: 6),
                        Text(
                          'Connect with us on WhatsApp to purchase a license and receive your Shop ID.',
                          style: TextStyle(fontSize: 12.5, height: 1.45),
                        ),
                        SizedBox(height: 8),
                        Text('WhatsApp: +91 97511 91709', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366), minimumSize: const Size.fromHeight(44)),
                    onPressed: _openWhatsAppContact,
                    icon: const Icon(Icons.chat_rounded),
                    label: const Text('Open WhatsApp'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            if (tab == 0)
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        setS(() {
                          busy = true;
                          regErr = null;
                        });
                        try {
                          if (!step2) {
                            final sid = regShopCtrl.text.trim();
                            if (sid.isEmpty) throw Exception('Enter your Shop ID');
                            final d = await PadmaStore.instance.api.checkShop(sid);
                            if (d['has_password'] == true) {
                              throw Exception('Password already set. Use login or Forgot password.');
                            }
                            setS(() {
                              infoText = 'Shop: ${d['shop_name'] ?? sid} · Email: ${d['email_masked'] ?? ''} · Mobile: ${d['mobile_masked'] ?? ''}';
                              step2 = true;
                            });
                          } else {
                            final p1 = pass1Ctrl.text;
                            final p2 = pass2Ctrl.text;
                            if (p1.length < 8) throw Exception('Password must be at least 8 characters');
                            if (p1 != p2) throw Exception('Passwords do not match');
                            await PadmaStore.instance.api.setPassword(regShopCtrl.text.trim(), p1, p2);
                            if (ctx.mounted) Navigator.pop(ctx);
                            _shopCtrl.text = regShopCtrl.text.trim();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Password set. You can now log in.')),
                              );
                            }
                          }
                        } catch (e) {
                          setS(() => regErr = e.toString().replaceFirst('Exception: ', ''));
                        } finally {
                          setS(() => busy = false);
                        }
                      },
                child: Text(!step2 ? 'Continue' : 'Set Password'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 410),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'padma.png',
                            width: 42,
                            height: 42,
                            errorBuilder: (_, __, ___) => Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: PadmaTheme.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const Text('P', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('PADMA RMS', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                            Text('RETAIL MANAGER', style: TextStyle(fontSize: 10, letterSpacing: 1.1, color: Colors.grey)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text('Sign in', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('Welcome back to your shop', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                    const SizedBox(height: 20),
                    TextField(controller: _shopCtrl, decoration: const InputDecoration(labelText: 'Shop ID', hintText: 'PAD-100001')),
                    const SizedBox(height: 14),
                    TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', hintText: 'you@example.com')),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(labelText: 'Password'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: PadmaTheme.danger, fontSize: 12.5, fontWeight: FontWeight.w500)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      child: _loading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Signing in...', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: _openRegisterModal,
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      child: const Text('Register'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _handleForgot,
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 8. MAIN SHELL (Responsive Sidebar + Topbar + All 21 Modules)
// ============================================================================
class NavEntry {
  final String route;
  final String label;
  final IconData icon;
  final String group;
  const NavEntry(this.route, this.label, this.icon, this.group);
}

const List<NavEntry> kNavEntries = [
  NavEntry('dashboard', 'Dashboard', Icons.dashboard_rounded, 'Operations'),
  NavEntry('pos', 'Billing / POS', Icons.point_of_sale_rounded, 'Operations'),
  NavEntry('products', 'Products', Icons.inventory_2_rounded, 'Operations'),
  NavEntry('inventory', 'Inventory', Icons.warehouse_rounded, 'Operations'),
  NavEntry('categories', 'Categories', Icons.label_rounded, 'Operations'),
  NavEntry('customers', 'Customers', Icons.people_alt_rounded, 'Parties'),
  NavEntry('ledger', 'Customer Ledger', Icons.receipt_long_rounded, 'Parties'),
  NavEntry('suppliers', 'Suppliers', Icons.local_shipping_rounded, 'Parties'),
  NavEntry('sales', 'Sales', Icons.receipt_rounded, 'Parties'),
  NavEntry('purchases', 'Purchases', Icons.shopping_bag_rounded, 'Parties'),
  NavEntry('staff', 'Staff', Icons.badge_rounded, 'People'),
  NavEntry('attendance', 'Attendance', Icons.event_available_rounded, 'People'),
  NavEntry('payroll', 'Payroll', Icons.account_balance_wallet_rounded, 'People'),
  NavEntry('tasks', 'Tasks', Icons.checklist_rounded, 'People'),
  NavEntry('calendar', 'Calendar', Icons.calendar_month_rounded, 'People'),
  NavEntry('cash', 'Cash Management', Icons.payments_rounded, 'Finance'),
  NavEntry('expenses', 'Expenses', Icons.money_off_rounded, 'Finance'),
  NavEntry('analytics', 'Analytics & Reports', Icons.bar_chart_rounded, 'Finance'),
  NavEntry('shop', 'Shop Registration', Icons.storefront_rounded, 'System'),
  NavEntry('settings', 'Settings', Icons.settings_rounded, 'System'),
  NavEntry('backup', 'Backup & Restore', Icons.backup_rounded, 'System'),
];

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final isWide = MediaQuery.of(context).size.width >= 960;
    final currentEntry = kNavEntries.firstWhere(
      (e) => e.route == store.activeRoute,
      orElse: () => kNavEntries.first,
    );

    return Scaffold(
      drawer: isWide ? null : const Drawer(child: _SidebarContent(closeOnTap: true)),
      appBar: AppBar(
        titleSpacing: isWide ? 20 : 4,
        title: Row(
          children: [
            Text('PADMA / ', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
            Text(currentEntry.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          Tooltip(
            message: store.isSyncing
                ? 'Syncing...'
                : !store.isOnline
                    ? 'Offline (${store.syncQueue.length} queued)'
                    : store.syncQueue.isNotEmpty
                        ? '${store.syncQueue.length} pending — tap to sync'
                        : 'Online & Synced',
            child: IconButton(
              onPressed: () => store.syncNow(),
              icon: Icon(
                store.isSyncing
                    ? Icons.cloud_sync_rounded
                    : !store.isOnline
                        ? Icons.cloud_off_rounded
                        : store.syncQueue.isNotEmpty
                            ? Icons.cloud_upload_rounded
                            : Icons.cloud_done_rounded,
                color: store.isSyncing || store.syncQueue.isNotEmpty
                    ? PadmaTheme.warning
                    : !store.isOnline
                        ? PadmaTheme.danger
                        : PadmaTheme.success,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Toggle Theme',
            onPressed: store.toggleTheme,
            icon: Icon(store.themeMode == ThemeMode.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
          IconButton(
            tooltip: 'Quick New Sale',
            onPressed: () => store.setRoute('pos'),
            icon: const Icon(Icons.add_shopping_cart_rounded),
          ),
          PopupMenuButton<String>(
            offset: const Offset(0, 46),
            onSelected: (v) {
              if (v == 'shop') store.setRoute('shop');
              if (v == 'settings') store.setRoute('settings');
              if (v == 'logout') store.logout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'shop', child: Text('Profile & Shop')),
              PopupMenuItem(value: 'settings', child: Text('Settings')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'logout', child: Text('Logout', style: TextStyle(color: PadmaTheme.danger))),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 14, left: 6),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: PadmaTheme.primary,
                child: Text(
                  ((store.shop['name'] ?? 'P').toString().isNotEmpty ? (store.shop['name'] ?? 'P').toString()[0] : 'P').toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            Container(
              width: 248,
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                border: Border(right: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.2))),
              ),
              child: const _SidebarContent(closeOnTap: false),
            ),
          Expanded(child: _buildPage(store.activeRoute)),
        ],
      ),
    );
  }

  Widget _buildPage(String route) {
    switch (route) {
      case 'dashboard':
        return const DashboardPage();
      case 'pos':
        return const PosPage();
      case 'products':
        return const ProductsPage();
      case 'inventory':
        return const InventoryPage();
      case 'categories':
        return const CategoriesPage();
      case 'customers':
        return const CustomersPage();
      case 'ledger':
        return const CustomerLedgerPage();
      case 'suppliers':
        return const SuppliersPage();
      case 'sales':
        return const SalesPage();
      case 'purchases':
        return const PurchasesPage();
      case 'staff':
        return const StaffPage();
      case 'attendance':
        return const AttendancePage();
      case 'payroll':
        return const PayrollPage();
      case 'tasks':
        return const TasksPage();
      case 'calendar':
        return const CalendarPage();
      case 'cash':
        return const CashPage();
      case 'expenses':
        return const ExpensesPage();
      case 'analytics':
        return const AnalyticsPage();
      case 'shop':
        return const ShopPage();
      case 'settings':
        return const SettingsPage();
      case 'backup':
        return const BackupPage();
      default:
        return const DashboardPage();
    }
  }
}

class _SidebarContent extends StatelessWidget {
  final bool closeOnTap;
  const _SidebarContent({required this.closeOnTap});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final shopName = (store.shop['name'] ?? 'PADMA RMS').toString();
    final shopId = (store.shop['shopId'] ?? '').toString();

    final List<Widget> items = [];
    String? lastGroup;
    for (final entry in kNavEntries) {
      if (entry.group != lastGroup) {
        lastGroup = entry.group;
        items.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Text(
            entry.group.toUpperCase(),
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: Theme.of(context).hintColor),
          ),
        ));
      }
      final active = store.activeRoute == entry.route;
      items.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          selected: active,
          selectedTileColor: PadmaTheme.primarySoft.withOpacity(store.themeMode == ThemeMode.dark ? 0.16 : 1),
          leading: Icon(entry.icon, size: 19, color: active ? PadmaTheme.primary : null),
          title: Text(
            entry.label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? PadmaTheme.primary : null,
            ),
          ),
          onTap: () {
            store.setRoute(entry.route);
            if (closeOnTap && Navigator.canPop(context)) Navigator.pop(context);
          },
        ),
      ));
    }

    return Column(
      children: [
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'padma.png',
                  width: 32,
                  height: 32,
                  errorBuilder: (_, __, ___) => Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: PadmaTheme.primary, borderRadius: BorderRadius.circular(8)),
                    alignment: Alignment.center,
                    child: const Text('P', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shopName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    Text('RETAIL MANAGER', style: TextStyle(fontSize: 9.5, letterSpacing: 0.9, color: Theme.of(context).hintColor)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: ListView(padding: const EdgeInsets.only(bottom: 16), children: items)),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            shopId.isNotEmpty ? 'Shop $shopId · Cloud Sync' : 'PADMA RMS · Cloud Edition',
            style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 9. DASHBOARD PAGE
// ============================================================================
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PadmaStore.instance;
    final sym = s.sym;
    final kpis = [
      ("Today's Sales", fmtMoneyK(s.todaySalesTotal, sym), Icons.point_of_sale_rounded, 2),
      ('Total Revenue', fmtMoneyK(s.totalRevenue, sym), Icons.payments_rounded, 0),
      ('Total Expenses', fmtMoneyK(s.totalExpenses, sym), Icons.money_off_rounded, 3),
      ('Receivables', fmtMoneyK(s.totalReceivables, sym), Icons.people_alt_rounded, 4),
      ('Payables', fmtMoneyK(s.totalPayables, sym), Icons.local_shipping_rounded, 8),
      ('Inventory Value', fmtMoneyK(s.inventoryValue, sym), Icons.warehouse_rounded, 6),
      ('Cash Balance', fmtMoneyK(s.cashBalance, sym), Icons.account_balance_wallet_rounded, 1),
      ('Customers', '${s.listOf('customers').length}', Icons.group_rounded, 7),
    ];

    final recentSales = s.listOf('sales').take(6).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dashboard', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  Text("Welcome back — here's what's happening in your shop.", style: TextStyle(fontSize: 13, color: Colors.grey)),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => s.setRoute('pos'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New Sale'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: 118,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: kpis.length,
          itemBuilder: (ctx, i) {
            final item = kpis[i];
            final pal = PadmaTheme.pastels[item.$4 % PadmaTheme.pastels.length];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: pal[0], borderRadius: BorderRadius.circular(9)),
                      child: Icon(item.$3, color: pal[1], size: 18),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.$1, style: TextStyle(fontSize: 11.5, color: Theme.of(ctx).hintColor)),
                        Text(item.$2, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recent Sales', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (recentSales.isEmpty)
                  const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No sales recorded yet.')))
                else
                  ...recentSales.map((sale) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: PadmaTheme.primarySoft,
                          child: const Icon(Icons.receipt_rounded, color: PadmaTheme.primary, size: 18),
                        ),
                        title: Text('${sale['invoiceNo']} · ${sale['customerName'] ?? 'Walk-in'}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        subtitle: Text(fmtDateTime(sale['date']), style: const TextStyle(fontSize: 11.5)),
                        trailing: Text(fmtMoney(toD(sale['total']), sym), style: const TextStyle(fontWeight: FontWeight.w800)),
                        onTap: () => showInvoicePreviewDialog(context, sale),
                      )),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 10. BILLING / POS PAGE
// ============================================================================
class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  String _search = '';
  String _catId = '';

  void _openBarcodeScanner() {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera barcode scanner is available on Android/iOS devices.')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: 420,
        child: Column(
          children: [
            AppBar(
              title: const Text('Scan Product Barcode'),
              automaticallyImplyLeading: false,
              actions: [IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close))],
            ),
            Expanded(
              child: MobileScanner(
                onDetect: (capture) {
                  final code = capture.barcodes.firstOrNull?.rawValue;
                  if (code == null || code.isEmpty) return;
                  Navigator.pop(ctx);
                  final match = PadmaStore.instance.listOf('products').cast<Map<String, dynamic>?>().firstWhere(
                        (p) =>
                            (p?['barcode']?.toString().toLowerCase() == code.toLowerCase()) ||
                            (p?['sku']?.toString().toLowerCase() == code.toLowerCase()),
                        orElse: () => null,
                      );
                  if (match != null) {
                    PadmaStore.instance.addToCart(match);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added: ${match['name']}')),
                    );
                  } else {
                    setState(() => _search = code);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('No exact match for barcode "$code"')),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPaymentDialog() {
    final store = PadmaStore.instance;
    if (store.posCart.isEmpty) return;
    final total = store.posGrandTotal;
    String method = 'Cash';
    final paidCtrl = TextEditingController(text: total.toStringAsFixed(2));
    final refCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Complete Payment'),
          content: SizedBox(
            width: 390,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Amount Due', style: TextStyle(fontSize: 12, color: Theme.of(ctx).hintColor)),
                Text(fmtMoney(total, store.sym), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: method,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    DropdownMenuItem(value: 'Credit Card', child: Text('Credit Card')),
                    DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'Credit', child: Text('Customer Credit')),
                  ],
                  onChanged: (v) => setS(() {
                    method = v ?? 'Cash';
                    if (method == 'Credit') paidCtrl.text = '0.00';
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: paidCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount Received'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: refCtrl,
                  decoration: const InputDecoration(labelText: 'Reference / Txn ID (Optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (method == 'Credit' && store.posCustomerId.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Select a customer for Credit sale')),
                  );
                  return;
                }
                final sale = await store.completeSale(
                  method: method,
                  amountPaid: toD(paidCtrl.text),
                  reference: refCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) showInvoicePreviewDialog(context, sale);
              },
              child: const Text('Complete Sale'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final sym = store.sym;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final products = store.listOf('products').where((p) {
      if (p['status'] == 'archived') return false;
      if (_catId.isNotEmpty && p['categoryId'] != _catId) return false;
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return [p['name'], p['sku'], p['barcode']].any((v) => (v ?? '').toString().toLowerCase().contains(q));
      }
      return true;
    }).toList();

    final productPane = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    hintText: 'Search product, SKU, barcode...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Scan Barcode',
                      onPressed: _openBarcodeScanner,
                      icon: const Icon(Icons.qr_code_scanner_rounded, color: PadmaTheme.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String>(
                  value: _catId,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: '', child: Text('All Categories')),
                    ...store.listOf('categories').map((cat) => DropdownMenuItem(
                          value: cat['id'].toString(),
                          child: Text(cat['name'].toString(), overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) => setState(() => _catId = v ?? ''),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 175,
              mainAxisExtent: 132,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, i) {
              final p = products[i];
              final pal = PadmaTheme.pastels[i % PadmaTheme.pastels.length];
              final inCart = store.posCart.where((c) => c['productId'] == p['id']).fold<double>(0, (s, c) => s + toD(c['qty']));
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => store.addToCart(p),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(color: pal[0], borderRadius: BorderRadius.circular(8)),
                              child: Icon(Icons.inventory_2_rounded, color: pal[1], size: 18),
                            ),
                            if (inCart > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(color: PadmaTheme.success, borderRadius: BorderRadius.circular(6)),
                                child: Text(inCart.toStringAsFixed(0), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
                              ),
                          ],
                        ),
                        Text(p['name'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(fmtMoney(toD(p['sellingPrice']), sym), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                            Text('${toI(p['stock'])} ${p['unit'] ?? 'pcs'}', style: TextStyle(fontSize: 11, color: Theme.of(ctx).hintColor)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    final cartPane = Card(
      margin: isWide ? const EdgeInsets.fromLTRB(0, 14, 16, 14) : EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              value: store.posCustomerId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Customer (Walk-in or Credit)'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Walk-in Customer')),
                ...store.listOf('customers').map((cu) => DropdownMenuItem(
                      value: cu['id'].toString(),
                      child: Text('${cu['name']} ${cu['mobile'] != null && cu['mobile'].toString().isNotEmpty ? '(${cu['mobile']})' : ''}'),
                    )),
              ],
              onChanged: (v) {
                store.posCustomerId = v ?? '';
                store.notifyListeners();
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: store.posCart.isEmpty
                ? const Center(child: Text('Cart is empty. Tap products or scan barcode.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(10),
                    itemCount: store.posCart.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, idx) {
                      final it = store.posCart[idx];
                      final qty = toD(it['qty']);
                      final rate = toD(it['price']);
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        title: Text(it['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${fmtMoney(rate, sym)} × ${qty.toStringAsFixed(0)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, size: 19),
                              onPressed: () {
                                if (qty > 1) {
                                  it['qty'] = qty - 1;
                                } else {
                                  store.posCart.removeAt(idx);
                                }
                                store.notifyListeners();
                              },
                            ),
                            Text(qty.toStringAsFixed(0), style: const TextStyle(fontWeight: FontWeight.w700)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline, size: 19),
                              onPressed: () {
                                it['qty'] = qty + 1;
                                store.notifyListeners();
                              },
                            ),
                            Text(fmtMoney(qty * rate, sym), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.2))),
            ),
            child: Column(
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Subtotal'), Text(fmtMoney(store.posSubtotal, sym))]),
                if (store.posTax > 0)
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('GST / Tax'), Text(fmtMoney(store.posTax, sym))]),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Grand Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(fmtMoney(store.posGrandTotal, sym), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: PadmaTheme.primary)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          store.posCart.clear();
                          store.notifyListeners();
                        },
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _openPaymentDialog,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Pay & Bill'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isWide) {
      return Row(
        children: [
          Expanded(flex: 3, child: productPane),
          SizedBox(width: 410, child: cartPane),
        ],
      );
    }

    return Stack(
      children: [
        productPane,
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Card(
            color: PadmaTheme.primary,
            child: InkWell(
              onTap: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => SizedBox(height: MediaQuery.of(context).size.height * 0.85, child: cartPane),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${store.posCart.length} items · ${fmtMoney(store.posGrandTotal, sym)}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: PadmaTheme.primary),
                      onPressed: _openPaymentDialog,
                      child: const Text('Pay'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 11. INVOICE PREVIEW DIALOG
// ============================================================================
void showInvoicePreviewDialog(BuildContext context, Map<String, dynamic> sale) {
  final store = PadmaStore.instance;
  final sym = store.sym;
  final items = (sale['items'] as List?) ?? [];

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Invoice ${sale['invoiceNo'] ?? ''}'),
          IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.bluetooth_rounded, size: 17),
                    label: const Text('Bluetooth Print'),
                    onPressed: () async {
                      final printers = await HardwareService.instance.getPairedBluetoothPrinters();
                      if (!ctx.mounted) return;
                      if (printers.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('No paired Bluetooth printers found in Android settings.')),
                        );
                        return;
                      }
                      showDialog(
                        context: ctx,
                        builder: (pCtx) => SimpleDialog(
                          title: const Text('Select Bluetooth Printer'),
                          children: printers
                              .map((p) => SimpleDialogOption(
                                    onPressed: () async {
                                      Navigator.pop(pCtx);
                                      final ok = await HardwareService.instance.printReceiptBluetooth(
                                        macAddress: p.macAdress,
                                        sale: sale,
                                        shop: store.shop,
                                        settings: store.settings,
                                      );
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(content: Text(ok ? 'Printed via Bluetooth!' : 'Bluetooth print failed')),
                                        );
                                      }
                                    },
                                    child: Text('${p.name} (${p.macAdress})'),
                                  ))
                              .toList(),
                        ),
                      );
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.usb_rounded, size: 17),
                    label: const Text('USB Print'),
                    onPressed: () async {
                      final devices = await HardwareService.instance.getUsbDevices();
                      if (!ctx.mounted) return;
                      if (devices.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('No USB thermal printer detected.')),
                        );
                        return;
                      }
                      final ok = await HardwareService.instance.printReceiptUsb(
                        device: devices.first,
                        sale: sale,
                        shop: store.shop,
                        settings: store.settings,
                      );
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(ok ? 'Printed via USB!' : 'USB print failed')),
                        );
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                    label: const Text('Save PDF'),
                    onPressed: () async {
                      final pdfBytes = await HardwareService.instance.buildInvoicePdfBytes(sale, store.shop, store.settings);
                      final f = await HardwareService.instance.saveBytesLocally(pdfBytes, '${sale['invoiceNo'] ?? 'invoice'}.pdf');
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(f != null ? 'Saved to ${f.path}' : 'PDF generated')),
                        );
                      }
                    },
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: const Text('Share Bill'),
                    onPressed: () async {
                      final pdfBytes = await HardwareService.instance.buildInvoicePdfBytes(sale, store.shop, store.settings);
                      final tmpDir = await getTemporaryDirectory();
                      final file = File('${tmpDir.path}/${sale['invoiceNo'] ?? 'bill'}.pdf');
                      await file.writeAsBytes(pdfBytes, flush: true);
                      await Share.shareXFiles(
                        [XFile(file.path)],
                        text: 'Bill ${sale['invoiceNo']} — Total: ${fmtMoney(toD(sale['total']), sym)}',
                      );
                    },
                  ),
                ],
              ),
              const Divider(height: 24),
              Text((store.shop['name'] ?? 'PADMA STORE').toString().toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('Bill To: ${sale['customerName'] ?? 'Walk-in'} · ${fmtDateTime(sale['date'])}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 12),
              ...items.map((raw) {
                final it = Map<String, dynamic>.from(raw as Map);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${it['name']} (${toD(it['qty']).toStringAsFixed(0)} × ${fmtMoney(toD(it['price']), sym)})')),
                      Text(fmtMoney(toD(it['lineTotal']), sym), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                );
              }),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('TOTAL', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(fmtMoney(toD(sale['total']), sym), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Paid'),
                  Text(fmtMoney(toD(sale['amountPaid']), sym)),
                ],
              ),
              if (toD(sale['balance']) > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Balance Due', style: TextStyle(color: PadmaTheme.danger, fontWeight: FontWeight.w700)),
                    Text(fmtMoney(toD(sale['balance']), sym), style: const TextStyle(color: PadmaTheme.danger, fontWeight: FontWeight.w700)),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        FilledButton.icon(
          icon: const Icon(Icons.print_rounded, size: 17),
          label: const Text('A4 System Print'),
          onPressed: () async {
            final bytes = await HardwareService.instance.buildInvoicePdfBytes(sale, store.shop, store.settings);
            await Printing.layoutPdf(onLayout: (_) async => bytes);
          },
        ),
      ],
    ),
  );
}

// ============================================================================
// 12. PRODUCTS, INVENTORY & CATEGORIES PAGES
// ============================================================================
class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  String _q = '';

  void _openProductForm([Map<String, dynamic>? existing]) {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final skuCtrl = TextEditingController(text: existing?['sku']?.toString() ?? '');
    final barcodeCtrl = TextEditingController(text: existing?['barcode']?.toString() ?? '');
    final buyCtrl = TextEditingController(text: (existing?['purchasePrice'] ?? 0).toString());
    final sellCtrl = TextEditingController(text: (existing?['sellingPrice'] ?? 0).toString());
    final stockCtrl = TextEditingController(text: (existing?['stock'] ?? 0).toString());
    final minCtrl = TextEditingController(text: (existing?['minStock'] ?? 5).toString());
    final taxCtrl = TextEditingController(text: (existing?['tax'] ?? 0).toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Product' : 'Edit Product'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Product Name *')),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextField(controller: skuCtrl, decoration: const InputDecoration(labelText: 'SKU'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: barcodeCtrl, decoration: const InputDecoration(labelText: 'Barcode'))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextField(controller: buyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Purchase Price'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: sellCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Selling Price *'))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min Stock Alert'))),
                ]),
                const SizedBox(height: 10),
                TextField(controller: taxCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'GST / Tax %')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty || toD(sellCtrl.text) <= 0) return;
              final rec = <String, dynamic>{
                'name': nameCtrl.text.trim(),
                'sku': skuCtrl.text.trim(),
                'barcode': barcodeCtrl.text.trim(),
                'purchasePrice': toD(buyCtrl.text),
                'sellingPrice': toD(sellCtrl.text),
                'stock': toI(stockCtrl.text),
                'minStock': toI(minCtrl.text),
                'tax': toD(taxCtrl.text),
                'unit': existing?['unit'] ?? 'pcs',
                'status': 'active',
              };
              if (existing != null) {
                PadmaStore.instance.updateRecord('products', existing['id'].toString(), rec);
              } else {
                PadmaStore.instance.addRecord('products', rec);
              }
              Navigator.pop(ctx);
            },
            child: Text(existing == null ? 'Create' : 'Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('products').where((p) {
      if (_q.isEmpty) return true;
      final ql = _q.toLowerCase();
      return [p['name'], p['sku'], p['barcode']].any((v) => (v ?? '').toString().toLowerCase().contains(ql));
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(child: Text('Products (${list.length})', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
            FilledButton.icon(onPressed: () => _openProductForm(), icon: const Icon(Icons.add), label: const Text('Add Product')),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(hintText: 'Search products...', prefixIcon: Icon(Icons.search)),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No products registered.'))]
                : list.map((p) {
                    return ListTile(
                      title: Text(p['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('SKU: ${p['sku'] ?? '—'} · Stock: ${toI(p['stock'])} ${p['unit'] ?? 'pcs'}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(fmtMoney(toD(p['sellingPrice']), store.sym), style: const TextStyle(fontWeight: FontWeight.w700)),
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 19), onPressed: () => _openProductForm(p)),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 19, color: PadmaTheme.danger),
                            onPressed: () => store.removeRecord('products', p['id'].toString()),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
          ),
        ),
      ],
    );
  }
}

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final prods = store.listOf('products').where((p) => p['status'] != 'archived').toList();
    final low = prods.where((p) => toI(p['stock']) <= toI(p['minStock'])).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Inventory Control', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: low.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('All product stock levels are healthy!'))]
                : low.map((p) => ListTile(
                      leading: const Icon(Icons.warning_amber_rounded, color: PadmaTheme.warning),
                      title: Text(p['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Current: ${toI(p['stock'])} · Min Alert: ${toI(p['minStock'])}'),
                      trailing: FilledButton.tonal(
                        onPressed: () => store.updateRecord('products', p['id'].toString(), {'stock': toI(p['stock']) + 10}),
                        child: const Text('+10 Stock'),
                      ),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final cats = store.listOf('categories');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Categories', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
            FilledButton.icon(
              onPressed: () {
                final ctrl = TextEditingController();
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Add Category'),
                    content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Category Name')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      FilledButton(
                        onPressed: () {
                          if (ctrl.text.trim().isNotEmpty) {
                            store.addRecord('categories', {'name': ctrl.text.trim()});
                            Navigator.pop(ctx);
                          }
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Category'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: cats.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No categories yet.'))]
                : cats.map((cat) => ListTile(
                      title: Text(cat['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: PadmaTheme.danger),
                        onPressed: () => store.removeRecord('categories', cat['id'].toString()),
                      ),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 13. CUSTOMERS, CUSTOMER LEDGER, SUPPLIERS, SALES & PURCHASES
// ============================================================================
class CustomersPage extends StatelessWidget {
  const CustomersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('customers');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(child: Text('Customers (${list.length})', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
            FilledButton.icon(
              onPressed: () {
                final nameCtrl = TextEditingController();
                final mobCtrl = TextEditingController();
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Add Customer'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Customer Name *')),
                        const SizedBox(height: 10),
                        TextField(controller: mobCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile Number')),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      FilledButton(
                        onPressed: () {
                          if (nameCtrl.text.trim().isNotEmpty) {
                            store.addRecord('customers', {'name': nameCtrl.text.trim(), 'mobile': mobCtrl.text.trim(), 'balance': 0});
                            Navigator.pop(ctx);
                          }
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Customer'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No customers yet.'))]
                : list.map((cu) => ListTile(
                      title: Text(cu['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(cu['mobile']?.toString() ?? 'No mobile'),
                      trailing: Text(
                        toD(cu['balance']) > 0 ? 'Due: ${fmtMoney(toD(cu['balance']), store.sym)}' : 'Settled',
                        style: TextStyle(fontWeight: FontWeight.w700, color: toD(cu['balance']) > 0 ? PadmaTheme.danger : PadmaTheme.success),
                      ),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class CustomerLedgerPage extends StatelessWidget {
  const CustomerLedgerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final creditSales = store.listOf('sales').where((s) => s['status'] != 'cancelled' && toD(s['balance']) > 0.01).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Customer Ledger', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: creditSales.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('All customer credit bills are settled!'))]
                : creditSales.map((s) {
                    final due = toD(s['balance']);
                    return ListTile(
                      title: Text('${s['invoiceNo']} · ${s['customerName'] ?? 'Walk-in'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Total: ${fmtMoney(toD(s['total']), store.sym)} · Paid: ${fmtMoney(toD(s['amountPaid']), store.sym)}'),
                      trailing: FilledButton(
                        onPressed: () {
                          final amtCtrl = TextEditingController(text: due.toStringAsFixed(2));
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text('Settle ${s['invoiceNo']}'),
                              content: TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount Received')),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                FilledButton(
                                  onPressed: () {
                                    final amt = math.min(due, math.max(0.0, toD(amtCtrl.text)));
                                    if (amt <= 0) return;
                                    store.addRecord('cash_txns', {
                                      'type': 'in',
                                      'amount': amt,
                                      'method': 'Cash',
                                      'category': 'Customer Credit Payment',
                                      'customerId': s['customerId'] ?? '',
                                      'customerName': s['customerName'] ?? '',
                                      'linkedSaleId': s['id'],
                                      'reference': s['invoiceNo'],
                                      'description': 'Credit payment (${s['invoiceNo']})',
                                      'date': nowISO(),
                                    });
                                    s['amountPaid'] = toD(s['amountPaid']) + amt;
                                    s['balance'] = math.max(0.0, toD(s['total']) - toD(s['amountPaid']));
                                    if (s['customerId'] != null) {
                                      final cu = store.listOf('customers').cast<Map<String, dynamic>?>().firstWhere((c) => c?['id'] == s['customerId'], orElse: () => null);
                                      if (cu != null) {
                                        store.updateRecord('customers', cu['id'].toString(), {
                                          'balance': math.max(0.0, toD(cu['balance']) - amt),
                                        });
                                      }
                                    }
                                    Navigator.pop(ctx);
                                  },
                                  child: const Text('Record Payment'),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Text('Pay ${fmtMoney(due, store.sym)}'),
                      ),
                    );
                  }).toList(),
          ),
        ),
      ],
    );
  }
}

class SuppliersPage extends StatelessWidget {
  const SuppliersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('suppliers');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Suppliers', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No suppliers registered.'))]
                : list.map((sup) => ListTile(
                      title: Text((sup['businessName'] ?? 'Supplier').toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(sup['mobile']?.toString() ?? '—'),
                      trailing: Text('Payable: ${fmtMoney(toD(sup['balance']), store.sym)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('sales');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(child: Text('Sales Invoices (${list.length})', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
            FilledButton.icon(onPressed: () => store.setRoute('pos'), icon: const Icon(Icons.add), label: const Text('New Sale')),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No sales recorded yet.'))]
                : list.map((s) => ListTile(
                      title: Text('${s['invoiceNo']} · ${s['customerName'] ?? 'Walk-in'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(fmtDateTime(s['date'])),
                      trailing: Text(fmtMoney(toD(s['total']), store.sym), style: const TextStyle(fontWeight: FontWeight.w800)),
                      onTap: () => showInvoicePreviewDialog(context, s),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class PurchasesPage extends StatelessWidget {
  const PurchasesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('purchases');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Purchases', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No purchases recorded yet.'))]
                : list.map((p) => ListTile(
                      title: Text('${p['invoiceNo']} · ${p['supplierName'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(fmtDate(p['date'])),
                      trailing: Text(fmtMoney(toD(p['total']), store.sym), style: const TextStyle(fontWeight: FontWeight.w700)),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 14. STAFF, ATTENDANCE, PAYROLL, TASKS & CALENDAR
// ============================================================================
class StaffPage extends StatelessWidget {
  const StaffPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('staff');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Staff Directory', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No staff members registered.'))]
                : list.map((st) => ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(st['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${st['designation'] ?? st['role'] ?? 'Staff'} · ${st['mobile'] ?? ''}'),
                      trailing: Text(fmtMoney(toD(st['salary']), store.sym), style: const TextStyle(fontWeight: FontWeight.w700)),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final staff = store.listOf('staff');
    final today = todayISO();
    final att = store.listOf('attendance').where((a) => a['date'] == today).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Attendance ($today)', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: staff.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('Add staff first.'))]
                : staff.map((st) {
                    final rec = att.cast<Map<String, dynamic>?>().firstWhere((a) => a?['staffId'] == st['id'], orElse: () => null);
                    final status = rec?['status']?.toString() ?? '';
                    return ListTile(
                      title: Text(st['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(status.isEmpty ? 'Not marked' : 'Status: $status'),
                      trailing: Wrap(
                        spacing: 4,
                        children: ['P', 'A', 'H', 'L'].map((code) {
                          final sel = status == code;
                          return ChoiceChip(
                            label: Text(code),
                            selected: sel,
                            onSelected: (_) {
                              final item = {'staffId': st['id'], 'date': today, 'status': code, 'notes': ''};
                              (store.data['attendance'] as List).removeWhere((a) => a['date'] == today && a['staffId'] == st['id']);
                              (store.data['attendance'] as List).insert(0, item);
                              store.notifyListeners();
                              store.api.call('attendance.bulk', {'records': [item]}).catchError((_) => <String, dynamic>{});
                            },
                          );
                        }).toList(),
                      ),
                    );
                  }).toList(),
          ),
        ),
      ],
    );
  }
}

class PayrollPage extends StatelessWidget {
  const PayrollPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final rows = store.listOf('payroll');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Payroll', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: rows.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No payroll records generated yet.'))]
                : rows.map((p) => ListTile(
                      title: Text((p['staffName'] ?? 'Employee').toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Month ${p['month']}/${p['year']} · Status: ${p['status']}'),
                      trailing: Text(fmtMoney(toD(p['netPay'] ?? p['net']), store.sym), style: const TextStyle(fontWeight: FontWeight.w800)),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('tasks');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Tasks', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No tasks assigned.'))]
                : list.map((t) => CheckboxListTile(
                      value: t['status'] == 'Completed',
                      title: Text(t['title'].toString()),
                      subtitle: Text('Priority: ${t['priority'] ?? 'Medium'} · Due: ${fmtDate(t['dueDate'])}'),
                      onChanged: (v) => store.updateRecord('tasks', t['id'].toString(), {'status': v == true ? 'Completed' : 'Pending'}),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final evts = store.listOf('events');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Calendar & Events', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: evts.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No scheduled events.'))]
                : evts.map((e) => ListTile(
                      leading: const Icon(Icons.event_rounded, color: PadmaTheme.primary),
                      title: Text(e['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${fmtDate(e['date'])} · ${e['category'] ?? 'Business'}'),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 15. CASH, EXPENSES, ANALYTICS, SHOP, SETTINGS & BACKUP
// ============================================================================
class CashPage extends StatelessWidget {
  const CashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final txns = store.listOf('cashTxns');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(child: Text('Cash Management · ${fmtMoney(store.cashBalance, store.sym)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: txns.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No cash transactions yet.'))]
                : txns.take(40).map((t) {
                    final isIn = t['type'] == 'in';
                    return ListTile(
                      leading: Icon(isIn ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, color: isIn ? PadmaTheme.success : PadmaTheme.danger),
                      title: Text((t['description'] ?? t['category'] ?? 'Transaction').toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(fmtDateTime(t['date'])),
                      trailing: Text(
                        '${isIn ? '+' : '-'}${fmtMoney(toD(t['amount']), store.sym)}',
                        style: TextStyle(fontWeight: FontWeight.w700, color: isIn ? PadmaTheme.success : PadmaTheme.danger),
                      ),
                    );
                  }).toList(),
          ),
        ),
      ],
    );
  }
}

class ExpensesPage extends StatelessWidget {
  const ExpensesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final list = store.listOf('expenses');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(child: Text('Expenses (${fmtMoney(store.totalExpenses, store.sym)})', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
            FilledButton.icon(
              onPressed: () {
                final catCtrl = TextEditingController(text: 'Miscellaneous');
                final amtCtrl = TextEditingController();
                final descCtrl = TextEditingController();
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Add Expense'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category')),
                        const SizedBox(height: 10),
                        TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount *')),
                        const SizedBox(height: 10),
                        TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      FilledButton(
                        onPressed: () {
                          final amt = toD(amtCtrl.text);
                          if (amt <= 0) return;
                          store.addRecord('expenses', {'category': catCtrl.text.trim(), 'amount': amt, 'description': descCtrl.text.trim(), 'date': todayISO(), 'paymentMethod': 'Cash'});
                          store.addRecord('cash_txns', {'type': 'out', 'amount': amt, 'method': 'Cash', 'category': 'Expense', 'description': descCtrl.text.trim(), 'date': nowISO()});
                          Navigator.pop(ctx);
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Expense'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: list.isEmpty
                ? [const Padding(padding: EdgeInsets.all(32), child: Text('No expenses recorded.'))]
                : list.map((e) => ListTile(
                      title: Text((e['description'] ?? e['category']).toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${e['category']} · ${fmtDate(e['date'])}'),
                      trailing: Text(fmtMoney(toD(e['amount']), store.sym), style: const TextStyle(fontWeight: FontWeight.w700)),
                    )).toList(),
          ),
        ),
      ],
    );
  }
}

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PadmaStore.instance;
    final sym = s.sym;
    final net = s.totalRevenue - s.totalExpenses;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Analytics & Financial Summary', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _row('Total Revenue', fmtMoney(s.totalRevenue, sym)),
                const Divider(),
                _row('Total Operating Expenses', fmtMoney(s.totalExpenses, sym)),
                const Divider(),
                _row('Net Profit / Loss', fmtMoney(net, sym), bold: true, color: net >= 0 ? PadmaTheme.success : PadmaTheme.danger),
                const Divider(),
                _row('Customer Receivables (Due)', fmtMoney(s.totalReceivables, sym)),
                const Divider(),
                _row('Supplier Payables', fmtMoney(s.totalPayables, sym)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(String k, String v, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
          Text(v, style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final sh = store.shop;
    final nameCtrl = TextEditingController(text: sh['name']?.toString() ?? '');
    final ownerCtrl = TextEditingController(text: sh['ownerName']?.toString() ?? '');
    final gstCtrl = TextEditingController(text: sh['gstin']?.toString() ?? '');
    final addrCtrl = TextEditingController(text: sh['address']?.toString() ?? '');
    final cityCtrl = TextEditingController(text: sh['city']?.toString() ?? '');

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Shop Registration & Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Shop Name')),
                const SizedBox(height: 12),
                TextField(controller: ownerCtrl, decoration: const InputDecoration(labelText: 'Owner Name')),
                const SizedBox(height: 12),
                TextField(controller: gstCtrl, decoration: const InputDecoration(labelText: 'GSTIN')),
                const SizedBox(height: 12),
                TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Address')),
                const SizedBox(height: 12),
                TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City')),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    final patch = {
                      'name': nameCtrl.text.trim(),
                      'ownerName': ownerCtrl.text.trim(),
                      'gstin': gstCtrl.text.trim(),
                      'address': addrCtrl.text.trim(),
                      'city': cityCtrl.text.trim(),
                    };
                    (store.data['shop'] as Map).addAll(patch);
                    store.notifyListeners();
                    await store.api.updateSettings(patch, {}).catchError((_) => <String, dynamic>{});
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shop profile updated')));
                    }
                  },
                  child: const Text('Save Shop Details'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    final st = store.settings;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Settings', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch between light and dark theme'),
                value: store.themeMode == ThemeMode.dark,
                onChanged: (_) => store.toggleTheme(),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('GST Mode'),
                subtitle: Text('Current: ${(st['gstMode'] ?? 'none').toString().toUpperCase()}'),
                trailing: DropdownButton<String>(
                  value: ['regular', 'composition', 'none'].contains(st['gstMode']) ? st['gstMode'] : 'none',
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('Non-GST')),
                    DropdownMenuItem(value: 'regular', child: Text('Regular GST')),
                    DropdownMenuItem(value: 'composition', child: Text('Composition')),
                  ],
                  onChanged: (v) async {
                    if (v == null) return;
                    (store.data['settings'] as Map)['gstMode'] = v;
                    store.notifyListeners();
                    await store.api.updateSettings({}, {'gstMode': v}).catchError((_) => <String, dynamic>{});
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class BackupPage extends StatelessWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = PadmaStore.instance;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Backup & Local Storage', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Export a complete JSON snapshot of your shop database to local device storage.'),
                const SizedBox(height: 14),
                FilledButton.icon(
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Save Full JSON Backup Locally'),
                  onPressed: () async {
                    final jsonStr = const JsonEncoder.withIndent('  ').convert(store.data);
                    final file = await HardwareService.instance.saveBytesLocally(
                      Uint8List.fromList(utf8.encode(jsonStr)),
                      'padma-backup-${todayISO()}.json',
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(file != null ? 'Backup saved: ${file.path}' : 'Backup exported')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'dart:convert';

import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/widgets/stelliform_logo.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:dobrak_mandiri_app/data/models/transaction_item.dart';
import 'package:dobrak_mandiri_app/data/models/user_session.dart';
import 'package:dobrak_mandiri_app/data/repositories/auth_repository.dart';
import 'package:dobrak_mandiri_app/data/repositories/inventory_repository.dart';
import 'package:dobrak_mandiri_app/data/repositories/transaction_repository.dart';
import 'package:dobrak_mandiri_app/data/services/api_client.dart';
import 'package:dobrak_mandiri_app/data/services/auth_service.dart';
import 'package:dobrak_mandiri_app/data/services/local_storage_service.dart';
import 'package:dobrak_mandiri_app/data/services/stock_service.dart';
import 'package:dobrak_mandiri_app/data/services/transaction_service.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/pages/cashier_dashboard_page.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/pages/inventory_dashboard_page.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/pages/owner_dashboard_page.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/pages/inventory_list_page.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_detail_sheet.dart';
import 'package:dobrak_mandiri_app/features/inventory/presentation/widgets/product_form_dialog.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/pages/pos_order_page.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/cart_summary_panel.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/item_discount_dialog.dart';
import 'package:dobrak_mandiri_app/features/pos/presentation/widgets/payment_checkout_dialog.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/pages/sales_report_page.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/pages/transaction_history_page.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/revenue_line_chart.dart';
import 'package:dobrak_mandiri_app/features/reports/presentation/widgets/transaction_detail_sheet.dart';
import 'package:dobrak_mandiri_app/main.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:dobrak_mandiri_app/providers/pos_provider.dart';
import 'package:dobrak_mandiri_app/providers/report_provider.dart';
import 'package:dobrak_mandiri_app/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

ApiClient _buildStandardMockClient() {
  return ApiClient(
    httpClient: MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'token': 'jwt-kasir-token',
            'data': {
              'token': 'jwt-kasir-token',
              'user': {
                'nama': 'Budi Kasir',
                'email': 'kasir@dobrakmandiri.local',
                'role': 'KASIR',
              },
            },
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/kategori')) {
        return http.Response(
          jsonEncode([
            {'id_kategori': 1, 'nama_kategori': 'Bahan Bangunan'},
            {'id_kategori': 2, 'nama_kategori': 'Cat & Pelapis'},
          ]),
          200,
        );
      }
      if (request.url.path.endsWith('/stok') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id_produk': 1,
                'kode_sku': 'SKU-1001',
                'nama_produk': 'Semen Portland 50kg',
                'kategori': 'Bahan Bangunan',
                'harga': 68000,
                'kuantitas': 120,
                'stok_minimum': 20,
                'satuan': 'Sak',
              },
              {
                'id_produk': 2,
                'kode_sku': 'SKU-QA-003',
                'nama_produk': 'Cat Uji QA 1kg',
                'kategori': 'Cat & Pelapis',
                'harga': 15000,
                'kuantitas': 8,
                'stok_minimum': 5,
                'satuan': 'Kaleng',
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/transaksi') && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id_transaksi': 101,
              'nomor_struk': 'INV/2026/12/0101',
            },
          }),
          201,
        );
      }
      if (request.url.path.endsWith('/transaksi') && request.method == 'GET') {
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'App launches to WelcomeLoginPage, authenticates Cashier, and completes POS checkout with real-time stock deduction',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          dependencies: AppDependencies.create(
            apiClient: _buildStandardMockClient(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verifikasi halaman awal saat belum login
      expect(find.text('STELLIFORM by'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);

      // 2. Masuk ke halaman Login dan login sebagai Kasir
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'kasir@dobrakmandiri.local',
      );
      await tester.enterText(find.byType(TextFormField).last, 'secret123');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      // 3. Verifikasi Dashboard Kasir
      expect(find.text('Dashboard Kasir'), findsOneWidget);
      expect(find.text('Pesanan Baru'), findsOneWidget);

      // 4. Buka modul POS / Pesanan Baru
      await tester.tap(find.text('Pesanan Baru'));
      await tester.pumpAndSettle();

      expect(find.text('Semen Portland 50kg'), findsOneWidget);
      expect(find.textContaining('Stok: 120 Sak'), findsOneWidget);

      // 5. BUG-008: Filter kategori "Bahan Bangunan" menyembunyikan "Cat Uji QA 1kg"
      await tester.tap(find.text('Bahan Bangunan'));
      await tester.pumpAndSettle();
      expect(find.text('Semen Portland 50kg'), findsOneWidget);
      expect(find.text('Cat Uji QA 1kg'), findsNothing);

      // 6. Pilih 1 item Semen Portland 50kg & tap Proses Bayar
      await tester.tap(find.text('Pilih').first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Proses Bayar'));
      await tester.pumpAndSettle();

      // 7. Pastikan hanya Tunai & Transfer Manual yang tersedia (TIDAK ada QRIS)
      expect(find.text('Tunai'), findsOneWidget);
      expect(find.text('Transfer Manual'), findsOneWidget);
      expect(find.textContaining('QRIS'), findsNothing);

      // 8. Tekan Uang Pas dan Konfirmasi Bayar
      await tester.tap(find.text('Uang Pas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konfirmasi Bayar'));
      await tester.pumpAndSettle();

      // 9. Nota Faktur resmi tampil
      expect(find.text('Nota Faktur Pembayaran'), findsOneWidget);
      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      // 10. Stok Semen Portland 50kg berkurang otomatis dari 120 menjadi 119 secara real-time!
      expect(find.textContaining('Stok: 119 Sak'), findsOneWidget);
    },
  );

  testWidgets('BUG-003 & BUG-004: Kasir cannot see Tambah Barang or stock mutation actions in ProductDetailSheet', (tester) async {
    final storage = LocalStorageService();
    await storage.saveSession(
      const UserSession(
        token: 'kasir-token',
        name: 'Kasir',
        email: 'kasir@test.local',
        rawRole: 'KASIR',
      ),
    );
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    await invRepo.loadProducts();

    final authProvider = AuthProvider(
      authRepository: AuthRepository(
        authService: AuthService(apiClient: apiClient, localStorage: storage),
        localStorage: storage,
      ),
    );
    await authProvider.initialize();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider(
            create: (_) => InventoryProvider(inventoryRepository: invRepo),
          ),
        ],
        child: const MaterialApp(home: InventoryListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tambah Barang'), findsNothing);

    await tester.tap(find.text('Semen Portland 50kg'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductDetailSheet), findsOneWidget);
    expect(find.text('Restock'), findsNothing);
    expect(find.text('Keluar'), findsNothing);
    expect(find.text('Edit Data Produk & Harga'), findsNothing);
  });

  testWidgets('BUG-007: ProductFormDialog displays duplicate SKU error inline inside dialog', (tester) async {
    final storage = LocalStorageService();
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    await invRepo.loadProducts();

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => InventoryProvider(inventoryRepository: invRepo),
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const ProductFormDialog(),
                ),
                child: const Text('Open Form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Form'));
    await tester.pumpAndSettle();

    // Masukkan SKU yang sudah terdaftar (SKU-1001) + isi Nama & Harga
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'SKU-1001');
    await tester.enterText(fields.at(1), 'Barang Duplikat');
    await tester.enterText(fields.at(2), '50000');
    await tester.tap(find.text('Simpan Barang'));
    await tester.pumpAndSettle();

    // Error harus tampil langsung di dalam dialog (inline di bawah Kode SKU)
    expect(find.textContaining('sudah terdaftar'), findsOneWidget);
    expect(find.byType(ProductFormDialog), findsOneWidget);
  });

  testWidgets('BUG-009: ItemDiscountDialog size does not shift when toggling Nominal vs Persen', (tester) async {
    final storage = LocalStorageService();
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    final trxRepo = TransactionRepository(
      transactionService: TransactionService(
        apiClient: apiClient,
        localStorage: storage,
      ),
      localStorage: storage,
      inventoryRepository: invRepo,
    );

    const item = CartItem(
      product: Product(
        id: 1,
        sku: 'SKU-1',
        name: 'Semen Portland 50kg',
        category: 'Bahan Bangunan',
        price: 70000,
        stock: 10,
        unit: 'Sak',
      ),
      quantity: 2,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => PosProvider(
          inventoryRepository: invRepo,
          transactionRepository: trxRepo,
        ),
        child: const MaterialApp(
          home: Scaffold(
            body: ItemDiscountDialog(cartItem: item),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final initialSize = tester.getSize(find.byType(AlertDialog));
    await tester.tap(find.text('Persen (%)'));
    await tester.pumpAndSettle();
    final switchedSize = tester.getSize(find.byType(AlertDialog));

    expect(switchedSize, equals(initialSize));
  });

  testWidgets('BUG-013: Weekly report opens localized Indonesian Monday-Sunday week picker', (tester) async {
    final storage = LocalStorageService();
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    final trxRepo = TransactionRepository(
      transactionService: TransactionService(
        apiClient: apiClient,
        localStorage: storage,
      ),
      localStorage: storage,
      inventoryRepository: invRepo,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ReportProvider(transactionRepository: trxRepo),
        child: const MaterialApp(home: SalesReportPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mingguan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calendar_today));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Minggu Laporan'), findsOneWidget);
    expect(find.textContaining('Senin–Minggu:'), findsOneWidget);
    expect(find.text('Select date'), findsNothing);
    expect(find.text('Pilih'), findsOneWidget);
  });

  testWidgets('BUG-015, BUG-016 & BUG-017: handles 2.0x text scaling on Dashboard and landscape scroll on Cart & Inventory', (tester) async {
    final storage = LocalStorageService();
    await storage.saveSession(
      const UserSession(
        token: 'kasir-token',
        name: 'Kasir Utama',
        email: 'kasir@pos.local',
        rawRole: 'KASIR',
      ),
    );
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    await invRepo.loadProducts();
    final trxRepo = TransactionRepository(
      transactionService: TransactionService(
        apiClient: apiClient,
        localStorage: storage,
      ),
      localStorage: storage,
      inventoryRepository: invRepo,
    );
    final authProvider = AuthProvider(
      authRepository: AuthRepository(
        authService: AuthService(apiClient: apiClient, localStorage: storage),
        localStorage: storage,
      ),
    );
    await authProvider.initialize();
    final invProvider = InventoryProvider(inventoryRepository: invRepo);
    final repProvider = ReportProvider(transactionRepository: trxRepo);
    final posProvider = PosProvider(
      inventoryRepository: invRepo,
      transactionRepository: trxRepo,
    );

    // BUG-015: Dashboard Kasir pada font scale 2.0x tanpa overflow/ellipsis
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: invProvider),
          ChangeNotifierProvider.value(value: repProvider),
        ],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: CashierDashboardPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rekap mingguan & bulanan'), findsOneWidget);
    expect(find.text('Arsip nota & faktur'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // BUG-016: Landscape modal keranjang tetap menampilkan item dan dapat digulir
    await tester.binding.setSurfaceSize(const Size(800, 360));
    posProvider.addItem(invRepo.products[0]);
    posProvider.addItem(invRepo.products[1]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: invProvider),
          ChangeNotifierProvider.value(value: repProvider),
          ChangeNotifierProvider.value(value: posProvider),
        ],
        child: const MaterialApp(home: PosOrderPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keranjang & Diskon'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang (2 Item)'), findsOneWidget);
    expect(find.text('Cat Uji QA 1kg'), findsWidgets);
    expect(tester.takeException(), isNull);

    // BUG-017: InventoryListPage pada Landscape ikut menggulirkan header & filter
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: invProvider),
        ],
        child: const MaterialApp(home: InventoryListPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('BUG-005: ProductDetailSheet applies bottom SafeArea padding above Android navigation bar', (tester) async {
    final storage = LocalStorageService();
    await storage.saveSession(
      const UserSession(
        token: 'inv-token',
        name: 'Staf Gudang',
        email: 'gudang@test.local',
        rawRole: 'GUDANG',
      ),
    );
    final apiClient = _buildStandardMockClient();
    final authProvider = AuthProvider(
      authRepository: AuthRepository(
        authService: AuthService(apiClient: apiClient, localStorage: storage),
        localStorage: storage,
      ),
    );
    await authProvider.initialize();

    const product = Product(
      id: 1,
      sku: 'SKU-1001',
      name: 'Semen Uji',
      category: 'Bahan Bangunan',
      price: 70000,
      stock: 10,
      unit: 'Sak',
    );

    await tester.binding.setSurfaceSize(const Size(400, 800));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: authProvider,
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(400, 800),
              padding: EdgeInsets.only(bottom: 48),
              viewPadding: EdgeInsets.only(bottom: 48),
            ),
            child: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: ProductDetailSheet(product: product),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final editBtnRect = tester.getRect(find.text('Edit Data Produk & Harga'));
    expect(editBtnRect.bottom, lessThanOrEqualTo(800 - 48));
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('BUG-015 sweep: Inventory/Owner dashboards, Reports, History, and Checkout dialog render without overflow at 2.0x text scale', (tester) async {
    final storage = LocalStorageService();
    await storage.saveSession(
      const UserSession(
        token: 'owner-token',
        name: 'Manager Toko Panjang Nama',
        email: 'manager@dobrakmandiri.local',
        rawRole: 'OWNER',
      ),
    );
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    await invRepo.loadProducts();
    final trxRepo = TransactionRepository(
      transactionService: TransactionService(
        apiClient: apiClient,
        localStorage: storage,
      ),
      localStorage: storage,
      inventoryRepository: invRepo,
    );
    final authProvider = AuthProvider(
      authRepository: AuthRepository(
        authService: AuthService(apiClient: apiClient, localStorage: storage),
        localStorage: storage,
      ),
    );
    await authProvider.initialize();
    final invProvider = InventoryProvider(inventoryRepository: invRepo);
    final repProvider = ReportProvider(transactionRepository: trxRepo);
    final posProvider = PosProvider(
      inventoryRepository: invRepo,
      transactionRepository: trxRepo,
    );
    posProvider.addItem(invRepo.products[0]);

    await tester.binding.setSurfaceSize(const Size(390, 844));

    for (final page in const <Widget>[
      InventoryDashboardPage(),
      OwnerDashboardPage(),
      SalesReportPage(),
      TransactionHistoryPage(),
      Scaffold(body: PaymentCheckoutDialog()),
    ]) {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: invProvider),
            ChangeNotifierProvider.value(value: repProvider),
            ChangeNotifierProvider.value(value: posProvider),
          ],
          child: MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
              child: page,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Overflow in $page');
    }

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('IMP-001: OwnerDashboardPage and SalesReportPage use RevenueLineChart with Mingguan, Bulanan, and Kustom (no Harian)', (tester) async {
    final storage = LocalStorageService();
    await storage.saveSession(
      const UserSession(
        token: 'owner-token',
        name: 'Owner Toko',
        email: 'owner@dobrakmandiri.local',
        rawRole: 'OWNER',
      ),
    );
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    await invRepo.loadProducts();
    final trxRepo = TransactionRepository(
      transactionService: TransactionService(
        apiClient: apiClient,
        localStorage: storage,
      ),
      localStorage: storage,
      inventoryRepository: invRepo,
    );
    final authProvider = AuthProvider(
      authRepository: AuthRepository(
        authService: AuthService(apiClient: apiClient, localStorage: storage),
        localStorage: storage,
      ),
    );
    await authProvider.initialize();
    final invProvider = InventoryProvider(inventoryRepository: invRepo);
    final repProvider = ReportProvider(transactionRepository: trxRepo);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: invProvider),
          ChangeNotifierProvider.value(value: repProvider),
        ],
        child: const MaterialApp(home: OwnerDashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RevenueLineChart), findsOneWidget);
    expect(find.text('Mingguan'), findsOneWidget);
    expect(find.text('Bulanan'), findsOneWidget);
    expect(find.text('Kustom'), findsOneWidget);
    expect(find.text('Harian'), findsNothing);

    await tester.tap(find.text('Kustom'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: repProvider,
        child: const MaterialApp(home: SalesReportPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RevenueLineChart), findsOneWidget);
    expect(find.text('Mingguan'), findsOneWidget);
    expect(find.text('Bulanan'), findsOneWidget);
    expect(find.text('Kustom'), findsOneWidget);
    expect(find.text('Harian'), findsNothing);

    await tester.tap(find.text('Kustom'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calendar_today));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Rentang Tanggal'), findsOneWidget);
    expect(find.text('Terapkan'), findsOneWidget);
  });

  testWidgets('IMP-002 & IMP-003: Inventory summary cards are static, search excludes location, and Lokasi dropdown filters location', (tester) async {
    final storage = LocalStorageService();
    await storage.saveSession(
      const UserSession(
        token: 'gudang-token',
        name: 'Staf Gudang',
        email: 'gudang@dobrakmandiri.local',
        rawRole: 'GUDANG',
      ),
    );
    final apiClient = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/kategori')) {
          return http.Response(
            jsonEncode([
              {'id_kategori': 1, 'nama_kategori': 'Bahan Bangunan'},
              {'id_kategori': 2, 'nama_kategori': 'Cat & Pelapis'},
            ]),
            200,
          );
        }
        if (request.url.path.endsWith('/stok') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id_produk': 1,
                  'kode_sku': 'SKU-1001',
                  'nama_produk': 'Semen Portland',
                  'kategori': 'Bahan Bangunan',
                  'harga': 68000,
                  'kuantitas': 100,
                  'stok_minimum': 20,
                  'lokasi': 'Gudang Utama',
                  'satuan': 'Sak',
                },
                {
                  'id_produk': 2,
                  'kode_sku': 'SKU-2002',
                  'nama_produk': 'Cat Tembok',
                  'kategori': 'Cat & Pelapis',
                  'harga': 45000,
                  'kuantitas': 3,
                  'stok_minimum': 5,
                  'lokasi': 'Rak Depan',
                  'satuan': 'Kaleng',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      }),
    );

    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    await invRepo.loadProducts();

    final authProvider = AuthProvider(
      authRepository: AuthRepository(
        authService: AuthService(apiClient: apiClient, localStorage: storage),
        localStorage: storage,
      ),
    );
    await authProvider.initialize();
    final invProvider = InventoryProvider(inventoryRepository: invRepo);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: invProvider),
        ],
        child: const MaterialApp(home: InventoryListPage()),
      ),
    );
    await tester.pumpAndSettle();

    // IMP-002: Tapping Menipis summary card must NOT filter the list
    await tester.tap(find.text('Menipis').first);
    await tester.pumpAndSettle();
    expect(find.text('Semen Portland'), findsOneWidget);
    expect(find.text('Cat Tembok'), findsOneWidget);

    // Status dropdown still filters properly
    await tester.tap(find.text('Semua Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stok Menipis').last);
    await tester.pumpAndSettle();
    expect(find.text('Semen Portland'), findsNothing);
    expect(find.text('Cat Tembok'), findsOneWidget);

    // Reset Status dropdown
    await tester.tap(find.text('Stok Menipis').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua Status').last);
    await tester.pumpAndSettle();

    // IMP-003: Searching location keyword 'Gudang Utama' must NOT match items
    await tester.enterText(find.byType(TextField), 'Gudang Utama');
    await tester.pumpAndSettle();
    expect(find.text('Semen Portland'), findsNothing);
    expect(find.text('Cat Tembok'), findsNothing);
    expect(find.text('Tidak ada barang sesuai filter'), findsOneWidget);

    // Searching by SKU still matches
    await tester.enterText(find.byType(TextField), 'SKU-2002');
    await tester.pumpAndSettle();
    expect(find.text('Cat Tembok'), findsOneWidget);
    expect(find.text('Semen Portland'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    // Filtering by Lokasi dropdown isolates items by storage location
    await tester.tap(find.text('Semua Lokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rak Depan').last);
    await tester.pumpAndSettle();
    expect(find.text('Cat Tembok'), findsOneWidget);
    expect(find.text('Semen Portland'), findsNothing);

    // Verify 4 filter dropdowns render without overflow at 2.0x text scale on 390x844
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: invProvider),
        ],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: InventoryListPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('IMP-004: ItemDiscountDialog rejects nominal discount exceeding Subtotal Kotor', (tester) async {
    final storage = LocalStorageService();
    final apiClient = _buildStandardMockClient();
    final invRepo = InventoryRepository(
      stockService: StockService(apiClient: apiClient, localStorage: storage),
      localStorage: storage,
    );
    final trxRepo = TransactionRepository(
      transactionService: TransactionService(
        apiClient: apiClient,
        localStorage: storage,
      ),
      localStorage: storage,
      inventoryRepository: invRepo,
    );

    const product = Product(
      id: 1,
      sku: 'SKU-1',
      name: 'Cat Dasar 1kg',
      category: 'Cat & Pelapis',
      price: 30000,
      stock: 10,
      unit: 'Kaleng',
    );
    final posProvider = PosProvider(
      inventoryRepository: invRepo,
      transactionRepository: trxRepo,
    );
    posProvider.addItem(product);
    posProvider.setItemQuantity(product, 2); // Subtotal Kotor = Rp 60.000

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: posProvider,
        child: MaterialApp(
          home: Scaffold(
            body: ItemDiscountDialog(cartItem: posProvider.cartItems.first),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Input Rp 100.000.000 (> Rp 60.000) -> inline error must appear & save must block
    await tester.enterText(find.byType(TextField).last, '100000000');
    await tester.pumpAndSettle();

    expect(
      find.textContaining('tidak boleh melebihi Subtotal Kotor'),
      findsOneWidget,
    );

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(ItemDiscountDialog), findsOneWidget);
    expect(posProvider.cartItems.first.discountValue, equals(0));

    // Input valid nominal discount Rp 10.000 -> warning disappears & saves cleanly
    await tester.enterText(find.byType(TextField).last, '10000');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('tidak boleh melebihi Subtotal Kotor'),
      findsNothing,
    );

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(ItemDiscountDialog), findsNothing);
    expect(posProvider.cartItems.first.discountValue, equals(10000));

    // Also verify Global Discount dialog in CartSummaryPanel validates nominal <= subtotalAfterItemDiscount (Rp 50.000)
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: posProvider,
        child: MaterialApp(
          key: const ValueKey('global-discount-app'),
          home: Scaffold(
            body: CartSummaryPanel(onProceedCheckout: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Diskon Global'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '999999');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('tidak boleh melebihi subtotal'),
      findsOneWidget,
    );

    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('Atur Diskon Global'), findsOneWidget);
    expect(posProvider.globalDiscountValue, equals(0));

    await tester.enterText(find.byType(TextField), '5000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('Atur Diskon Global'), findsNothing);
    expect(posProvider.globalDiscountValue, equals(5000));
  });

  testWidgets('Anti-Slop Remake: Theme toggle works end-to-end, NavigationBar/Rail adapt cleanly, and TransactionDetailSheet drops fake Cetak Nota', (tester) async {
    // 1. Light/Dark toggle & keyboard Done login inside MyApp
    await tester.pumpWidget(
      MyApp(
        dependencies: AppDependencies.create(
          apiClient: _buildStandardMockClient(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StelliformLogo), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    expect(find.byType(StelliformLogo), findsOneWidget);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(StelliformLogo), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'kasir@dobrakmandiri.local',
    );
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Kasir'), findsOneWidget);

    // 2. NavigationBar on narrow mobile (<720) vs NavigationRail on wide tablet (>=720)
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(1100, 760));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(StelliformLogo), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);

    // 2b. Compact NavigationRail (between 720 and 959 width) displays compact logo without DM text badge
    await tester.binding.setSurfaceSize(const Size(800, 760));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(StelliformLogo), findsOneWidget);
    expect(find.text('DM'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);

    // 3. TransactionDetailSheet in Dark Theme removes dead Cetak Nota button
    final sampleTrx = Transaction(
      id: 99,
      invoiceNumber: 'INV/REMAKE/0099',
      timestamp: DateTime(2026, 12, 4, 10, 30),
      cashierName: 'Budi Kasir',
      items: const [
        TransactionItem(
          productId: 1,
          sku: 'SKU-1001',
          productName: 'Semen Portland 50kg',
          unitPrice: 68000,
          quantity: 1,
        ),
      ],
      grossSubtotal: 68000,
      subtotal: 68000,
      ppn: 7480,
      grandTotal: 75480,
      paymentMethod: PaymentMethod.cash,
      cashPaid: 80000,
      change: 4520,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: Scaffold(
            body: TransactionDetailSheet(transaction: sampleTrx),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Salin Teks Nota'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);
    expect(find.text('Cetak Nota'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

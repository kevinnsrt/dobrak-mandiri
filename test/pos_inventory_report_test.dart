import 'dart:convert';
import 'dart:io';

import 'package:dobrak_mandiri_app/core/config/api_config.dart';
import 'package:dobrak_mandiri_app/data/models/cart_item.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/data/models/sales_report.dart';
import 'package:dobrak_mandiri_app/data/models/transaction.dart';
import 'package:dobrak_mandiri_app/data/models/transaction_item.dart';
import 'package:dobrak_mandiri_app/data/models/user_session.dart';
import 'package:dobrak_mandiri_app/data/repositories/inventory_repository.dart';
import 'package:dobrak_mandiri_app/data/repositories/transaction_repository.dart';
import 'package:dobrak_mandiri_app/data/services/api_client.dart';
import 'package:dobrak_mandiri_app/data/services/local_storage_service.dart';
import 'package:dobrak_mandiri_app/data/services/stock_service.dart';
import 'package:dobrak_mandiri_app/data/services/transaction_service.dart';
import 'package:dobrak_mandiri_app/providers/inventory_provider.dart';
import 'package:dobrak_mandiri_app/providers/pos_provider.dart';
import 'package:dobrak_mandiri_app/providers/report_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Models serialization & calculation', () {
    test('Product parses flexible API JSON and computes stock alerts', () {
      final product = Product.fromJson({
        'id_produk': 12,
        'kode_sku': 'SKU-202',
        'nama_produk': 'Semen Tiga Roda 50kg',
        'kategori': {'id': 1, 'nama_kategori': 'Bahan Bangunan'},
        'harga_jual': 70000,
        'kuantitas': 5,
        'stok_minimum': 10,
        'lokasi': 'Gudang A',
        'satuan': 'Sak',
      });

      expect(product.id, equals(12));
      expect(product.sku, equals('SKU-202'));
      expect(product.name, equals('Semen Tiga Roda 50kg'));
      expect(product.category, equals('Bahan Bangunan'));
      expect(product.price, equals(70000.0));
      expect(product.stock, equals(5));
      expect(product.isLowStock, isTrue);
      expect(product.isOutOfStock, isFalse);

      final roundTrip = Product.fromJson(product.toJson());
      expect(roundTrip.id, equals(product.id));
      expect(roundTrip.sku, equals(product.sku));
      expect(roundTrip.stock, equals(product.stock));
    });

    test('Transaction serializes and generates official Nota/Faktur text', () {
      final trx = Transaction(
        id: 99,
        invoiceNumber: 'INV/20261126/0001',
        timestamp: DateTime(2026, 11, 26, 10, 30),
        cashierName: 'Budi Kasir',
        customerName: 'Proyek Pak Andi',
        items: const [
          TransactionItem(
            productId: 1,
            sku: 'SKU-1001',
            productName: 'Semen Portland 50kg',
            unit: 'Sak',
            unitPrice: 68000,
            quantity: 2,
            discountType: DiscountType.nominal,
            discountValue: 6000,
            discountAmount: 6000,
          ),
        ],
        grossSubtotal: 136000,
        totalItemDiscount: 6000,
        globalDiscountAmount: 10000,
        subtotal: 120000,
        ppn: 0,
        grandTotal: 120000,
        paymentMethod: PaymentMethod.manualTransfer,
        transferReference: 'BCA - Ref 55412',
        cashPaid: 120000,
        change: 0,
      );

      final parsed = Transaction.fromJson(trx.toJson());
      expect(parsed.invoiceNumber, equals('INV/20261126/0001'));
      expect(parsed.paymentMethod, equals(PaymentMethod.manualTransfer));
      expect(parsed.totalDiscount, equals(16000.0));
      expect(parsed.grandTotal, equals(120000.0));

      final receipt = trx.toReceiptText();
      expect(receipt, contains('PT DOBRAK MANDIRI'));
      expect(receipt, contains('INV/20261126/0001'));
      expect(receipt, contains('Transfer Manual'));
      expect(receipt, contains('BCA - Ref 55412'));
    });

    test('SalesReport aggregates weekly, monthly, and custom range totals with Tunai & Transfer Manual only', () {
      final today = DateTime(2026, 11, 26, 14, 0);
      final earlierInMonth = DateTime(2026, 11, 10, 11, 0);

      final transactions = [
        Transaction(
          id: 1,
          invoiceNumber: 'INV/1',
          timestamp: today,
          cashierName: 'Kasir A',
          items: const [
            TransactionItem(
              productId: 1,
              sku: 'SKU-1',
              productName: 'Semen Portland',
              unitPrice: 70000,
              quantity: 3,
            ),
          ],
          grossSubtotal: 210000,
          subtotal: 210000,
          ppn: 0,
          grandTotal: 210000,
          paymentMethod: PaymentMethod.cash,
          cashPaid: 250000,
          change: 40000,
        ),
        Transaction(
          id: 2,
          invoiceNumber: 'INV/2',
          timestamp: earlierInMonth,
          cashierName: 'Kasir A',
          items: const [
            TransactionItem(
              productId: 2,
              sku: 'SKU-2',
              productName: 'Pipa PVC',
              unitPrice: 50000,
              quantity: 2,
            ),
          ],
          grossSubtotal: 100000,
          subtotal: 100000,
          ppn: 0,
          grandTotal: 100000,
          paymentMethod: PaymentMethod.manualTransfer,
          cashPaid: 100000,
          change: 0,
        ),
      ];

      final singleDayCustom = SalesReport.fromTransactions(
        allTransactions: transactions,
        period: ReportPeriod.custom,
        referenceDate: today,
        customStartDate: today,
        customEndDate: today,
      );
      expect(singleDayCustom.totalTransactions, equals(1));
      expect(singleDayCustom.totalRevenue, equals(210000.0));
      expect(singleDayCustom.totalItemsSold, equals(3));
      expect(singleDayCustom.cashTotal, equals(210000.0));
      expect(singleDayCustom.manualTransferTotal, equals(0.0));

      final monthly = SalesReport.fromTransactions(
        allTransactions: transactions,
        period: ReportPeriod.monthly,
        referenceDate: today,
      );
      expect(monthly.totalTransactions, equals(2));
      expect(monthly.totalRevenue, equals(310000.0));
      expect(monthly.totalItemsSold, equals(5));
      expect(monthly.cashTotal, equals(210000.0));
      expect(monthly.manualTransferTotal, equals(100000.0));
      expect(monthly.topProducts.first.name, equals('Semen Portland'));
    });
  });

  group('POS, Inventory & Report Real-time Integration', () {
    late LocalStorageService storage;
    late InventoryRepository inventoryRepo;
    late TransactionRepository transactionRepo;
    late InventoryProvider inventoryProvider;
    late ReportProvider reportProvider;
    late PosProvider posProvider;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = LocalStorageService();
      await storage.saveSession(
        const UserSession(
          token: 'test-token',
          name: 'Kasir Uji',
          email: 'kasir@test.local',
          rawRole: 'KASIR',
          isLocalDemo: false,
        ),
      );

      final mockHttp = MockClient((request) async {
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
                  'kuantitas': 10,
                  'stok_minimum': 3,
                  'satuan': 'Sak',
                },
                {
                  'id_produk': 2,
                  'kode_sku': 'SKU-1002',
                  'nama_produk': 'Cat Tembok 5kg',
                  'kategori': 'Cat & Pelapis',
                  'harga': 100000,
                  'kuantitas': 5,
                  'stok_minimum': 2,
                  'satuan': 'Kaleng',
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/kategori')) {
          return http.Response(jsonEncode(['Bahan Bangunan', 'Cat & Pelapis']), 200);
        }
        if (request.url.path.endsWith('/transaksi') && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id_transaksi': 501,
                'nomor_struk': 'INV/TEST/0501',
              },
            }),
            201,
          );
        }
        if (request.url.path.endsWith('/transaksi') && request.method == 'GET') {
          return http.Response(jsonEncode({'success': true, 'data': []}), 200);
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      });

      final apiClient = ApiClient(httpClient: mockHttp);
      inventoryRepo = InventoryRepository(
        stockService: StockService(apiClient: apiClient, localStorage: storage),
        localStorage: storage,
      );
      transactionRepo = TransactionRepository(
        transactionService: TransactionService(
          apiClient: apiClient,
          localStorage: storage,
        ),
        localStorage: storage,
        inventoryRepository: inventoryRepo,
      );

      inventoryProvider = InventoryProvider(inventoryRepository: inventoryRepo);
      reportProvider = ReportProvider(transactionRepository: transactionRepo);
      posProvider = PosProvider(
        inventoryRepository: inventoryRepo,
        transactionRepository: transactionRepo,
        onCheckoutCompleted: () {
          inventoryProvider.notifyStockSynchronized();
          reportProvider.notifyTransactionsSynchronized();
        },
      );

      await inventoryProvider.loadProducts();
      await reportProvider.loadTransactions();
    });

    test('Rejects adding or setting quantity above available stock', () {
      final semen = inventoryProvider.products.first;
      expect(semen.stock, equals(10));

      final errExceed = posProvider.setItemQuantity(semen, 15);
      expect(errExceed, isNotNull);
      expect(errExceed, contains('tidak'));
      expect(posProvider.isCartEmpty, isTrue);

      final ok = posProvider.setItemQuantity(semen, 10);
      expect(ok, isNull);
      expect(posProvider.quantityForProduct(semen.id), equals(10));

      final errOneMore = posProvider.addItem(semen);
      expect(errOneMore, isNotNull);
      expect(posProvider.quantityForProduct(semen.id), equals(10));
    });

    test('Computes itemized discount, global discount, PPN and synchronously deducts stock on checkout', () async {
      final semen = inventoryProvider.products[0]; // Rp 68.000, stok 10
      final cat = inventoryProvider.products[1]; // Rp 100.000, stok 5

      posProvider.setItemQuantity(semen, 2); // gross 136.000
      posProvider.setItemDiscount(
        productId: semen.id,
        type: DiscountType.nominal,
        value: 6000, // net 130.000
      );

      posProvider.setItemQuantity(cat, 1); // gross 100.000
      posProvider.setItemDiscount(
        productId: cat.id,
        type: DiscountType.percent,
        value: 10, // diskon 10.000 -> net 90.000
      );

      // subtotal after item discounts = 220.000
      expect(posProvider.grossSubtotal, equals(236000.0));
      expect(posProvider.totalItemDiscount, equals(16000.0));
      expect(posProvider.subtotalAfterItemDiscount, equals(220000.0));

      // global discount 10% = 22.000 -> subtotal = 198.000
      posProvider.setGlobalDiscount(type: DiscountType.percent, value: 10);
      expect(posProvider.globalDiscountAmount, equals(22000.0));
      expect(posProvider.subtotal, equals(198000.0));

      // disable PPN -> grandTotal = 198.000
      posProvider.togglePpn(false);
      expect(posProvider.grandTotal, equals(198000.0));

      final result = await posProvider.checkout(
        paymentMethod: PaymentMethod.cash,
        cashPaid: 200000,
      );

      expect(result.isSuccess, isTrue);
      expect(result.transaction?.invoiceNumber, equals('INV/TEST/0501'));
      expect(result.transaction?.change, equals(2000.0));

      // Stok harus langsung berkurang sinkron di InventoryProvider!
      expect(inventoryProvider.findProductById(semen.id)?.stock, equals(8));
      expect(inventoryProvider.findProductById(cat.id)?.stock, equals(4));

      // Keranjang kosong & ReportProvider langsung ter-update!
      expect(posProvider.isCartEmpty, isTrue);
      expect(reportProvider.todayReport.totalTransactions, equals(1));
      expect(reportProvider.todayReport.totalRevenue, equals(198000.0));
      expect(reportProvider.todayReport.totalItemsSold, equals(3));
    });

    test('Inventory stock adjustment prevents negative stock on stock-out', () async {
      final cat = inventoryProvider.products[1]; // stok 5
      final failRes = await inventoryProvider.adjustStock(
        productId: cat.id,
        delta: -8,
        reason: 'Rusak',
      );

      expect(failRes.isSuccess, isFalse);
      expect(inventoryProvider.findProductById(cat.id)?.stock, equals(5));

      final okRes = await inventoryProvider.adjustStock(
        productId: cat.id,
        delta: -2,
        reason: 'Rusak',
      );
      expect(okRes.isSuccess, isTrue);
      expect(inventoryProvider.findProductById(cat.id)?.stock, equals(3));
    });
  });

  group('QA Bug Fixes Regression Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('BUG-002 & BUG-011: hides baseUrl on network failure and deduplicates overlapping validation errors', () async {
      final failingClient = ApiClient(
        httpClient: MockClient((_) async {
          throw const SocketException('Failed host lookup');
        }),
      );

      await expectLater(
        () => failingClient.getJson('/stok'),
        throwsA(
          isA<ApiNetworkException>().having(
            (e) => e.message,
            'message',
            allOf(
              isNot(contains(ApiConfig.baseUrl)),
              isNot(contains('Failed host lookup')),
              contains('koneksi internet'),
            ),
          ),
        ),
      );

      final extracted = ApiClient.extractErrorMessage({
        'message': 'Jumlah bayar kurang dari total pembayaran.',
        'errors': {
          'jumlah_bayar': ['Jumlah bayar kurang dari total.'],
        },
      }, 422);
      expect(extracted, equals('Jumlah bayar kurang dari total pembayaran.'));
      expect(extracted, isNot(contains('•')));
    });

    test('BUG-006: queues offline created product and auto-syncs to server when online', () async {
      final storage = LocalStorageService();
      await storage.saveSession(
        const UserSession(
          token: 'inv-token',
          name: 'Staf Gudang',
          email: 'gudang@test.local',
          rawRole: 'GUDANG',
        ),
      );

      var isOnline = false;
      final serverProducts = <Map<String, dynamic>>[
        {
          'id_produk': 1,
          'kode_sku': 'SKU-QA-001',
          'nama_produk': 'Semen Uji QA 40kg',
          'kategori': 'Bahan Bangunan',
          'harga': 70000,
          'kuantitas': 10,
          'stok_minimum': 5,
          'satuan': 'Sak',
        },
      ];

      final mockHttp = MockClient((request) async {
        if (!isOnline) {
          throw const SocketException('No internet');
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
            jsonEncode({'success': true, 'data': serverProducts}),
            200,
          );
        }
        if (request.url.path.endsWith('/stok') && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final created = {
            'id_produk': 99,
            'kode_sku': body['kode_sku'],
            'nama_produk': body['nama_produk'],
            'id_kategori': body['id_kategori'],
            'harga': body['harga'],
            'kuantitas': body['kuantitas'],
            'stok_minimum': body['stok_minimum'],
            'satuan': body['satuan'],
          };
          serverProducts.add(created);
          return http.Response(
            jsonEncode({'success': true, 'data': created}),
            201,
          );
        }
        return http.Response(jsonEncode({'success': true}), 200);
      });

      final repo = InventoryRepository(
        stockService: StockService(
          apiClient: ApiClient(httpClient: mockHttp),
          localStorage: storage,
        ),
        localStorage: storage,
      );

      // Saat offline, tambah produk disimpan ke lokal & antrean sinkronisasi
      final addRes = await repo.addProduct(
        const Product(
          id: 0,
          sku: 'SKU-QA-003',
          name: 'Cat Uji QA 1kg',
          category: 'Cat & Pelapis',
          price: 15000,
          stock: 2,
          minStock: 5,
          unit: 'Kaleng',
        ),
      );
      expect(addRes.isSuccess, isTrue);
      expect(addRes.isOfflineMode, isTrue);
      expect(repo.hasPendingSync, isTrue);

      // Refresh saat masih offline tetap mempertahankan produk baru
      await repo.loadProducts();
      expect(repo.products.any((p) => p.sku == 'SKU-QA-003'), isTrue);

      // Koneksi kembali aktif -> loadProducts otomatis mengirim antrean ke server
      isOnline = true;
      final syncRes = await repo.loadProducts();
      expect(syncRes.isSuccess, isTrue);
      expect(repo.hasPendingSync, isFalse);
      expect(serverProducts.any((p) => p['kode_sku'] == 'SKU-QA-003'), isTrue);

      final syncedCat = repo.products.firstWhere((p) => p.sku == 'SKU-QA-003');
      expect(syncedCat.id, equals(99));
      // BUG-008: kategori id_kategori=2 dipetakan kembali ke "Cat & Pelapis"
      expect(syncedCat.category, equals('Cat & Pelapis'));
    });

    test('BUG-010, BUG-012 & BUG-014: Uang Pas checkout succeeds, converts UTC to local, preserves discount/customer & hydrates top products', () async {
      final storage = LocalStorageService();
      await storage.saveSession(
        const UserSession(
          token: 'kasir-token',
          name: 'Kasir Uji',
          email: 'kasir@test.local',
          rawRole: 'KASIR',
        ),
      );

      var postAttempts = 0;
      final mockHttp = MockClient((request) async {
        if (request.url.path.endsWith('/stok') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id_produk': 1,
                  'kode_sku': 'SKU-QA-001',
                  'nama_produk': 'Semen Uji QA 40kg',
                  'kategori': 'Bahan Bangunan',
                  'harga': 70000,
                  'kuantitas': 12,
                  'satuan': 'Sak',
                },
                {
                  'id_produk': 2,
                  'kode_sku': 'SKU-QA-002',
                  'nama_produk': 'Paku Uji QA 5cm',
                  'kategori': 'Perkakas & Hardware',
                  'harga': 20000,
                  'kuantitas': 50,
                  'satuan': 'Kg',
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/kategori')) {
          return http.Response(jsonEncode(['Bahan Bangunan', 'Perkakas & Hardware']), 200);
        }
        if (request.url.path.endsWith('/transaksi') && request.method == 'POST') {
          postAttempts++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final paid = (body['jumlah_bayar'] as num).toInt();
          // Simulasikan backend yang menolak pembayaran < grossSubtotal (200.000)
          if (paid < 200000) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Jumlah bayar kurang dari total pembayaran.',
                'errors': {
                  'jumlah_bayar': ['Jumlah bayar kurang dari total.'],
                },
              }),
              422,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id_transaksi': 601,
                'nomor_struk': 'INV/2026/12/0006',
              },
            }),
            201,
          );
        }
        if (request.url.path.endsWith('/transaksi') && request.method == 'GET') {
          // Simulasikan daftar transaksi server tanpa array detail & tanpa nama_pelanggan/diskon
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id_transaksi': 601,
                  'nomor_struk': 'INV/2026/12/0006',
                  'created_at': '2026-12-01T07:40:00.000000Z',
                  'total_pembayaran': 200000,
                  'jenis_pembayaran': 'TUNAI',
                  'kembalian': 0,
                },
                {
                  'id_transaksi': 602,
                  'nomor_struk': 'INV/2026/12/0007',
                  'created_at': '2026-12-01T08:00:00.000000Z',
                  'total_pembayaran': 70000,
                  'jenis_pembayaran': 'TRANSFER',
                  'kembalian': 0,
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/transaksi/602') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id_transaksi': 602,
                'nomor_struk': 'INV/2026/12/0007',
                'created_at': '2026-12-01T08:00:00.000000Z',
                'total_pembayaran': 70000,
                'jenis_pembayaran': 'TRANSFER',
                'detail': [
                  {
                    'id_produk': 1,
                    'jumlah': 1,
                    'harga': 70000,
                    'produk': {'nama_produk': 'Semen Uji QA 40kg', 'satuan': 'Sak'},
                  },
                ],
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/transaksi/601') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id_transaksi': 601,
                'nomor_struk': 'INV/2026/12/0006',
                'created_at': '2026-12-01T07:40:00.000000Z',
                'total_pembayaran': 200000,
                'jenis_pembayaran': 'TUNAI',
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'success': true}), 200);
      });

      final apiClient = ApiClient(httpClient: mockHttp);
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

      await invRepo.loadProducts();
      final pos = PosProvider(
        inventoryRepository: invRepo,
        transactionRepository: trxRepo,
      );

      final semen = invRepo.products[0];
      final paku = invRepo.products[1];
      pos.setItemQuantity(semen, 2);
      pos.setItemDiscount(
        productId: semen.id,
        type: DiscountType.nominal,
        value: 10000,
      );
      pos.setItemQuantity(paku, 3);
      pos.setItemDiscount(
        productId: paku.id,
        type: DiscountType.percent,
        value: 10,
      );
      pos.setGlobalDiscount(type: DiscountType.percent, value: 10);

      expect(pos.grandTotal.round(), equals(183816));

      // Bayar dengan Uang Pas (183.816)
      final checkoutRes = await pos.checkout(
        paymentMethod: PaymentMethod.cash,
        cashPaid: 183816,
        customerName: 'Proyek Pak Andi',
      );
      expect(checkoutRes.isSuccess, isTrue);
      expect(postAttempts, equals(2));
      expect(checkoutRes.transaction?.grandTotal, equals(183816));
      expect(checkoutRes.transaction?.cashPaid, equals(183816));
      expect(checkoutRes.transaction?.change, equals(0));

      // Muat ulang transaksi dari server (simulasi buka Riwayat / Laporan)
      await trxRepo.loadTransactions();

      final loaded601 = trxRepo.transactions.firstWhere((t) => t.id == 601);
      final detail601 = await trxRepo.fetchTransactionDetail(loaded601);
      expect(detail601?.customerName, equals('Proyek Pak Andi'));
      expect(detail601?.totalItemDiscount, equals(16000.0));
      expect(detail601?.globalDiscountAmount, equals(18400.0));
      expect(detail601?.grandTotal, equals(183816.0));

      // Timestamp UTC harus terkonversi ke waktu lokal device (isUtc == false)
      final expectedLocal = DateTime.parse('2026-12-01T07:40:00.000000Z').toLocal();
      expect(detail601?.timestamp.isUtc, isFalse);
      expect(detail601?.timestamp.hour, equals(expectedLocal.hour));

      // BUG-014: Transaksi 602 yang list-nya tanpa detail ter-hydrate lewat /transaksi/602
      final report = SalesReport.fromTransactions(
        allTransactions: trxRepo.transactions,
        period: ReportPeriod.custom,
        referenceDate: expectedLocal,
        customStartDate: expectedLocal,
        customEndDate: expectedLocal,
      );
      expect(
        report.topProducts.any((p) => p.name == 'Barang Pesanan'),
        isFalse,
      );
      expect(
        report.topProducts.any((p) => p.name == 'Semen Uji QA 40kg'),
        isTrue,
      );
      expect(
        report.topProducts.any((p) => p.name == 'Paku Uji QA 5cm'),
        isTrue,
      );
    });

    test('IMP-001: ReportPeriod exposes Mingguan, Bulanan, Kustom and buckets custom ranges accurately', () {
      expect(
        ReportPeriod.values.map((p) => p.label).toList(),
        equals(['Mingguan', 'Bulanan', 'Kustom']),
      );

      final transactions = [
        Transaction(
          id: 10,
          invoiceNumber: 'INV/10',
          timestamp: DateTime(2026, 11, 2, 10, 0),
          cashierName: 'Kasir',
          items: const [
            TransactionItem(
              productId: 1,
              sku: 'SKU-1',
              productName: 'Semen',
              unitPrice: 50000,
              quantity: 2,
            ),
          ],
          grossSubtotal: 100000,
          subtotal: 100000,
          ppn: 0,
          grandTotal: 100000,
          paymentMethod: PaymentMethod.cash,
          cashPaid: 100000,
          change: 0,
        ),
        Transaction(
          id: 11,
          invoiceNumber: 'INV/11',
          timestamp: DateTime(2026, 11, 5, 15, 0),
          cashierName: 'Kasir',
          items: const [
            TransactionItem(
              productId: 2,
              sku: 'SKU-2',
              productName: 'Cat',
              unitPrice: 75000,
              quantity: 2,
            ),
          ],
          grossSubtotal: 150000,
          subtotal: 150000,
          ppn: 0,
          grandTotal: 150000,
          paymentMethod: PaymentMethod.manualTransfer,
          cashPaid: 150000,
          change: 0,
        ),
        Transaction(
          id: 12,
          invoiceNumber: 'INV/12',
          timestamp: DateTime(2026, 12, 15, 9, 0),
          cashierName: 'Kasir',
          items: const [
            TransactionItem(
              productId: 2,
              sku: 'SKU-2',
              productName: 'Cat',
              unitPrice: 80000,
              quantity: 1,
            ),
          ],
          grossSubtotal: 80000,
          subtotal: 80000,
          ppn: 0,
          grandTotal: 80000,
          paymentMethod: PaymentMethod.cash,
          cashPaid: 80000,
          change: 0,
        ),
      ];

      // 5-day range (<=10 days): 1 bucket per day + swaps reversed dates automatically
      final fiveDay = SalesReport.fromTransactions(
        allTransactions: transactions,
        period: ReportPeriod.custom,
        referenceDate: DateTime(2026, 11, 5),
        customStartDate: DateTime(2026, 11, 5),
        customEndDate: DateTime(2026, 11, 1),
      );
      expect(fiveDay.customStartDate, equals(DateTime(2026, 11, 1)));
      expect(fiveDay.customEndDate, equals(DateTime(2026, 11, 5)));
      expect(fiveDay.totalRevenue, equals(250000.0));
      expect(fiveDay.chartBuckets.length, equals(5));
      expect(fiveDay.chartBuckets[1].revenue, equals(100000.0));
      expect(fiveDay.chartBuckets[4].revenue, equals(150000.0));

      // 30-day range (11-60 days): grouped into readable ~6 buckets
      final thirtyDay = SalesReport.fromTransactions(
        allTransactions: transactions,
        period: ReportPeriod.custom,
        referenceDate: DateTime(2026, 11, 30),
        customStartDate: DateTime(2026, 11, 1),
        customEndDate: DateTime(2026, 11, 30),
      );
      expect(thirtyDay.chartBuckets.length, inInclusiveRange(4, 7));
      expect(thirtyDay.totalRevenue, equals(250000.0));

      // >60-day multi-month range: monthly buckets
      final ninetyDay = SalesReport.fromTransactions(
        allTransactions: transactions,
        period: ReportPeriod.custom,
        referenceDate: DateTime(2027, 1, 10),
        customStartDate: DateTime(2026, 11, 1),
        customEndDate: DateTime(2027, 1, 10),
      );
      expect(ninetyDay.chartBuckets.length, equals(3));
      expect(ninetyDay.totalRevenue, equals(330000.0));
    });
  });
}

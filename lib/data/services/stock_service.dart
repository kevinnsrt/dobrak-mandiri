import 'package:dobrak_mandiri_app/core/constants/app_constants.dart';
import 'package:dobrak_mandiri_app/data/models/product.dart';
import 'package:dobrak_mandiri_app/data/services/api_client.dart';
import 'package:dobrak_mandiri_app/data/services/local_storage_service.dart';

/// Service REST API manajemen stok & produk PT. Dobrak Mandiri.
class StockService {
  StockService({
    required ApiClient apiClient,
    required LocalStorageService localStorage,
  })  : _apiClient = apiClient,
        _localStorage = localStorage;

  final ApiClient _apiClient;
  final LocalStorageService _localStorage;
  final Map<int, String> _categoryIdToName = {};
  final Map<String, int> _categoryNameToId = {};

  Future<Map<String, String>> _authHeaders() async {
    final token = await _localStorage.getToken();
    return ApiClient.defaultHeaders(token: token);
  }

  Future<List<Product>> fetchProducts() async {
    if (_categoryIdToName.isEmpty) {
      await fetchCategories();
    }
    final headers = await _authHeaders();
    final decoded = await _apiClient.getJson(
      '/stok?per_page=1000&limit=1000&all=true',
      headers: headers,
    );

    final objects = ApiClient.extractObjectList(
      decoded,
      ['data', 'stok', 'items', 'result'],
    );
    return objects
        .map((obj) => Product.fromJson(obj, categoryById: _categoryIdToName))
        .toList();
  }

  Future<List<String>> fetchCategories() async {
    try {
      final headers = await _authHeaders();
      final decoded = await _apiClient.getJson('/kategori', headers: headers);
      final objects = ApiClient.extractObjectList(
        decoded,
        ['data', 'kategori', 'result'],
      );
      final categories = <String>{};

      if (objects.isNotEmpty) {
        for (final item in objects) {
          final name = item['nama_kategori']?.toString() ??
              item['nama']?.toString() ??
              item['name']?.toString();
          final rawId = item['id_kategori'] ?? item['id'];
          final catId = rawId is num
              ? rawId.toInt()
              : int.tryParse(rawId?.toString() ?? '');
          if (name != null && name.trim().isNotEmpty) {
            final cleanName = name.trim();
            categories.add(cleanName);
            if (catId != null && catId > 0) {
              _categoryIdToName[catId] = cleanName;
              _categoryNameToId[cleanName.toLowerCase()] = catId;
            }
          }
        }
      } else if (decoded is List) {
        for (final item in decoded) {
          if (item is String && item.trim().isNotEmpty) {
            categories.add(item.trim());
          }
        }
      }

      if (categories.isNotEmpty) return categories.toList();
    } catch (_) {
      // Fallback ke daftar default jika endpoint /kategori tidak tersedia.
    }
    return List<String>.from(AppConstants.defaultCategories);
  }

  Future<Product> createProduct(Product product) async {
    if (_categoryNameToId.isEmpty) {
      await fetchCategories();
    }
    final headers = await _authHeaders();
    final catId = _categoryNameToId[product.category.trim().toLowerCase()];
    final decoded = await _apiClient.postJson(
      '/stok',
      headers: headers,
      body: product.toApiPayload(categoryId: catId),
    );

    return _parseSingleProductResponse(decoded, fallback: product);
  }

  Future<Product> updateProduct(Product product) async {
    if (_categoryNameToId.isEmpty) {
      await fetchCategories();
    }
    final headers = await _authHeaders();
    final idSegment = product.id > 0 ? product.id.toString() : product.sku;
    final catId = _categoryNameToId[product.category.trim().toLowerCase()];
    final decoded = await _apiClient.putJson(
      '/stok/$idSegment',
      headers: headers,
      body: product.toApiPayload(categoryId: catId),
    );

    return _parseSingleProductResponse(decoded, fallback: product);
  }

  Product _parseSingleProductResponse(
    dynamic decoded, {
    required Product fallback,
  }) {
    Map<String, dynamic>? rawMap;
    final list = ApiClient.extractObjectList(
      decoded,
      ['data', 'stok', 'result'],
    );
    if (list.isNotEmpty) {
      rawMap = list.first;
    } else if (decoded is Map<String, dynamic> &&
        decoded['data'] is Map<String, dynamic>) {
      rawMap = decoded['data'] as Map<String, dynamic>;
    }

    if (rawMap == null) return fallback;

    final parsed = Product.fromJson(rawMap, categoryById: _categoryIdToName);
    final extractedCat = Product.tryExtractCategoryName(
      rawMap,
      categoryById: _categoryIdToName,
    );
    if (extractedCat == null && fallback.category.trim().isNotEmpty) {
      return parsed.copyWith(category: fallback.category);
    }
    return parsed;
  }
}

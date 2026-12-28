import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/product_item.dart';

class LibrairieApiService {
  static const _keyBaseUrl = 'api_base_url';
  static const _keyToken = 'api_token';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  Future<void> saveCredentials({required String baseUrl, required String token}) async {
    final cleanUrl = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    await _storage.write(key: _keyBaseUrl, value: cleanUrl);
    await _storage.write(key: _keyToken, value: token.trim());
  }

  Future<(String baseUrl, String token)> loadCredentials() async {
    final baseUrl = await _storage.read(key: _keyBaseUrl) ?? 'http://127.0.0.1:8000';
    final token = await _storage.read(key: _keyToken) ?? '';
    return (baseUrl, token);
  }

  Future<Options> _authOptions() async {
    final (_, token) = await loadCredentials();
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Future<ProductItem?> lookupCode(String code) async {
    final (baseUrl, _) = await loadCredentials();
    try {
      final res = await _dio.get(
        '$baseUrl/api/v1/catalog/lookup/',
        queryParameters: {'code': code},
        options: await _authOptions(),
      );
      if (res.data is Map && res.data['found'] == true) {
        return ProductItem.fromJson(Map<String, dynamic>.from(res.data['product']));
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<int> addStockMovement({
    required int productId,
    required String movementType,
    int quantity = 1,
    String note = 'Scan Flutter',
  }) async {
    final (baseUrl, _) = await loadCredentials();
    final res = await _dio.post(
      '$baseUrl/api/v1/catalog/stock-movements/',
      data: {
        'product_id': productId,
        'movement_type': movementType,
        'quantity': quantity,
        'note': note,
      },
      options: await _authOptions(),
    );
    return (res.data['new_stock_qty'] as num).toInt();
  }

  Future<Map<String, dynamic>> createProduct({
    required String sku,
    required String title,
    String? barcode,
    String productType = 'STATIONERY',
    int? categoryId,
    String sellingPrice = '0.000',
    String purchasePrice = '0.000',
    int stockQty = 1,
    String? isbn,
  }) async {
    final (baseUrl, _) = await loadCredentials();
    final res = await _dio.post(
      '$baseUrl/api/v1/catalog/products/',
      data: {
        'sku': sku,
        'barcode': barcode ?? sku,
        'title': title,
        'product_type': productType,
        'category_id': categoryId,
        'selling_price': sellingPrice,
        'purchase_price': purchasePrice,
        'stock_qty': stockQty,
        'isbn': isbn,
      },
      options: await _authOptions(),
    );
    return Map<String, dynamic>.from(res.data);
  }
}
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/product_item.dart';
import '../services/api_service.dart';
import 'settings_screen.dart';

class ScannerScreen extends StatefulWidget {
  final LibrairieApiService apiService;
  const ScannerScreen({super.key, required this.apiService});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.code128,
      BarcodeFormat.qrCode,
    ],
  );

  bool _busy = false;
  String? _lastCode;
  DateTime? _lastScanAt;
  ProductItem? _currentProduct;
  String? _error;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  String _formatDioError(Object err) {
    if (err is DioException) {
      final code = err.response?.statusCode;
      final data = err.response?.data;
      if (data is Map && data['error'] != null) {
        return 'API ($code) : ${data['error']}';
      }
      if (code != null) return 'Erreur HTTP $code';
      return 'Réseau inaccessible (${err.message ?? 'timeout'})';
    }
    return err.toString();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy) return;
    final raw = capture.barcodes.firstOrNull?.rawValue?.trim();
    if (raw == null || raw.isEmpty) return;

    final now = DateTime.now();
    if (_lastCode == raw &&
        _lastScanAt != null &&
        now.difference(_lastScanAt!).inMilliseconds < 1800) {
      return;
    }

    setState(() {
      _busy = true;
      _lastCode = raw;
      _lastScanAt = now;
      _error = null;
    });

    try {
      final item = await widget.apiService.lookupCode(raw);
      if (!mounted) return;
      setState(() => _currentProduct = item);
      if (item == null) {
        await _openCreateDialog(raw);
      }
    } catch (e) {
      if (mounted) setState(() => _error = _formatDioError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyMovement(String type) async {
    final item = _currentProduct;
    if (item == null || _busy) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final newStock = await widget.apiService.addStockMovement(
        productId: item.id,
        movementType: type,
        quantity: 1,
        note: 'Scan Flutter ($type)',
      );
      if (!mounted) return;
      setState(() {
        _currentProduct = ProductItem(
          id: item.id,
          sku: item.sku,
          barcode: item.barcode,
          title: item.title,
          productType: item.productType,
          sellingPrice: item.sellingPrice,
          stockQty: newStock,
          isbn: item.isbn,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$type enregistré — Stock : $newStock')),
      );
    } catch (e) {
      if (mounted) setState(() => _error = _formatDioError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCreateDialog(String code) async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '0.000');
    final qtyCtrl = TextEditingController(text: '1');
    final isbnCtrl = TextEditingController(
      text: (code.startsWith('978') || code.startsWith('979')) ? code : '',
    );
    String productType = isbnCtrl.text.isNotEmpty ? 'BOOK' : 'STATIONERY';

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text('Nouvel article ($code)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Désignation *'),
                ),
                DropdownButtonFormField<String>(
                  value: productType,
                  items: const [
                    DropdownMenuItem(value: 'STATIONERY', child: Text('Fourniture')),
                    DropdownMenuItem(value: 'BOOK', child: Text('Livre')),
                  ],
                  onChanged: (v) => setModal(() => productType = v ?? 'STATIONERY'),
                  decoration: const InputDecoration(labelText: 'Type'),
                ),
                if (productType == 'BOOK')
                  TextField(
                    controller: isbnCtrl,
                    decoration: const InputDecoration(labelText: 'ISBN *'),
                  ),
                TextField(
                  controller: priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Prix vente'),
                ),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stock initial'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await widget.apiService.createProduct(
                  sku: code,
                  barcode: code,
                  title: titleCtrl.text.trim(),
                  productType: productType,
                  sellingPrice: priceCtrl.text.trim().isEmpty ? '0.000' : priceCtrl.text.trim(),
                  stockQty: int.tryParse(qtyCtrl.text.trim()) ?? 1,
                  isbn: productType == 'BOOK' ? isbnCtrl.text.trim() : null,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );

    if (created == true && mounted) {
      final item = await widget.apiService.lookupCode(code);
      if (mounted) setState(() => _currentProduct = item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _currentProduct;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner Librairie'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _scanner.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(apiService: widget.apiService),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: MobileScanner(
              controller: _scanner,
              onDetect: _onDetect,
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  if (item != null) ...[
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text('SKU: ${item.sku}  |  Stock: ${item.stockQty}  |  Prix: ${item.sellingPrice}'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _busy ? null : () => _applyMovement('IN'),
                            icon: const Icon(Icons.add),
                            label: const Text('Entrée (+1)'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : () => _applyMovement('OUT'),
                            icon: const Icon(Icons.remove),
                            label: const Text('Sortie (-1)'),
                          ),
                        ),
                      ],
                    ),
                  ] else
                    Text('Dernier code : ${_lastCode ?? "aucun scan"}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
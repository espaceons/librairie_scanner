class ProductItem {
  final int id;
  final String sku;
  final String barcode;
  final String title;
  final String productType;
  final String sellingPrice;
  final int stockQty;
  final String? isbn;

  ProductItem({
    required this.id,
    required this.sku,
    required this.barcode,
    required this.title,
    required this.productType,
    required this.sellingPrice,
    required this.stockQty,
    this.isbn,
  });

  factory ProductItem.fromJson(Map<String, dynamic> json) {
    return ProductItem(
      id: (json['id'] as num).toInt(),
      sku: (json['sku'] ?? '').toString(),
      barcode: (json['barcode'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      productType: (json['product_type'] ?? 'STATIONERY').toString(),
      sellingPrice: (json['selling_price'] ?? '0.000').toString(),
      stockQty: (json['stock_qty'] as num? ?? 0).toInt(),
      isbn: json['isbn']?.toString(),
    );
  }
}
import 'package:gavthan_bar_restro/services/database_service.dart';

/// Fresh installs have no dishes, so tests create their own.
Future<void> addSampleProduct() async {
  final storage = DatabaseService.instance;
  await storage.addProduct(
      categoryId: (await storage.getCategories()).first.id,
      name: 'Sample dish',
      unit: 'Plate',
      price: 180,
      stock: 70,
      lowStockAt: 10);
}

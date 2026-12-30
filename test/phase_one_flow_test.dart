import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:gavthan_bar_restro/main.dart';
import 'package:gavthan_bar_restro/models/models.dart';
import 'package:gavthan_bar_restro/services/business_service.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';
import 'package:gavthan_bar_restro/services/token_service.dart';
import 'package:gavthan_bar_restro/services/token_pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final storage = DatabaseService.instance;
  late int orderId;
  late Product food;
  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp('tap_tally_ui_');
    await databaseFactory.setDatabasesPath(directory.path);
    final fonts = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await fonts.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawColor(const ui.Color(0xFF171717), ui.BlendMode.src);
    canvas.drawCircle(const ui.Offset(32, 32), 20,
        ui.Paint()..color = const ui.Color(0xFFFF8A00));
    final picture = recorder.endRecording();
    final image = await picture.toImage(64, 64);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    image.dispose();
    picture.dispose();
    await BusinessService.instance.save('Sample Kitchen', bytes);
    await storage.close();
    await BusinessService.instance.load();
    expect(BusinessService.instance.profile.value!.name, 'Sample Kitchen');
    final category = await storage.addCategory('Kitchen fixtures');
    final id = await storage.addProduct(
        categoryId: category,
        name: 'Masala Dosa',
        unit: 'Plate',
        price: 120.5,
        stock: 20,
        lowStockAt: 3);
    food = (await storage.getProducts()).firstWhere((p) => p.id == id);
    orderId = await TokenService.instance.create(1, 'Walk-in');
    await TokenService.instance.save(
        await TokenService.instance.get(orderId),
        [
          OrderItem(
              id: 0,
              productId: food.id,
              productName: food.name,
              unit: food.unit,
              price: food.price,
              qty: 1)
        ],
        'Cash',
        finalize: false);
  });
  tearDownAll(() => storage.close());

  testWidgets('restart, token edit/save, reports and help work at phone width',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
        RepaintBoundary(key: boundaryKey, child: const GavthanApp()));
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
    }

    Future<void> capture(String name) async {
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        image.dispose();
        await Directory('build/verification').create(recursive: true);
        await File('build/verification/$name.png').writeAsBytes(png);
      });
    }

    await tester.pump(const Duration(seconds: 2));
    await settle();
    expect(find.text('Sample Kitchen'), findsOneWidget);
    await capture('home');
    await tester.tap(find.text('Tokens'));
    await settle();
    final token =
        await tester.runAsync(() => TokenService.instance.get(orderId));
    expect(find.text(token!.label), findsOneWidget);
    await capture('tokens');
    await tester.tap(find.text(token.label));
    await settle();
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();
    await tester.ensureVisible(find.text('Add food listing'));
    await tester.tap(find.text('Add food listing'));
    await tester.pumpAndSettle();
    expect(find.text('Add New Item'), findsOneWidget);
    expect(find.text('Plate'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextField, 'Item Name'), 'Paneer Roll');
    await tester.enterText(
        find.widgetWithText(TextField, 'Selling Price'), '90');
    await tester.ensureVisible(find.widgetWithText(TextField, 'Opening Stock'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Opening Stock'), '15');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle();
    final catalog = await tester.runAsync(() => storage.getProducts());
    expect(catalog!.singleWhere((p) => p.name == 'Paneer Roll').unit, 'Plate');
    // Creating a listing must keep the token's unsaved quantity change.
    await tester.scrollUntilVisible(find.byTooltip('Increase quantity'), -250,
        scrollable: find
            .descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable))
            .first);
    expect(find.text('2'), findsWidgets);
    await capture('editor');
    await tester.tap(find.text('Save draft'));
    await settle();
    final lines = await tester.runAsync(() => storage.getOrderItems(orderId));
    expect(lines!.single.qty, 2);
    final stock = await tester.runAsync(() => storage.getProducts());
    expect(stock!.firstWhere((p) => p.id == food.id).stock, 20);
    await tester.tap(find.text('Save token'));
    await settle();
    expect(find.text('Printer paper size'), findsOneWidget);
    final saved =
        await tester.runAsync(() => TokenService.instance.get(orderId));
    expect(saved!.label, token.label);
    expect(saved.total, 241);
    await tester.runAsync(() async {
      final lines = await storage.getOrderItems(orderId);
      final pdf =
          await TokenPdfService.token(saved, lines, ReceiptPaper.thermal58);
      await File('build/verification/branded-receipt.pdf').writeAsBytes(pdf);
    });
    await tester.pageBack();
    await settle();
    await tester.pageBack();
    await settle();
    await tester.tap(find.text('Reports'));
    await settle();
    expect(find.text('₹241.00'), findsWidgets);
    await capture('reports');
    await tester.tap(find.text('More'));
    await settle();
    expect(find.text('Items & stock'), findsOneWidget);
    expect(find.text('Tables'), findsOneWidget);
    await capture('more');
    await tester.scrollUntilVisible(find.text('Help & support'), 300);
    await tester.tap(find.text('Help & support'));
    await settle();
    expect(find.text('User manual'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Terms of use'), findsOneWidget);
    await tester.tap(find.text('About Tap Tally'));
    await settle();
    expect(find.text('Built by Prakash Patil'), findsOneWidget);
  });
}

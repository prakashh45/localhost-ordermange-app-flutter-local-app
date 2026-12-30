// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gavthan_bar_restro/main.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';
import 'package:gavthan_bar_restro/screens/business_setup_screen.dart';
import 'package:gavthan_bar_restro/theme/app_theme.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory testDirectory;
  setUpAll(() async {
    testDirectory = await Directory.systemTemp.createTemp('gavthan_widget_');
    await databaseFactory.setDatabasesPath(testDirectory.path);
    await DatabaseService.instance.db;
  });
  tearDownAll(() async {
    await DatabaseService.instance.close();
    // Keep the isolated fixture for inspection; never open user databases.
  });

  testWidgets('Tap Tally splash routes first launch to business setup',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GavthanApp());

    expect(find.text('Tap. Bill. Done.'), findsOneWidget);
    expect(find.byIcon(Icons.room_service_rounded), findsOneWidget);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Tap. Bill. Done.'), findsOneWidget);
    expect(find.text('Make it your restaurant'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Make it your restaurant'), findsOneWidget);
  });

  testWidgets('setup requires name and logo at 360 dp with enlarged text',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.5)),
            child: child!),
        home: const BusinessSetupScreen(firstLaunch: true)));
    final save = find.text('Save and continue');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Enter your restaurant name.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Fixture Restaurant');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
        find.text('Choose your restaurant logo to continue.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

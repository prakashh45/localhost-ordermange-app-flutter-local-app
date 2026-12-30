import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'services/desktop_database.dart';

void main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['Inter'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final directories =
      arguments.where((argument) => argument.startsWith('--data-directory='));
  final dataDirectory = directories.isEmpty
      ? null
      : directories.first.substring('--data-directory='.length);
  runApp(GavthanApp(
      prepareDatabase: () =>
          DesktopDatabase.initialize(dataDirectory: dataDirectory)));
}

class GavthanApp extends StatelessWidget {
  const GavthanApp({super.key, this.prepareDatabase});
  final Future<void> Function()? prepareDatabase;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tap Tally',
      theme: AppTheme.light,
      home: SplashScreen(prepareDatabase: prepareDatabase),
    );
  }
}

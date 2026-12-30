import 'package:flutter/material.dart';
import '../services/business_service.dart';
import '../theme/app_colors.dart';
import 'business_setup_screen.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.prepareDatabase});
  final Future<void> Function()? prepareDatabase;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _failed = false);
    try {
      await Future.wait<void>([
        _prepare().timeout(const Duration(seconds: 15)),
        Future<void>.delayed(const Duration(milliseconds: 1400)),
      ]);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => BusinessService.instance.profile.value == null
              ? const BusinessSetupScreen(firstLaunch: true)
              : const HomeScreen()));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _prepare() async {
    await widget.prepareDatabase?.call();
    await BusinessService.instance.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.dark,
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                    offset: Offset(0, 12 * (1 - value)), child: child)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(32)),
                  child: const Icon(Icons.room_service_rounded,
                      size: 88, color: AppColors.primary)),
              const SizedBox(height: 24),
              const Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: 'Tap',
                        style: TextStyle(color: AppColors.textOnDark)),
                    TextSpan(
                        text: ' Tally',
                        style: TextStyle(color: AppColors.primary)),
                  ]),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Tap. Bill. Done.',
                  style: TextStyle(color: AppColors.textOnDark, fontSize: 18)),
              const SizedBox(height: 40),
              if (_failed) ...[
                const Text(
                    'Unable to open your saved data. Please retry. Your data has not been reset.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textOnDark)),
                const SizedBox(height: 16),
                FilledButton.icon(
                    onPressed: _start,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry')),
              ] else ...[
                const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(height: 16),
                const Text('Getting your restaurant ready',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: AppColors.textOnDark, fontSize: 12)),
              ],
              const SizedBox(height: 40),
              const Text('Built by Prakash Patil',
                  style: TextStyle(color: AppColors.textOnDark, fontSize: 12)),
            ]),
          ),
        ))),
      );
}

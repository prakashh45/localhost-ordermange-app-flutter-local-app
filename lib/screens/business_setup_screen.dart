import 'dart:typed_data';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/business_service.dart';
import '../theme/app_colors.dart';
import 'home_screen.dart';

class BusinessSetupScreen extends StatefulWidget {
  const BusinessSetupScreen({super.key, this.firstLaunch = false});
  final bool firstLaunch;
  @override
  State<BusinessSetupScreen> createState() => _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends State<BusinessSetupScreen> {
  final _form = GlobalKey<FormState>();
  late final _name =
      TextEditingController(text: BusinessService.instance.profile.value?.name);
  Uint8List? _logo = BusinessService.instance.profile.value?.logo;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _chooseLogo() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['png', 'jpg', 'jpeg'],
          withData: false);
      if (!mounted || result == null) return;
      final file = result.files.single;
      if (file.size > 5 * 1024 * 1024 ||
          (file.path == null && file.bytes == null)) {
        setState(() => _error = 'Choose a PNG or JPEG smaller than 5 MB.');
      } else {
        final bytes = file.bytes ?? await File(file.path!).readAsBytes();
        if (mounted) setState(() => _logo = bytes);
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'Unable to open the logo picker. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_logo == null) {
      setState(() => _error = 'Choose your restaurant logo to continue.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await BusinessService.instance.save(_name.text, _logo!);
      if (!mounted) return;
      if (widget.firstLaunch) {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        Navigator.of(context).pop();
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not save. Check the logo is a valid image and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
            title: Text(widget.firstLaunch
                ? 'Welcome to Tap Tally'
                : 'Business details'),
            automaticallyImplyLeading: !widget.firstLaunch),
        body: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: _form,
                  child: ListView(
                      padding: const EdgeInsets.all(24),
                      shrinkWrap: true,
                      children: [
                        Text(
                            widget.firstLaunch
                                ? 'Make it your restaurant'
                                : 'Your restaurant',
                            style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 8),
                        const Text(
                            'Your name and logo appear in the app and on new documents. Saved on this device.'),
                        const SizedBox(height: 32),
                        Center(
                            child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(24),
                                    border:
                                        Border.all(color: AppColors.border)),
                                child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: _logo == null
                                        ? const Icon(Icons.storefront_outlined,
                                            size: 56,
                                            color: AppColors.textSecondary)
                                        : Image.memory(_logo!,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(
                                                    Icons.broken_image_outlined,
                                                    size: 48))))),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                            onPressed: _busy ? null : _chooseLogo,
                            icon:
                                const Icon(Icons.add_photo_alternate_outlined),
                            label: const Text('Choose restaurant logo')),
                        const SizedBox(height: 24),
                        TextFormField(
                            controller: _name,
                            enabled: !_busy,
                            maxLength: 80,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                                labelText: 'Restaurant name',
                                prefixIcon: Icon(Icons.storefront_outlined)),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter your restaurant name.'
                                    : null),
                        if (_error != null)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(_error!,
                                  style:
                                      const TextStyle(color: AppColors.error))),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                            onPressed: _busy ? null : _save,
                            icon: _busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.check),
                            label: Text(
                                _busy ? 'Please wait…' : 'Save and continue')),
                        const SizedBox(height: 32),
                        const Text('Built by Prakash Patil',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 12)),
                      ]),
                ))),
      ));
}

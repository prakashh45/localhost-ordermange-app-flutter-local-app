import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'database_service.dart';

class BusinessProfile {
  const BusinessProfile({required this.name, required this.logo});
  final String name;
  final Uint8List logo;
}

class BusinessService {
  BusinessService._();
  static final instance = BusinessService._();
  final profile = ValueNotifier<BusinessProfile?>(null);

  Future<void> load() async {
    final row = await DatabaseService.instance.getBusinessProfile();
    profile.value = row == null
        ? null
        : BusinessProfile(
            name: row['restaurant_name'] as String,
            logo: Uint8List.fromList(row['logo'] as List<int>));
  }

  Future<void> save(String name, Uint8List source) async {
    if (name.trim().isEmpty || name.trim().length > 80) {
      throw const FormatException(
          'Enter a restaurant name (up to 80 characters).');
    }
    if (source.isEmpty || source.length > 5 * 1024 * 1024) {
      throw const FormatException(
          'Choose a PNG or JPEG logo smaller than 5 MB.');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(source);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width > 10000 || descriptor.height > 10000) {
        throw const FormatException(
            'Choose a logo below 10,000 pixels per side.');
      }
      final scale = 512 /
          (descriptor.width > descriptor.height
              ? descriptor.width
              : descriptor.height);
      codec = await descriptor.instantiateCodec(
        targetWidth: scale < 1
            ? (descriptor.width * scale).round().clamp(1, 512)
            : descriptor.width,
        targetHeight: scale < 1
            ? (descriptor.height * scale).round().clamp(1, 512)
            : descriptor.height,
      );
      image = (await codec.getNextFrame()).image;
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      await DatabaseService.instance.saveBusinessProfile(name, bytes);
      profile.value = BusinessProfile(name: name.trim(), logo: bytes);
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }
}

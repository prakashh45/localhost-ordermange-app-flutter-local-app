import 'package:flutter/material.dart';
import '../services/business_service.dart';

class BusinessTitle extends StatelessWidget {
  const BusinessTitle({super.key});
  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<BusinessProfile?>(
        valueListenable: BusinessService.instance.profile,
        builder: (context, profile, _) => Row(children: [
          if (profile != null)
            ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(profile.logo,
                    width: 32,
                    height: 32,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.storefront_outlined)))
          else
            const Icon(Icons.storefront_outlined),
          const SizedBox(width: 10),
          Expanded(
              child: Text(profile?.name ?? 'Tap Tally',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
      );
}

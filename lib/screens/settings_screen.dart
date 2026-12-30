import 'package:flutter/material.dart';

import 'data_settings_screen.dart';
import 'business_setup_screen.dart';
import '../widgets/business_title.dart';
import 'history_screen.dart';
import 'help_screen.dart';
import 'printer_settings_screen.dart';
import 'menu_screen.dart';
import 'table_setup_screen.dart';
import 'parties_screen.dart';
import '../services/records_service.dart';

import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('More'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Card(
              child:
                  Padding(padding: EdgeInsets.all(16), child: BusinessTitle())),
          _SettingCard(
              icon: Icons.storefront_outlined,
              iconColor: primary,
              title: 'Business details',
              subtitle: 'Restaurant name and logo',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const BusinessSetupScreen()))),
          const Text(
            'Management',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Manage your restaurant from one place.',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          _SettingCard(
              icon: Icons.inventory_2_outlined,
              iconColor: primary,
              title: 'Items & stock',
              subtitle: 'Items, prices, categories and stock',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MenuScreen()))),
          _SettingCard(
              icon: Icons.table_bar_outlined,
              iconColor: primary,
              title: 'Tables',
              subtitle: 'Add and rename dine in tables',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const TableSetupScreen()))),
          _SettingCard(
              icon: Icons.people_outline,
              iconColor: primary,
              title: 'Customers',
              subtitle: 'Contacts, credit and payments',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          const PartiesScreen(kind: PartyKind.customer)))),
          _SettingCard(
              icon: Icons.local_shipping_outlined,
              iconColor: primary,
              title: 'Suppliers',
              subtitle: 'Purchases and amounts to pay',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          const PartiesScreen(kind: PartyKind.supplier)))),
          _SettingCard(
              icon: Icons.print_outlined,
              iconColor: primary,
              title: 'Printer settings',
              subtitle: 'Paper size and EZO printing help',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PrinterSettingsScreen()))),
          _SettingCard(
              icon: Icons.history,
              iconColor: primary,
              title: 'Sales history',
              subtitle: 'Existing finalized bills',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()))),
          const SizedBox(height: 14),
          const Text(
            'Data',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          _SettingCard(
              icon: Icons.help_outline,
              iconColor: primary,
              title: 'Help & support',
              subtitle: 'Manual, privacy, terms and contact',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HelpScreen()))),
          _SettingCard(
            icon: Icons.storage,
            iconColor: Colors.blue,
            title: 'Local Database',
            subtitle: 'SQLite • Offline • Stored on device',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LocalDatabaseScreen(),
                ),
              );
            },
          ),
          _SettingCard(
            icon: Icons.backup_outlined,
            iconColor: accent,
            title: 'Backup Database',
            subtitle: 'Create a local backup of your data',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BackupDatabaseScreen(),
                ),
              );
            },
          ),
          _SettingCard(
            icon: Icons.restore,
            iconColor: Colors.teal,
            title: 'Restore Backup',
            subtitle: 'Restore your restaurant data',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const RestoreDatabaseScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          const Text(
            'App',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          _SettingCard(
            icon: Icons.wifi_off,
            iconColor: Colors.green,
            title: 'Offline Mode',
            subtitle: 'Core operations work without internet',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const OfflineModeScreen(),
                ),
              );
            },
          ),
          _SettingCard(
            icon: Icons.info_outline,
            iconColor: Colors.grey,
            title: 'About Tap Tally',
            subtitle: 'Tap. Bill. Done. • Version 1.1.1',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TapTallyAboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .035),
            blurRadius: 8,
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 7,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            icon,
            color: iconColor,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
            ),
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: Colors.black38,
        ),
      ),
    );
  }
}

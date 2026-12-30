import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  static const _manual = [
    'First launch\nEnter your restaurant name, choose a PNG or JPEG logo, then tap Save and continue. Business details can be changed later in More.',
    'Food listings\nOpen a token and tap Add food listing. Enter the name, category, unit, selling price, opening stock and low-stock limit. Save the listing, then add it to your token. Items use icons; no food photographs are needed. Manage items, stock and tables under More.\n\nOrder types\nChoose Dine in, Take away or Delivery for each new token. Delivery needs a name, phone and address.\n\nCustomers and suppliers\nUse More to save contacts, record credit payments and enter purchases that add stock.',
    'Create a token\nTap New token, choose the table and optionally enter a customer name. Add items with the plus buttons. Save draft keeps the order open without deducting stock. Choose Cash, UPI or Card and Save token to complete it. These options record the payment mode; the app does not collect money.',
    'Edit a token\nOpen Tokens, choose its original date and tap the token. Change items or payment mode and Save token. Its number remains unchanged. Stock adjusts by the quantity difference, and the original sales date is retained.',
    'Numbering\nNumbers start at 001 each day. The date is included in the full identifier. Canceled numbers remain reserved.',
    'Print, share and save\nOpen a saved token and tap its receipt icon. Select the actual paper size for your printer, then use the preview print/share buttons or Save PDF to device. Turn on the printer and install its Android print service if required. EZO direct Bluetooth printing is not configured; the system print service must support your model.',
    'Daily review\nOpen Reports. Select Today, This week (Monday onward), This month, or a custom date range. Export PDF saves the displayed totals and tokens. Preview, print or share opens the report preview. Drafts do not count toward sales.',
    'Back up and restore\nIn More, use Backup Database to export a complete database including restaurant branding and tokens. Keep backups somewhere safe. Restore Backup replaces current data only after confirmation; a local copy of the previous database is retained. Exported files may contain customer and business information.',
    'Common problems\nMissing tokens: check their creation date. No printer: check its power, connection and Android print service. Unreadable logo: use a clear PNG/JPEG. The app works offline; no account or advertisement is required.',
  ];
  static const _privacy = [
    'Tap Tally • Developer: Prakash Patil\nEffective date: [release date]\nDraft for owner review before public release.',
    'Data on your device\nRestaurant name, logo, product details, orders, customer labels, payment-mode records and token edit history are stored in the app’s local SQLite database. The developer does not receive this information from the app.',
    'Sharing and backups\nPDFs or backups leave the app only when you choose to save, print, share or export them. The selected destination or print service handles that file. Protect exported files because they can contain business and customer information.',
    'Advertising and accounts\nThis development version has no advertising SDK, business analytics, cloud sync or login. If advertising is introduced, this policy and the relevant consent options must be updated before release.',
    'Data retention\nUninstalling the app or clearing its storage can remove its local data. Exported files remain where you saved them. Keep your own backups. Pre-upgrade and pre-restore copies are retained locally for data recovery.',
    'Contact\nPrakash Patil\n+91 88505 35237\n[support email]',
  ];
  static const _terms = [
    'Terms of use • Tap Tally\nEffective date: [release date]\nDraft for owner/legal review before public release.',
    'Use the app to create and manage tokens for your business. Upload only names and logos you have the right to use.',
    'Check token quantities, recorded payment modes, totals and reports before relying on them. The app records payment information; it does not process payments.',
    'Tokens and reports are not tax invoices. GST and tax-invoice features are not included.',
    'Keep independent backups. The developer cannot recover files lost from your device. PDFs and exported backups are your responsibility after sharing.',
    'The app is provided as it is, to the extent permitted by law. These draft terms follow the laws of India. Contact: Prakash Patil, [support email].',
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _entry(context, Icons.menu_book_outlined, 'User manual', _manual),
        _entry(context, Icons.privacy_tip_outlined, 'Privacy policy', _privacy),
        _entry(context, Icons.description_outlined, 'Terms of use', _terms),
        Card(
            child: ListTile(
                leading: const Icon(Icons.support_agent),
                title: const Text('Contact developer'),
                subtitle: const Text(
                    'Prakash Patil\n+91 88505 35237\n[support email]'),
                isThreeLine: true,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const _ContactPage())))),
        Card(
            child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('About Tap Tally'),
                subtitle: const Text('Tap. Bill. Done.'),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TapTallyAboutScreen())))),
      ]));
  Widget _entry(BuildContext context, IconData icon, String title,
          List<String> text) =>
      Card(
          child: ListTile(
              leading: Icon(icon),
              title: Text(title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          _TextPage(title: title, paragraphs: text)))));
}

class _TextPage extends StatelessWidget {
  const _TextPage({required this.title, required this.paragraphs});
  final String title;
  final List<String> paragraphs;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        ...paragraphs.map((text) => Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: SelectableText(text, style: const TextStyle(height: 1.6)))),
        const Text('Built by Prakash Patil',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary)),
      ]));
}

class _ContactPage extends StatelessWidget {
  const _ContactPage();
  Future<void> _dial(BuildContext context) async {
    try {
      await const MethodChannel('tap_tally/support')
          .invokeMethod<void>('openSupportDialer');
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'No dialer is available. Call +91 88505 35237 from your phone.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Contact developer')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Text('Prakash Patil',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        const SelectableText('+91 88505 35237\n[support email]'),
        const SizedBox(height: 24),
        FilledButton.icon(
            onPressed: () => _dial(context),
            icon: const Icon(Icons.phone_outlined),
            label: const Text('Open phone dialer')),
        const SizedBox(height: 24),
        const Text('Built by Prakash Patil'),
      ]));
}

class TapTallyAboutScreen extends StatelessWidget {
  const TapTallyAboutScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('About Tap Tally')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.room_service_rounded,
            size: 72, color: AppColors.primary),
        const SizedBox(height: 16),
        const Text('Tap Tally',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const Text('Tap. Bill. Done.', textAlign: TextAlign.center),
        const SizedBox(height: 24),
        const Text(
            'Version 1.1.1\nOffline restaurant tokens, billing, stock and daily reviews.'),
        const SizedBox(height: 24),
        OutlinedButton(
            onPressed: () => showLicensePage(
                context: context,
                applicationName: 'Tap Tally',
                applicationVersion: '1.1.1'),
            child: const Text('Open-source licences')),
        const SizedBox(height: 24),
        const Text('Built by Prakash Patil', textAlign: TextAlign.center),
      ]));
}

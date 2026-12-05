import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/common.dart';

const wasteWisePublisher = 'NebulaBloom';
const _contactEmail = 'nebulabloom2k25@gmail.com';
const _copyright = '© 2026 $wasteWisePublisher';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _copyEmail(BuildContext context) async {
    try {
      await Clipboard.setData(const ClipboardData(text: _contactEmail));
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Email address copied.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select the email address to copy it.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About WasteWise')),
      body: PageBody(
        maxWidth: 720,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                colors: [Color(0xFF1D1730), Color(0xFF362044)],
              ),
            ),
            child: Column(
              children: [
                const Text(
                  'WasteWise',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ClipRect(
                      child: Align(
                        alignment: const Alignment(0, -0.34),
                        widthFactor: 0.56,
                        heightFactor: 0.44,
                        child: Image.asset(
                          'assets/brand/nebulabloom-logo.webp',
                          width: 44,
                          height: 44,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    const Text(
                      'Developed by $wasteWisePublisher',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFDDCDE6), fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The app',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'WasteWise brings household recycling requests, collection visits and centre receipts into one place. Residents can follow their pickups while collection teams coordinate the handover.',
                  style: TextStyle(height: 1.55),
                ),
                const SizedBox(height: 18),
                Text(
                  'Developer',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text('S.T. Kavindu Prabashwara'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Contact',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const SelectableText(_contactEmail),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => _copyEmail(context),
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Copy email'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'WasteWise',
                applicationLegalese: _copyright,
              ),
              child: const Text('Open-source licences'),
            ),
          ),
          Text(_copyright, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

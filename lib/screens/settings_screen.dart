import 'package:flutter/material.dart';
import '../preferences.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'environmental_benefits_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.onProfile});
  final VoidCallback? onProfile;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final fallback = AppPreferences();
  @override
  void dispose() {
    fallback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = PreferencesScope.maybeOf(context) ?? fallback;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: PageBody(
        maxWidth: 720,
        children: [
          const SectionTitle(
            'Make yourself at home.',
            subtitle: 'Choose an appearance that feels comfortable.',
          ),
          Surface(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              key: const Key('dark-mode-switch'),
              title: const Text('Dark mode'),
              subtitle: const Text('Use a darker appearance.'),
              secondary: const Icon(Icons.dark_mode_outlined),
              value: Theme.of(context).brightness == Brightness.dark,
              onChanged: (value) async {
                try {
                  await preferences.setDark(value);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Appearance changed, but the preference could not be saved.',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ),
          if (widget.onProfile != null) ...[
            const SizedBox(height: 20),
            Surface(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('Your profile'),
                subtitle: const Text('Name, phone and saved pickup address'),
                trailing: const Icon(Icons.chevron_right),
                onTap: widget.onProfile,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Surface(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy and data'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Surface(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.eco_outlined),
              title: const Text('Environmental benefits'),
              subtitle: const Text('How recycling helps the planet'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EnvironmentalBenefitsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Surface(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About WasteWise'),
              subtitle: Text(
                'Developed by $wasteWisePublisher',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'WasteWise',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text('A clearer journey for your recyclables.'),
        ],
      ),
    );
  }
}

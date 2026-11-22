import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.onGetStarted});
  final VoidCallback onGetStarted;
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..forward();
  late final animation = CurvedAnimation(
    parent: controller,
    curve: Curves.easeOutCubic,
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    const Expanded(child: Brand()),
                    IconButton(
                      tooltip: 'Settings',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.settings_outlined),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, size) => SingleChildScrollView(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 8,
                          ),
                          child: FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.06),
                                end: Offset.zero,
                              ).animate(animation),
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: size.maxHeight < 530 ? 195 : 275,
                                    child: AnimatedBuilder(
                                      animation: animation,
                                      builder: (_, child) => Transform.scale(
                                        scale: 0.88 + animation.value * 0.12,
                                        child: child,
                                      ),
                                      child: const _RecyclingIllustration(),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Small steps.\nA cleaner tomorrow.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: size.maxWidth < 500 ? 34 : 46,
                                      fontWeight: FontWeight.w800,
                                      height: 1.12,
                                      letterSpacing: -1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 480,
                                    ),
                                    child: Text(
                                      'Give your sorted recyclables a clear next step. Request a pickup and follow the journey.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 15,
                                        height: 1.6,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 20,
                                    runSpacing: 12,
                                    children: const [
                                      _WelcomeFeature(
                                        Icons.recycling_rounded,
                                        'Sort materials',
                                      ),
                                      _WelcomeFeature(
                                        Icons.local_shipping_outlined,
                                        'Request pickup',
                                      ),
                                      _WelcomeFeature(
                                        Icons.task_alt_rounded,
                                        'Track progress',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('get-started'),
                      onPressed: widget.onGetStarted,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Get started'),
                          SizedBox(width: 12),
                          Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeFeature extends StatelessWidget {
  const _WelcomeFeature(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 6),
      Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class _RecyclingIllustration extends StatelessWidget {
  const _RecyclingIllustration();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final extent = size.maxHeight;
      final center = extent * 0.5;
      final dark = Theme.of(context).brightness == Brightness.dark;
      return Center(
        child: SizedBox(
          width: extent,
          height: extent,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: extent * 0.88,
                height: extent * 0.88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dark
                      ? const Color(0xFF1B3428)
                      : const Color(0xFFE5F0DD),
                ),
              ),
              Container(
                width: extent * 0.67,
                height: extent * 0.67,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dark
                        ? const Color(0xFF3D5C49)
                        : const Color(0xFFC7DCBD),
                    width: 1.5,
                  ),
                ),
              ),
              Container(
                width: extent * 0.46,
                height: extent * 0.46,
                decoration: BoxDecoration(
                  color: Palette.forest,
                  borderRadius: BorderRadius.circular(extent * 0.15),
                  boxShadow: [
                    BoxShadow(
                      color: Palette.forest.withValues(alpha: 0.2),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.eco_rounded,
                  color: Colors.white,
                  size: extent * 0.27,
                ),
              ),
              Positioned(
                left: center * 0.04,
                top: center * 0.25,
                child: _MaterialBubble(
                  Icons.water_drop_outlined,
                  const Color(0xFFDAEAF4),
                  extent * 0.25,
                ),
              ),
              Positioned(
                right: 0,
                top: center * 0.55,
                child: _MaterialBubble(
                  Icons.article_outlined,
                  const Color(0xFFF0E9CF),
                  extent * 0.25,
                ),
              ),
              Positioned(
                left: center * 0.55,
                bottom: 0,
                child: _MaterialBubble(
                  Icons.inventory_2_outlined,
                  const Color(0xFFE4EDDE),
                  extent * 0.25,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _MaterialBubble extends StatelessWidget {
  const _MaterialBubble(this.icon, this.color, this.size);
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(size * 0.32),
      border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 3),
    ),
    child: Icon(icon, color: Palette.forest, size: size * 0.46),
  );
}

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../app_controller.dart';
import '../widgets/common.dart';
import 'tablet_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.controller, super.key});

  final AppController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _pin = '';

  Future<void> _submit() async {
    if (_pin.length != 4) return;
    final success = await widget.controller.signIn(_pin);
    if (!mounted) return;
    if (success) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TabletShell(controller: widget.controller),
        ),
      );
    } else {
      setState(() => _pin = '');
    }
  }

  void _press(String value) {
    if (_pin.length >= 4) return;
    setState(() => _pin += value);
    if (_pin.length == 4) _submit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 820;
          return Row(
            children: [
              if (wide)
                Expanded(
                  flex: 11,
                  child: Container(
                    height: double.infinity,
                    padding: const EdgeInsets.all(54),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF17233C), Color(0xFF2949A7)],
                      ),
                    ),
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const BrandMark(light: true),
                          const Spacer(),
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.cloud_done_outlined,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                          const SizedBox(height: 28),
                          const Text(
                            'Assessments that\nkeep moving.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 46,
                              height: 1.08,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.2,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Teach, test, and submit anywhere. Your work is safe offline and syncs when Wi-Fi returns.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .72),
                              fontSize: 17,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 42),
                          const Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _FeatureTag(
                                Icons.shield_outlined,
                                'Offline safe',
                              ),
                              _FeatureTag(Icons.wifi_rounded, 'Smart sync'),
                              _FeatureTag(Icons.timer_outlined, 'Timed exams'),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            'Android tablet demo  •  Data stays on this device',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                flex: wide ? 10 : 1,
                child: Container(
                  color: Colors.white,
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 46,
                          vertical: 28,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 410),
                          child: AnimatedBuilder(
                            animation: widget.controller,
                            builder: (context, _) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!wide) ...[
                                  const BrandMark(),
                                  const SizedBox(height: 44),
                                ],
                                Text(
                                  'Welcome back',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.displaySmall,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Enter your 4-digit PIN to continue.',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 34),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    4,
                                    (index) => AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      width: 58,
                                      height: 58,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: index < _pin.length
                                            ? AppTheme.blue
                                            : const Color(0xFFF2F4F8),
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      child: Center(
                                        child: Container(
                                          width: 11,
                                          height: 11,
                                          decoration: BoxDecoration(
                                            color: index < _pin.length
                                                ? Colors.white
                                                : const Color(0xFFD3D8E2),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (widget.controller.error != null) ...[
                                  const SizedBox(height: 16),
                                  Text(
                                    widget.controller.error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 26),
                                _PinPad(
                                  onNumber: _press,
                                  onBackspace: () {
                                    if (_pin.isNotEmpty) {
                                      setState(
                                        () => _pin = _pin.substring(
                                          0,
                                          _pin.length - 1,
                                        ),
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(height: 24),
                                Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F7FB),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Text(
                                    'Demo PINs  •  Student 1234  •  Teacher 2468  •  Admin 0000',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF68738A),
                                      height: 1.5,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FeatureTag extends StatelessWidget {
  const _FeatureTag(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 17),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _PinPad extends StatelessWidget {
  const _PinPad({required this.onNumber, required this.onBackspace});
  final ValueChanged<String> onNumber;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', 'back'];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 1.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final keyValue = keys[index];
        if (keyValue.isEmpty) return const SizedBox.shrink();
        return Material(
          color: const Color(0xFFF5F6F9),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: ValueKey('pin-$keyValue'),
            borderRadius: BorderRadius.circular(14),
            onTap: keyValue == 'back' ? onBackspace : () => onNumber(keyValue),
            child: Center(
              child: keyValue == 'back'
                  ? const Icon(Icons.backspace_outlined, color: AppTheme.ink)
                  : Text(
                      keyValue,
                      style: const TextStyle(
                        fontSize: 22,
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

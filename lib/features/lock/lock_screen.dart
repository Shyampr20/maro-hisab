import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/i18n/translations.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/settings.dart';

class Bio {
  Bio._();
  static final LocalAuthentication _a = LocalAuthentication();

  static Future<bool> available() async {
    try {
      return await _a.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate() async {
    try {
      return await _a.authenticate(
        localizedReason: L.tr('મારો હિસાબ ખોલવા ઓળખ આપો', L.current),
        options: const AuthenticationOptions(biometricOnly: true),
      );
    } catch (_) {
      return false;
    }
  }
}

/// Reusable 4-digit PIN pad. [onDone] returns an error message or null.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.title, required this.onDone, this.bottom});
  final String title;
  final Future<String?> Function(String pin) onDone;
  final Widget? bottom;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  String? _err;

  Future<void> _tap(String d) async {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += d;
      _err = null;
    });
    if (_pin.length == 4) {
      final e = await widget.onDone(_pin);
      if (!mounted) return;
      setState(() {
        _pin = '';
        _err = e;
      });
    }
  }

  void _back() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Widget _key(String label, VoidCallback? onTap, {Widget? child}) => Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          width: 72,
          height: 72,
          child: onTap == null
              ? null
              : OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                  ),
                  child: child ?? Text(label, style: const TextStyle(fontSize: 24)),
                ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 4; i++)
                  Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _pin.length ? AppTheme.primaryGreen : Colors.transparent,
                      border: Border.all(color: AppTheme.primaryGreen, width: 2),
                    ),
                  ),
              ],
            ),
            SizedBox(
              height: 32,
              child: Center(
                child: Text(_err ?? '', style: const TextStyle(color: AppTheme.expenseRed)),
              ),
            ),
            for (final row in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [for (final d in row) _key(d, () => _tap(d))],
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _key('', null),
                _key('0', () => _tap('0')),
                _key('', _back, child: const Icon(Icons.backspace_outlined)),
              ],
            ),
            if (widget.bottom != null) widget.bottom!,
          ],
        ),
      ),
    );
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});
  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  @override
  void initState() {
    super.initState();
    if (Settings.biometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
    }
  }

  Future<void> _bio() async {
    if (await Bio.authenticate()) widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 32),
            const Icon(Icons.lock, size: 52, color: AppTheme.primaryGreen),
            const SizedBox(height: 8),
            const Text(AppStrings.appName,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
            Expanded(
              child: PinPad(
                title: 'PIN દાખલ કરો',
                onDone: (p) async {
                  if (Settings.checkPin(p)) {
                    widget.onUnlocked();
                    return null;
                  }
                  return 'ખોટો PIN';
                },
                bottom: Settings.biometric
                    ? TextButton.icon(
                        onPressed: _bio,
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('બાયોમેટ્રિક'),
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SetPinPage extends StatefulWidget {
  const SetPinPage({super.key});
  @override
  State<SetPinPage> createState() => _SetPinPageState();
}

class _SetPinPageState extends State<SetPinPage> {
  String? _first;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PIN સેટ કરો')),
      body: PinPad(
        key: ValueKey<String?>(_first),
        title: _first == null ? 'નવો 4 અંકનો PIN દાખલ કરો' : 'PIN ફરી દાખલ કરો',
        onDone: (p) async {
          if (_first == null) {
            setState(() => _first = p);
            return null;
          }
          if (p == _first) {
            Settings.setPin(p);
            if (mounted) Navigator.of(context).pop(true);
            return null;
          }
          setState(() => _first = null);
          return 'PIN મેળ ખાતો નથી, ફરી પ્રયત્ન કરો';
        },
      ),
    );
  }
}

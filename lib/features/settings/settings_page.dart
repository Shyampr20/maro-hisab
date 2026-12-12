import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_boot.dart';
import '../../core/i18n/translations.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/currency.dart';
import '../../data/repository.dart';
import '../../data/settings.dart';
import '../../providers.dart';
import '../../sync/sync_service.dart';
import '../common/widgets.dart';
import '../lock/lock_screen.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  Future<void> _changeBase(String v) async {
    final old = ref.read(baseProvider);
    if (v == old) return;
    final ok = await confirm(
      context,
      'મુખ્ય ચલણ બદલવાથી બધા વ્યવહારોની રકમ હાલના વિનિમય દર મુજબ ફરી ગણાશે. બજેટ અને બચત લક્ષ્યની રકમ બદલાશે નહીં. ચાલુ રાખવું? ($v)',
    );
    if (!ok) return;
    Settings.baseCurrency = v;
    ref.read(baseProvider.notifier).state = v;
    await Repo.i.rebase(v);
  }

  void _changeLang(String v) {
    Settings.lang = v;
    L.current = v;
    ref.read(langProvider.notifier).state = v;
    ref.read(refreshProvider.notifier).state++;
  }

  Future<void> _togglePin(bool on) async {
    if (on) {
      await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const SetPinPage()));
    } else {
      Settings.clearPin();
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleBio(bool on) async {
    if (on) {
      if (!await Bio.available()) {
        if (mounted) toast(context, 'આ ફોનમાં બાયોમેટ્રિક ઉપલબ્ધ નથી અથવા સેટ નથી');
        return;
      }
      if (await Bio.authenticate()) Settings.biometric = true;
    } else {
      Settings.biometric = false;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final base = ref.watch(baseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('સામાન્ય'),
          DropField<String>(
            label: 'ભાષા',
            value: ref.watch(langProvider),
            items: const {'gu': 'ગુજરાતી', 'hi': 'हिन्दी', 'en': 'English'},
            onChanged: _changeLang,
          ),
          const SizedBox(height: 12),
          DropField<String>(
            label: 'મુખ્ય ચલણ',
            value: base,
            items: Cur.options,
            onChanged: _changeBase,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('ખાતાં (Cash / Bank / UPI)'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/accounts'),
                ),
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('કેટેગરી'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/categories'),
                ),
                ListTile(
                  leading: const Icon(Icons.currency_exchange),
                  title: const Text('ચલણ વિનિમય દર'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/rates'),
                ),
              ],
            ),
          ),
          const SectionTitle('સુરક્ષા'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.pin_outlined),
                  title: const Text('PIN લૉક'),
                  value: Settings.hasPin,
                  onChanged: _togglePin,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint),
                  title: const Text('બાયોમેટ્રિક (ફિંગરપ્રિન્ટ / ફેસ)'),
                  subtitle: Settings.hasPin ? null : const Text('પહેલા PIN સેટ કરો'),
                  value: Settings.biometric,
                  onChanged: Settings.hasPin ? _toggleBio : null,
                ),
              ],
            ),
          ),
          const SectionTitle('ક્લાઉડ બેકઅપ (Firebase)'),
          const _CloudCard(),
          const SizedBox(height: 24),
          const Center(
            child: Text('મારો હિસાબ • આવૃત્તિ 1.0', style: TextStyle(color: Colors.black45)),
          ),
        ],
      ),
    );
  }
}

class _CloudCard extends StatefulWidget {
  const _CloudCard();
  @override
  State<_CloudCard> createState() => _CloudCardState();
}

class _CloudCardState extends State<_CloudCard> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _msg;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _auth(bool create) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      final a = FirebaseAuth.instance;
      if (create) {
        await a.createUserWithEmailAndPassword(email: _email.text.trim(), password: _pass.text);
      } else {
        await a.signInWithEmailAndPassword(email: _email.text.trim(), password: _pass.text);
      }
      Settings.lastPull = 0;
      Settings.lastPush = 0;
      SyncService.i.sync();
    } on FirebaseAuthException catch (e) {
      _msg = e.message ?? e.code;
    } catch (e) {
      _msg = '$e';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!FirebaseBoot.ready) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Firebase હજી સેટ નથી. એપ હાલમાં ફક્ત ફોનમાં (Offline) ચાલે છે. '
            'ક્લાઉડ બેકઅપ ચાલુ કરવા lib/core/firebase_config.dart માં તમારા Firebase પ્રોજેક્ટની વિગતો ભરો.',
          ),
        ),
      );
    }
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        final user = snap.data ?? FirebaseAuth.instance.currentUser;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: user == null ? _loginForm() : _signedIn(user),
          ),
        );
      },
    );
  }

  Widget _loginForm() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ક્લાઉડ બેકઅપ માટે લૉગિન કરો'),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(label: Text('Email'), border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(label: Text('Password (6+ અક્ષર)'), border: OutlineInputBorder()),
          ),
          if (_msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_msg!, style: const TextStyle(color: AppTheme.expenseRed)),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => _auth(false),
                  child: const Text('લૉગિન'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _auth(true),
                  child: const Text('નવું ખાતું'),
                ),
              ),
            ],
          ),
        ],
      );

  Widget _signedIn(User user) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('લૉગિન: ${user.email ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ValueListenableBuilder<String>(
            valueListenable: SyncService.i.status,
            builder: (context, s, _) => Text(s.isEmpty ? 'ઓટોમેટિક સિંક ચાલુ છે' : s),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => SyncService.i.sync(),
                  icon: const Icon(Icons.sync),
                  label: const Text('હમણાં સિંક કરો'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    Settings.lastPull = 0;
                    Settings.lastPush = 0;
                  },
                  child: const Text('લૉગઆઉટ'),
                ),
              ),
            ],
          ),
        ],
      );
}

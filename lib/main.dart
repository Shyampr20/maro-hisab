import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/firebase_boot.dart';
import 'core/i18n/translations.dart';
import 'data/currency.dart';
import 'data/db.dart';
import 'data/repository.dart';
import 'data/settings.dart';
import 'providers.dart';
import 'sync/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await Settings.init();
  L.current = Settings.lang;
  await AppDb.get();
  await Rates.load();
  await FirebaseBoot.init();

  final container = ProviderContainer();
  void bump() => container.read(refreshProvider.notifier).state++;
  Repo.i.onChanged = () {
    bump();
    SyncService.i.markChanged();
  };
  SyncService.i.onPulled = bump;
  SyncService.i.start();

  runApp(UncontrolledProviderScope(container: container, child: const MaroHisabApp()));

  // Background tasks after the first frame.
  SyncService.i.sync();
  Rates.refresh().then((ok) {
    if (ok) bump();
  });
}

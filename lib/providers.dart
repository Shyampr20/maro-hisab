import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/utils.dart';
import 'data/models.dart';
import 'data/repository.dart';
import 'data/settings.dart';

/// Incremented after any data change so providers reload.
final refreshProvider = StateProvider<int>((ref) => 0);

final langProvider = StateProvider<String>((ref) => Settings.lang);

final baseProvider = StateProvider<String>((ref) => Settings.baseCurrency);

final accountsProvider = FutureProvider<List<Account>>((ref) {
  ref.watch(refreshProvider);
  return Repo.i.accounts();
});

final categoriesProvider = FutureProvider<List<Category>>((ref) {
  ref.watch(refreshProvider);
  return Repo.i.categories();
});

final balancesProvider = FutureProvider<Map<String, double>>((ref) {
  ref.watch(refreshProvider);
  ref.watch(baseProvider);
  return Repo.i.balances();
});

final txRangeProvider = FutureProvider.family<List<TxItem>, Range>((ref, r) {
  ref.watch(refreshProvider);
  return Repo.i.txs(r.$1, r.$2);
});

final budgetsProvider = FutureProvider.family<List<Budget>, String>((ref, month) {
  ref.watch(refreshProvider);
  return Repo.i.budgets(month);
});

final goalsProvider = FutureProvider<List<Goal>>((ref) {
  ref.watch(refreshProvider);
  return Repo.i.goals();
});

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/firebase_boot.dart';
import '../core/utils.dart';
import '../data/db.dart';
import '../data/settings.dart';

/// Offline-first sync: SQLite is the source of truth on the phone,
/// Firestore is the cloud backup. Conflict rule: newest updated_at wins.
class SyncService {
  SyncService._();
  static final SyncService i = SyncService._();

  static const _tables = ['accounts', 'categories', 'transactions', 'budgets', 'goals'];

  final ValueNotifier<String> status = ValueNotifier<String>('');
  void Function()? onPulled;
  bool _running = false;
  Timer? _debounce;

  bool get available => FirebaseBoot.ready && FirebaseAuth.instance.currentUser != null;

  void start() {
    Timer.periodic(const Duration(minutes: 2), (_) => sync());
  }

  void markChanged() {
    if (!available) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 4), sync);
  }

  Future<void> sync() async {
    if (_running || !available) return;
    _running = true;
    status.value = 'સિંક ચાલુ છે…';
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final fs = FirebaseFirestore.instance;
      final db = await AppDb.get();
      final started = DateTime.now().millisecondsSinceEpoch;
      final lastPull = Settings.lastPull;
      final lastPush = Settings.lastPush;
      var pulled = 0;

      // 1) Pull newer remote rows (also acts as the "am I online?" check).
      for (final t in _tables) {
        final snap = await fs
            .collection('users')
            .doc(uid)
            .collection(t)
            .where('updated_at', isGreaterThan: lastPull)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 20));
        for (final d in snap.docs) {
          final remote = Map<String, Object?>.from(d.data());
          remote['id'] = d.id;
          final rUpd = (remote['updated_at'] as num?)?.toInt() ?? 0;
          final local = await db.query(t,
              columns: ['updated_at'], where: 'id = ?', whereArgs: [d.id]);
          final lUpd = local.isEmpty ? -1 : (local.first['updated_at'] as num).toInt();
          if (rUpd > lUpd) {
            await db.insert(t, remote, conflictAlgorithm: ConflictAlgorithm.replace);
            pulled++;
          }
        }
      }

      // 2) Push local rows changed since the last push.
      for (final t in _tables) {
        final rows = await db.query(t, where: 'updated_at > ?', whereArgs: [lastPush]);
        for (var i = 0; i < rows.length; i += 400) {
          final batch = fs.batch();
          for (final r in rows.skip(i).take(400)) {
            batch.set(
              fs.collection('users').doc(uid).collection(t).doc(r['id'] as String),
              Map<String, Object?>.from(r),
            );
          }
          await batch.commit().timeout(const Duration(seconds: 20));
        }
      }

      Settings.lastPull = started;
      Settings.lastPush = started;
      status.value = 'છેલ્લું સિંક: ${Fmt.dateTime(DateTime.now())}';
      if (pulled > 0) onPulled?.call();
    } catch (_) {
      status.value = 'સિંક થઈ શક્યું નહીં (ઇન્ટરનેટ તપાસો). પછી ફરી પ્રયત્ન થશે.';
    } finally {
      _running = false;
    }
  }
}

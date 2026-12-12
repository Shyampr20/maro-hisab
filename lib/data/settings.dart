import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings {
  Settings._();
  static late SharedPreferences _p;

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
  }

  static String get baseCurrency => _p.getString('base') ?? 'INR';
  static set baseCurrency(String v) {
    _p.setString('base', v);
  }

  static String get lang => _p.getString('lang') ?? 'gu';
  static set lang(String v) {
    _p.setString('lang', v);
  }

  static bool get hasPin => (_p.getString('pin') ?? '').isNotEmpty;
  static String _hash(String pin) =>
      sha256.convert(utf8.encode('maro_hisab:$pin')).toString();
  static void setPin(String pin) {
    _p.setString('pin', _hash(pin));
  }

  static bool checkPin(String pin) => _p.getString('pin') == _hash(pin);
  static void clearPin() {
    _p.remove('pin');
    _p.setBool('bio', false);
  }

  static bool get biometric => _p.getBool('bio') ?? false;
  static set biometric(bool v) {
    _p.setBool('bio', v);
  }

  static int get lastPull => _p.getInt('lastPull') ?? 0;
  static set lastPull(int v) {
    _p.setInt('lastPull', v);
  }

  static int get lastPush => _p.getInt('lastPush') ?? 0;
  static set lastPush(int v) {
    _p.setInt('lastPush', v);
  }

  static int get ratesUpdated => _p.getInt('ratesUpdated') ?? 0;
  static set ratesUpdated(int v) {
    _p.setInt('ratesUpdated', v);
  }
}

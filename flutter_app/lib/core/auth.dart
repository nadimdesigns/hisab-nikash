import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'flavor.dart';

const validShopTypes = {'grocery', 'pharmacy', 'tea_stall', 'raw_market', 'wholesale', 'fashion', 'agriculture', 'other', 'salon', 'samity', 'personal', 'education', 'service'};

/// Each of the five apps has its own accounts: the shop app (dokan) keeps `<phone>@hisabnikash.com`, the others
/// use `<phone>@<app>.hisabnikash.com`, so one phone number can sign up separately in every app.
String authEmailFor(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  return flavor.id == 'dokan' ? '$digits@$phoneDomain' : '$digits@${flavor.id}.$phoneDomain';
}
String authPasswordFor(String pin) => 'H1$pin';

/// "01XXXXXXXXX" from whatever was typed (10 digits get the leading 0).
String normalizePhone(String raw) {
  var v = raw.replaceAll(RegExp(r'\D'), '');
  if (v.length == 10 && v[0] != '0') v = '0$v';
  return v.length > 11 ? v.substring(0, 11) : v;
}

bool validBdPhone(String v) => RegExp(r'^01[3-9]\d{8}$').hasMatch(v);

class AuthResult {
  AuthResult.ok({this.userId, this.alreadyRegistered = false}) : error = null;
  AuthResult.fail(this.error)
      : userId = null,
        alreadyRegistered = false;
  final String? userId;
  final String? error;
  final bool alreadyRegistered;
  bool get isOk => error == null;
}

/// Phone + PIN accounts on Supabase (same ones as the web app). The signed-in account is remembered on the
/// device, so the app opens offline: only signing up or logging in needs internet.
class AuthService extends ChangeNotifier {
  AuthService(this._prefs);
  final SharedPreferences _prefs;

  static const _activeKey = 'hisab-nikash-active-account';
  static const _sessionKey = 'hisab-nikash-device-session';

  SupabaseClient get client => Supabase.instance.client;

  String? userId;
  String? phone;
  bool ready = false;

  void init() {
    final session = client.auth.currentSession;
    userId = session?.user.id ?? _prefs.getString(_activeKey);
    phone = session?.user.email?.split('@').first ?? _prefs.getString('hisab-nikash-phone');
    // Trust the stored session offline; only signing out ends it.
    if (session == null && userId != null) {
      final raw = _prefs.getString(_sessionKey);
      if (raw != null) {
        // Restore the session for the network calls (refresh happens when online). Failures are fine offline.
        client.auth.recoverSession(raw).catchError((_) => AuthResponse());
      }
    }
    client.auth.onAuthStateChange.listen((s) {
      final sess = s.session;
      if (sess != null) {
        _prefs.setString(_sessionKey, jsonEncode(sess.toJson()));
        if (userId != sess.user.id) {
          userId = sess.user.id;
          _prefs.setString(_activeKey, userId!);
          notifyListeners();
        }
      }
    });
    ready = true;
    notifyListeners();
  }

  bool get signedIn => userId != null;

  Future<bool> phoneHasAccount(String phone) async {
    try {
      final r = await client.rpc('hisab_nikash_phone_has_account', params: {'_phone': phone, '_app': flavor.id});
      return r == true;
    } catch (_) {
      return false;
    }
  }

  Future<AuthResult> signIn(String phone, String pin) async {
    try {
      final r = await client.auth.signInWithPassword(email: authEmailFor(phone), password: authPasswordFor(pin));
      final id = r.user?.id;
      if (id == null) return AuthResult.fail('লগইন করা যায়নি। আবার চেষ্টা করুন।');
      _remember(id, phone, r.session);
      return AuthResult.ok(userId: id);
    } on AuthException catch (e) {
      return AuthResult.fail(_mapError(e.message));
    } catch (_) {
      return AuthResult.fail('ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
    }
  }

  /// Creates the account (already confirmed on the server, no email), then signs in.
  Future<AuthResult> signUp(String phone, String pin) async {
    var already = false;
    try {
      final r = await client.functions.invoke('hisab-nikash-signup', body: {'phone': phone.replaceAll(RegExp(r'\D'), ''), 'pin': pin, 'app': flavor.id});
      if (r.status >= 400) {
        final d = r.data;
        final code = d is Map ? d['error']?.toString() : null;
        if (code == 'already_registered') {
          already = true;
        } else if (code == 'rate_limited') {
          return AuthResult.fail('অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।');
        } else {
          return AuthResult.fail('অ্যাকাউন্ট তৈরি করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
        }
      }
    } on FunctionException catch (e) {
      final d = e.details;
      final code = d is Map ? d['error']?.toString() : null;
      if (code == 'already_registered' || e.status == 409) {
        already = true;
      } else if (code == 'rate_limited') {
        return AuthResult.fail('অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।');
      } else {
        return AuthResult.fail('অ্যাকাউন্ট তৈরি করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
      }
    } catch (_) {
      return AuthResult.fail('অ্যাকাউন্ট তৈরি করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
    }
    try {
      final r = await client.auth.signInWithPassword(email: authEmailFor(phone), password: authPasswordFor(pin));
      final id = r.user?.id;
      if (id == null) return AuthResult.fail('লগইন করা যায়নি। আবার চেষ্টা করুন।');
      _remember(id, phone, r.session);
      return AuthResult.ok(userId: id, alreadyRegistered: already);
    } on AuthException catch (e) {
      return AuthResult.fail(already ? 'এই নম্বরে ইতিমধ্যে অ্যাকাউন্ট আছে। সঠিক পিন দিন।' : _mapError(e.message));
    } catch (_) {
      return AuthResult.fail('ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
    }
  }

  void _remember(String id, String phone, Session? s) {
    userId = id;
    this.phone = phone;
    _prefs.setString(_activeKey, id);
    _prefs.setString('hisab-nikash-phone', phone);
    if (s != null) _prefs.setString(_sessionKey, jsonEncode(s.toJson()));
    notifyListeners();
  }

  /// The account's permanent type (`user_metadata.shop_type`): the server's value always wins.
  Future<String?> serverShopType() async {
    try {
      final r = await client.auth.getUser();
      final t = r.user?.userMetadata?['shop_type'];
      return t is String && validShopTypes.contains(t) ? t : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveShopType(String type) async {
    if (!validShopTypes.contains(type)) return;
    try {
      await client.auth.updateUser(UserAttributes(data: {'shop_type': type}));
    } catch (_) {
      /* offline: settled later */
    }
  }

  Future<void> signOut() async {
    userId = null;
    await _prefs.remove(_activeKey);
    await _prefs.remove(_sessionKey);
    notifyListeners();
    try {
      await client.auth.signOut();
    } catch (_) {
      /* offline: still signed out on this device */
    }
  }

  String _mapError(String m) {
    final s = m.toLowerCase();
    if (s.contains('invalid login')) return 'ফোন নম্বর বা পিন ভুল।';
    if (s.contains('rate') || s.contains('too many')) return 'অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।';
    if (s.contains('network') || s.contains('fetch') || s.contains('socket')) return 'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';
    return 'লগইন করা যায়নি। আবার চেষ্টা করুন।';
  }
}

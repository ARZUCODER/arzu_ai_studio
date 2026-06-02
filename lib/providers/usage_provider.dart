import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_provider.dart';

const int kFreeLimit = 10;

class UsageState {
  final int usedToday;
  final int dailyLimit;
  final bool isPremium;
  final bool initialized;

  const UsageState({
    this.usedToday = 0,
    this.dailyLimit = kFreeLimit,
    this.isPremium = false,
    this.initialized = false,
  });

  bool get canSend => usedToday < dailyLimit;
  int get remaining => (dailyLimit - usedToday).clamp(0, dailyLimit);
  bool get isUnlimited => dailyLimit >= 999;

  UsageState copyWith({
    int? usedToday,
    int? dailyLimit,
    bool? isPremium,
    bool? initialized,
  }) =>
      UsageState(
        usedToday: usedToday ?? this.usedToday,
        dailyLimit: dailyLimit ?? this.dailyLimit,
        isPremium: isPremium ?? this.isPremium,
        initialized: initialized ?? this.initialized,
      );
}

final usageProvider =
StateNotifierProvider<UsageNotifier, UsageState>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  final uid = user?.uid ?? 'guest';
  final email = user?.email ?? '';
  return UsageNotifier(uid, email);
});

class UsageNotifier extends StateNotifier<UsageState> {
  final String _uid;
  final String _email;

  UsageNotifier(this._uid, this._email) : super(const UsageState()) {
    _init();
  }

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      FirebaseFirestore.instance.collection('users').doc(_uid);

  DocumentReference<Map<String, dynamic>> _promoRef(String code) =>
      FirebaseFirestore.instance.collection('promo_redemptions').doc(code);

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _today();
    final storedDate = prefs.getString('${_uid}_usage_date');
    int usedToday = 0;
    if (storedDate == today) {
      usedToday = prefs.getInt('${_uid}_usage_count') ?? 0;
    } else {
      await prefs.setString('${_uid}_usage_date', today);
      await prefs.setInt('${_uid}_usage_count', 0);
    }

    bool isPremium = false;
    if (_uid != 'guest') {
      try {
        final doc = await _userDoc.get();
        if (doc.exists) {
          isPremium = (doc.data()?['is_premium'] as bool?) ?? false;
        } else {
          isPremium = prefs.getBool('${_uid}_is_premium') ?? false;
        }
      } catch (_) {
        isPremium = prefs.getBool('${_uid}_is_premium') ?? false;
      }
      await prefs.setBool('${_uid}_is_premium', isPremium);
    }

    await _fetchRemoteConfig();
    int dailyLimit = kFreeLimit;
    if (isPremium) {
      final rc = FirebaseRemoteConfig.instance;
      final rcLimit = rc.getInt('premium_daily_limit');
      dailyLimit = rcLimit > 0 ? rcLimit : 999;
    }

    if (!mounted) return;
    state = UsageState(
      usedToday: usedToday,
      dailyLimit: dailyLimit,
      isPremium: isPremium,
      initialized: true,
    );
  }

  Future<bool> activatePromo(String code) async {
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 15),
        minimumFetchInterval: Duration.zero,
      ));
      await rc.setDefaults({'promo_codes': '[]', 'premium_daily_limit': 999});
      await rc.fetchAndActivate();
    } catch (_) {}

    try {
      final rc = FirebaseRemoteConfig.instance;
      final codesJson = rc.getString('promo_codes');
      final codes = List<String>.from(jsonDecode(codesJson));
      final normalized = code.trim().toUpperCase();

      if (!codes.contains(normalized)) return false;

      try {
        final redemptionDoc = await _promoRef(normalized).get();
        if (redemptionDoc.exists) {
          final claimedByUid = redemptionDoc.data()?['uid'] as String?;
          if (claimedByUid != null && claimedByUid != _uid) {
            return false;
          }
        }

        await _promoRef(normalized).set({
          'uid': _uid,
          'email': _email,
          'redeemed_at': FieldValue.serverTimestamp(),
        });

        await _userDoc.set({
          'is_premium': true,
          'premium_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('${_uid}_is_premium', true);

      final premiumLimit = rc.getInt('premium_daily_limit');
      final limit = premiumLimit > 0 ? premiumLimit : 999;

      if (!mounted) return true;
      state = state.copyWith(isPremium: true, dailyLimit: limit);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> recordUsage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_uid}_usage_date', _today());
    final newCount = state.usedToday + 1;
    await prefs.setInt('${_uid}_usage_count', newCount);
    if (!mounted) return;
    state = state.copyWith(usedToday: newCount);
  }

  Future<void> _fetchRemoteConfig() async {
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ));
      await rc.setDefaults({'promo_codes': '[]', 'premium_daily_limit': 999});
      await rc.fetchAndActivate();
    } catch (_) {}
  }

  String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }
}
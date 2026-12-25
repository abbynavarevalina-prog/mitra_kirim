import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MerchantProfile {
  const MerchantProfile({
    this.fullName = '',
    this.shopName = '',
    this.email = '',
    this.category = '',
    this.province = '',
    this.photoBase64 = '',
    this.avatarKey = '',
    this.photoSize = 54,
    this.photoScale = 1,
  });

  final String fullName;
  final String shopName;
  final String email;
  final String category;
  final String province;
  final String photoBase64;
  final String avatarKey;
  final double photoSize;
  final double photoScale;

  MerchantProfile copyWith({
    String? fullName,
    String? shopName,
    String? email,
    String? category,
    String? province,
    String? photoBase64,
    String? avatarKey,
    double? photoSize,
    double? photoScale,
  }) {
    return MerchantProfile(
      fullName: fullName ?? this.fullName,
      shopName: shopName ?? this.shopName,
      email: email ?? this.email,
      category: category ?? this.category,
      province: province ?? this.province,
      photoBase64: photoBase64 ?? this.photoBase64,
      avatarKey: avatarKey ?? this.avatarKey,
      photoSize: photoSize ?? this.photoSize,
      photoScale: photoScale ?? this.photoScale,
    );
  }

  String get greetingName {
    if (shopName.trim().isNotEmpty) return shopName.trim();
    if (fullName.trim().isNotEmpty) return fullName.trim();
    if (email.trim().isNotEmpty) return email.split('@').first;
    return 'Toko Anda';
  }

  factory MerchantProfile.fromJson(Map<String, dynamic> json) {
    return MerchantProfile(
      fullName: _firstString(json, ['nama_lengkap', 'full_name', 'name']),
      shopName: _firstString(json, [
        'nama_toko',
        'shop_name',
        'nama_toko_umkm',
      ]),
      email: _firstString(json, ['email', 'username', 'nomor_hp']),
      category: _firstString(json, ['kategori_produk', 'category', 'kategori']),
      province: _firstString(json, [
        'provinsi_asal',
        'provinsi_penjual',
        'province',
      ]),
      photoBase64: _firstString(json, ['foto_toko', 'photo_base64']),
      avatarKey: _firstString(json, ['avatar_toko', 'avatar_key']),
      photoSize: _firstDouble(json, ['ukuran_foto', 'photo_size'], 54),
      photoScale: _firstDouble(json, ['skala_foto', 'photo_scale'], 1),
    );
  }

  Map<String, String> toJson() => {
    'nama_lengkap': fullName,
    'nama_toko': shopName,
    'email': email,
    'kategori_produk': category,
    'provinsi_asal': province,
    'foto_toko': photoBase64,
    'avatar_toko': avatarKey,
    'ukuran_foto': photoSize.toString(),
    'skala_foto': photoScale.toString(),
  };

  static String _firstString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  static double _firstDouble(
    Map<String, dynamic> json,
    List<String> keys,
    double fallback,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }
}

class SavedSimulation {
  const SavedSimulation({
    required this.id,
    required this.title,
    required this.category,
    required this.origin,
    required this.destination,
    required this.courier,
    required this.price,
    required this.duration,
    required this.detail,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String category;
  final String origin;
  final String destination;
  final String courier;
  final int price;
  final String duration;
  final String detail;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'origin': origin,
    'destination': destination,
    'courier': courier,
    'price': price,
    'duration': duration,
    'detail': detail,
    'created_at': createdAt.toIso8601String(),
  };

  factory SavedSimulation.fromJson(Map<String, dynamic> json) {
    return SavedSimulation(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      origin: json['origin'] as String,
      destination: json['destination'] as String,
      courier: json['courier'] as String,
      price: json['price'] as int,
      duration: json['duration'] as String,
      detail: json['detail'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class MerchantData {
  MerchantData._();

  static const _activeAccountKey = 'mitra_kirim_active_account';
  static const _profilePrefix = 'mitra_kirim_profile_';
  static const _simulationPrefix = 'mitra_kirim_simulations_';

  static final ValueNotifier<MerchantProfile> profile = ValueNotifier(
    const MerchantProfile(),
  );
  static final ValueNotifier<List<SavedSimulation>> simulations = ValueNotifier(
    const [],
  );
  static String _activeAccount = '';

  static Future<void> init() async {
    final preferences = await SharedPreferences.getInstance();
    _activeAccount = preferences.getString(_activeAccountKey) ?? '';
    profile.value = await _readProfile(preferences, _activeAccount);
    simulations.value = await _readSimulations(preferences, _activeAccount);
  }

  static Future<void> saveRegisteredProfile(MerchantProfile value) async {
    final account = _normalizeAccount(value.email);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _profileKey(account),
      jsonEncode(value.toJson()),
    );
  }

  static Future<void> updateProfile(MerchantProfile value) async {
    final preferences = await SharedPreferences.getInstance();
    final account = _activeAccount.isEmpty
        ? _normalizeAccount(value.email)
        : _activeAccount;
    await preferences.setString(
      _profileKey(account),
      jsonEncode(value.toJson()),
    );
    profile.value = value;
  }

  static Future<void> activateAccount(
    String identifier, {
    Map<String, dynamic>? serverProfile,
  }) async {
    final account = _normalizeAccount(identifier);
    final preferences = await SharedPreferences.getInstance();
    final localProfile = await _readProfile(preferences, account);
    final profileData = <String, dynamic>{
      ...localProfile.toJson(),
      if (identifier.contains('@')) 'email': identifier.trim(),
      ...?serverProfile,
    };
    final resolvedProfile = MerchantProfile.fromJson(profileData).copyWith(
      photoBase64: localProfile.photoBase64,
      avatarKey: localProfile.avatarKey,
      photoSize: localProfile.photoSize,
      photoScale: localProfile.photoScale,
    );
    _activeAccount = account;
    await preferences.setString(_activeAccountKey, account);
    await preferences.setString(
      _profileKey(account),
      jsonEncode(resolvedProfile.toJson()),
    );
    profile.value = resolvedProfile;
    simulations.value = await _readSimulations(preferences, account);
  }

  static Future<void> deactivateAccount() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_activeAccountKey);
    _activeAccount = '';
    profile.value = const MerchantProfile();
    simulations.value = const [];
  }

  static Future<void> addSimulation(SavedSimulation simulation) async {
    final preferences = await SharedPreferences.getInstance();
    final existing = await _readSimulations(preferences, _activeAccount);
    final updated = [simulation, ...existing].take(50).toList();
    await preferences.setString(
      _simulationKey(_activeAccount),
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    simulations.value = updated;
  }

  static String _normalizeAccount(String value) => value.trim().toLowerCase();

  static String _profileKey(String account) => '$_profilePrefix$account';

  static String _simulationKey(String account) =>
      '$_simulationPrefix${account.isEmpty ? 'guest' : account}';

  static Future<MerchantProfile> _readProfile(
    SharedPreferences preferences,
    String account,
  ) async {
    if (account.isEmpty) return const MerchantProfile();
    final encoded = preferences.getString(_profileKey(account));
    if (encoded == null) return const MerchantProfile();
    final json = jsonDecode(encoded);
    if (json is! Map<String, dynamic>) return const MerchantProfile();
    return MerchantProfile.fromJson(json);
  }

  static Future<List<SavedSimulation>> _readSimulations(
    SharedPreferences preferences,
    String account,
  ) async {
    final encoded = preferences.getString(_simulationKey(account));
    if (encoded == null) return const [];
    final json = jsonDecode(encoded);
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(SavedSimulation.fromJson)
        .toList();
  }
}

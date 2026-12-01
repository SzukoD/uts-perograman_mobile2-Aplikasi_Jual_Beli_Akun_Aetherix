import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  final _svc = SupabaseService.instance;
  StreamSubscription<AuthState>? _sub;

  Profile? profile;
  bool initializing = true;

  bool get isLoggedIn => _svc.currentUser != null && profile != null;
  String? get userId => _svc.currentUserId;
  bool get isSeller => profile?.isSeller ?? false;
  bool get isAdmin => profile?.isAdmin ?? false;
  bool get isBuyer => profile?.isBuyer ?? true;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    await _loadProfileSafe();
    initializing = false;
    notifyListeners();

    _sub = _svc.client.auth.onAuthStateChange.listen((e) async {
      if (e.event == AuthChangeEvent.signedOut) {
        profile = null;
        notifyListeners();
      } else if (e.event == AuthChangeEvent.signedIn ||
          e.event == AuthChangeEvent.tokenRefreshed ||
          e.event == AuthChangeEvent.userUpdated) {
        await _loadProfileSafe();
        notifyListeners();
      }
    });
  }

  Future<void> _loadProfileSafe() async {
    if (_svc.currentUser == null) {
      profile = null;
      return;
    }
    try {
      final p = await _svc.fetchProfile();
      if (p != null && p.isBanned) {
        await _svc.logout();
        profile = null;
        return;
      }
      profile = p;
    } catch (_) {
      profile = null;
    }
  }

  Future<void> login(String email, String password) async {
    await _svc.login(email, password);
    final p = await _svc.fetchProfile();
    if (p == null) {
      await _svc.logout();
      throw Exception(
          'Profil akun belum tersedia di database. Pastikan supabase/schema.sql sudah dijalankan di Supabase SQL Editor.');
    }
    if (p.isBanned) {
      await _svc.logout();
      throw Exception('Akun kamu telah dinonaktifkan oleh Administrator.');
    }
    profile = p;
    notifyListeners();
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String role,
    String? storeName,
  }) async {
    final res = await _svc.register(
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
      role: role,
      storeName: storeName,
    );
    if (res.session != null) {
      profile = await _svc.fetchProfile();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> resendConfirmation(String email) =>
      _svc.resendConfirmationEmail(email);

  Future<void> reloadProfile() async {
    await _loadProfileSafe();
    notifyListeners();
  }

  Future<void> logout() async {
    await _svc.logout();
    profile = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../services/supabase_service.dart';

/// Kunci global agar notifikasi bisa muncul (pop-up) dari mana saja.
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

class NotifProvider extends ChangeNotifier {
  final _svc = SupabaseService.instance;
  String? _userId;
  StreamSubscription<List<AppNotification>>? _sub;
  
  final Set<String> _seen = {};
  bool _first = true;

  List<AppNotification> items = [];
  int get unread => items.where((n) => !n.isRead).length;

  void setUser(String? id) {
    if (id == _userId) return;
    _userId = id;
    _sub?.cancel();
    items = [];
    _seen.clear();
    _first = true;
    if (id != null) Future.microtask(_listen);
  }

  void _listen() {
    _sub = _svc.notificationStream().listen((list) {
      items = list;
      if (_first) {
        _seen.addAll(list.map((n) => n.id));
        _first = false;
      } else {
        for (final n in list) {
          if (_seen.add(n.id) && !n.isRead) _popup(n);
        }
      }
      notifyListeners();
    }, onError: (_) {});
  }

  /// Notifikasi pop-up di dalam aplikasi saat ada pesanan / chat baru.
  void _popup(AppNotification n) {
    final m = messengerKey.currentState;
    if (m == null) return;
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF570000),
      duration: const Duration(seconds: 4),
      content: Row(children: [
        Icon(n.type == 'chat' ? Icons.chat_bubble : Icons.notifications_active,
            color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(n.title,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              Text(n.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
      ]),
    ));
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    await _svc.markNotificationRead(n.id);
  }

  Future<void> markAllRead() => _svc.markAllNotificationsRead();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

import 'package:flutter/services.dart';

class ActivityReminders {
  static const channel = MethodChannel('agrivision360/activities');
  Future<void> account(String owner) =>
      channel.invokeMethod<void>('account', {'owner': owner});
  Future<String> sync(
    String owner,
    List<Map<String, Object>> rows, {
    required bool full,
  }) async =>
      await channel.invokeMethod<String>('sync', {
        'owner': owner,
        'rows': rows,
        'full': full,
      }) ??
      'unavailable';
  Future<void> settings() => channel.invokeMethod<void>('settings');
  Future<({int id, String owner})?> tap() async {
    final map = await channel.invokeMapMethod<String, Object?>('tap');
    if (map == null || map['id'] is! int || map['owner'] is! String) {
      return null;
    }
    return (id: map['id'] as int, owner: map['owner'] as String);
  }

  void onOpen(Future<void> Function()? handler) => channel.setMethodCallHandler(
    handler == null
        ? null
        : (call) async {
            if (call.method == 'opened') await handler();
          },
  );
}

import 'package:flutter/services.dart';

class ArticleSource {
  static const _channel = MethodChannel('agrivision360/knowledge');
  static bool isLink(String text) {
    final uri = Uri.tryParse(text);
    return uri != null &&
        {'http', 'https'}.contains(uri.scheme) &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !text.contains(RegExp(r'[\\\s]'));
  }

  static Future<bool> open(String text) async {
    if (!isLink(text)) return false;
    try {
      return await _channel.invokeMethod<bool>('open', text) ?? false;
    } on PlatformException {
      return false;
    }
  }
}

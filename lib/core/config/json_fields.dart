import 'package:wallet_monitor/core/config/json_config.dart';

extension JsonFields on Json {
  String text(String key) {
    final value = this[key];
    if (value is! String) throw FormatException('Missing text', key);
    return value;
  }

  Json section(String key) {
    final value = this[key];
    if (value is! Json) throw FormatException('Missing section', key);
    return value;
  }
}

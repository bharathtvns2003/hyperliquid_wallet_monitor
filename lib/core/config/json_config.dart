import 'dart:convert';

import 'package:flutter/services.dart';

typedef Json = Map<String, Object?>;

Future<T> loadJsonConfig<T>(
  String asset,
  T Function(Json json) fromJson, {
  AssetBundle? bundle,
}) async {
  final raw = await (bundle ?? rootBundle).loadString(asset);
  return fromJson(jsonDecode(raw) as Json);
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallet_monitor/app/config/app_texts.dart';
import 'package:wallet_monitor/main.dart' as app;

// These tests run the real app against the real Hyperliquid API, on a device.

const trader1 = '0xf5d81a135f756ca16544e53c20fc20643ec3ad53';

// Starts the app from a clean install: no profile, rules or inbox.
Future<AppTexts> launchClean() async {
  await (await SharedPreferences.getInstance()).clear();
  await app.main();
  return AppTexts.load();
}

// Pumps until [finder] matches. Not pumpAndSettle: spinners and the live
// socket keep scheduling frames.
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out after $timeout waiting for $finder');
}

// Lets real time pass while frames keep pumping.
Future<void> pumpFor(WidgetTester tester, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

// Sends the lifecycle change the way the engine does, so the framework
// walks the intermediate states (inactive, hidden) itself.
Future<void> _lifecycle(WidgetTester tester, AppLifecycleState state) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.lifecycle.name,
    SystemChannels.lifecycle.codec.encodeMessage(state.toString()),
    (_) {},
  );
}

// A paused app gets no frames, so wait in real time instead of pumping.
Future<void> background(
  WidgetTester tester, {
  Duration stay = const Duration(seconds: 2),
}) async {
  await _lifecycle(tester, AppLifecycleState.paused);
  await Future<void>.delayed(stay);
}

Future<void> foreground(WidgetTester tester) async {
  await _lifecycle(tester, AppLifecycleState.resumed);
  await tester.pump();
}

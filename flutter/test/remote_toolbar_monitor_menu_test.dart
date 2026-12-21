import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/shared_state.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/widgets/remote_toolbar.dart';
import 'package:flutter_hbb/generated_bridge.dart' hide Display;
import 'package:flutter_hbb/models/model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Binding extends Fake implements RustdeskImpl {
  final List<List<int>> switchedDisplays = [];
  String showMonitorsToolbar = '';
  String displaysAsIndividualWindows = 'N';

  @override
  String translate(
          {required String name, required String locale, dynamic hint}) =>
      name;

  @override
  String mainGetLocalOption({required String key, dynamic hint}) => '';

  @override
  String getLocalFlutterOption({required String k, dynamic hint}) => '';

  @override
  String mainGetUserDefaultOption({required String key, dynamic hint}) {
    if (key == kKeyShowMonitorsToolbar) {
      return showMonitorsToolbar;
    }
    return '';
  }

  @override
  String? sessionGetDisplaysAsIndividualWindows(
          {required SessionID sessionId, dynamic hint}) =>
      displaysAsIndividualWindows;

  @override
  Future<void> sessionSetDisplaysAsIndividualWindows(
      {required SessionID sessionId,
      required String value,
      dynamic hint}) async {
    displaysAsIndividualWindows = value;
  }

  @override
  Future<void> sessionSwitchDisplay({
    required bool isDesktop,
    required SessionID sessionId,
    required Int32List value,
    dynamic hint,
  }) async {
    switchedDisplays.add(value.toList());
  }

  @override
  Future<String?> sessionGetViewStyle(
          {required SessionID sessionId, dynamic hint}) async =>
      null;

  @override
  Future<void> sessionSetSize({
    required SessionID sessionId,
    required int display,
    required int width,
    required int height,
    dynamic hint,
  }) async {}

  @override
  bool isDisableAb({dynamic hint}) => false;

  @override
  bool isDisableAccount({dynamic hint}) => false;

  @override
  bool isDisableGroupPanel({dynamic hint}) => false;
}

void main() {
  late _Binding binding;

  setUpAll(() async {
    isTest = true;
    binding = _Binding();
    platformFFI.setBindingForTesting(binding);
    await initGlobalFFI();
  });

  setUp(() {
    binding.switchedDisplays.clear();
    binding.showMonitorsToolbar = '';
    binding.displaysAsIndividualWindows = 'N';
    final pi = gFFI.ffiModel.pi;
    final d1 = Display()
      ..x = 0
      ..y = 0
      ..width = 1920
      ..height = 1080;
    final d2 = Display()
      ..x = 1920
      ..y = 0
      ..width = 1920
      ..height = 1080;
    pi.displays
      ..clear()
      ..addAll([d1, d2]);
    pi.displaysCount.value = 2;
    pi.currentDisplay = 0;
    pi.isSupportMultiUiSession = true;
    CurrentDisplayState.init(gFFI.id);
    CurrentDisplayState.find(gFFI.id).value = 0;
  });

  testWidgets(
      'direct click switches displays without opening bubble; trailing icon opens bubble',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: MyTheme.lightTheme,
      home: Scaffold(
        body: Center(
          child: buildMonitorMenuForTesting(
            id: gFFI.id,
            ffi: gFFI,
            setRemoteState: (fn) => fn(),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    expect(find.text('Show displays as individual windows'), findsNothing);

    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(binding.switchedDisplays, [
      [1],
    ]);
    expect(CurrentDisplayState.find(gFFI.id).value, 1);
    expect(find.text('Show displays as individual windows'), findsNothing);

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(binding.switchedDisplays, [
      [1],
      [0],
    ]);
    expect(CurrentDisplayState.find(gFFI.id).value, 0);
    expect(find.text('Show displays as individual windows'), findsNothing);

    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pumpAndSettle();
    expect(find.text('Show displays as individual windows'), findsOneWidget);
  });
}

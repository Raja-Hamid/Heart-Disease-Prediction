import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:heart_disease_predicion_app/main.dart';
import 'package:heart_disease_predicion_app/models/heart_field.dart';
import 'package:heart_disease_predicion_app/models/prediction_result.dart';
import 'package:heart_disease_predicion_app/screens/input_screen.dart';
import 'package:heart_disease_predicion_app/screens/result_screen.dart';
import 'package:heart_disease_predicion_app/services/api_service.dart';
import 'package:heart_disease_predicion_app/theme.dart';
import 'package:heart_disease_predicion_app/widgets/ember_heart.dart';
import 'package:heart_disease_predicion_app/widgets/ember_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, num> reply({int logistic = 1, int ann = 1}) => {
  'logistic_prediction': logistic,
  'logistic_probability': logistic == 1 ? 0.8 : 0.2,
  'logistic_accuracy': 0.84,
  'ann_prediction': ann,
  'ann_probability': ann, // whole number on purpose
  'ann_accuracy': 0.84,
};

void setScreen(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<http.Response> ok(http.Request _) async =>
    http.Response(jsonEncode(reply()), 200);

/// Opens the questions, or the list of answers when an [example] is given.
Future<void> openForm(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler, {
  Map<String, num>? example,
  Size size = const Size(360, 640),
  double textScale = 1,
}) async {
  setScreen(tester, size, textScale: textScale);
  await tester.pumpWidget(
    GetMaterialApp(theme: appTheme, home: const Text('first')),
  );
  Get.to<void>(
    () => InputScreen(
      example: example,
      apiService: ApiService(client: MockClient(handler)),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  // The button ignores taps while one step makes way for the next.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// For tests with motion on, where the heart never settles.
Future<void> run(WidgetTester tester, int milliseconds) async {
  for (var i = 0; i < milliseconds; i += 20) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

final scale = find.byWidgetPredicate(
  (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
);

Finder field(String key) => find.byKey(ValueKey(key));

String typed(WidgetTester tester, String key) =>
    tester.widget<TextField>(field(key)).controller!.text;

Future<void> answer(WidgetTester tester, HeartField field, num value) =>
    field.options == null
    ? tester.enterText(find.byKey(ValueKey(field.key)), '$value')
    : tapText(tester, field.options![value]!);

void main() {
  // The stand-in font of the tests is far wider than the app's own.
  setUpAll(() async {
    for (final (family, files) in [
      ('Bricolage Text', ['Text-Regular', 'Text-SemiBold']),
      ('Bricolage Display', ['Display-Light', 'Display-SemiBold']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(rootBundle.load('assets/fonts/Bricolage$file.ttf'));
      }
      await loader.load();
    }
  });

  // The heart never stops moving, so nothing would ever settle.
  setUp(() {
    TestWidgetsFlutterBinding
        .instance
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
    Get.reset();
  });

  testWidgets('asks all 13 questions, sends them and shows the result', (
    tester,
  ) async {
    late Map<String, dynamic> sent;
    await openForm(tester, (request) async {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return ok(request);
    });
    for (final (index, field) in heartFields.indexed) {
      expect(find.text('${index + 1} of 13'), findsOneWidget);
      expect(find.text(field.question), findsOneWidget);
      await answer(tester, field, highRiskSample[field.key]!);
      await tapText(tester, 'Next');
    }
    await tapText(tester, 'Get my estimate');

    expect(sent, highRiskSample);
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
  });

  for (final bad in ['', '54.5', '4x', '999', '0x2D', '-45']) {
    testWidgets('age "$bad" is blocked', (tester) async {
      await openForm(tester, ok);
      await tester.enterText(field('age'), bad);
      await tapText(tester, 'Next');
      expect(find.text('1 of 13'), findsOneWidget);
      expect(find.textContaining(RegExp('^Enter a')), findsOneWidget);

      await tester.enterText(field('age'), '54');
      await tester.pump();
      expect(find.textContaining(RegExp('^Enter a')), findsNothing);
    });
  }

  testWidgets('a choice is needed, can be changed and is announced', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openForm(tester, ok);
    await tester.enterText(field('age'), '54');
    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    expect(find.text('Choose an option'), findsOneWidget);
    expect(find.text('2 of 13'), findsOneWidget);

    for (final (tapped, other) in [('Male', 'Female'), ('Female', 'Male')]) {
      await tapText(tester, tapped);
      expect(find.text('Choose an option'), findsNothing);
      for (final (text, isChecked) in [(tapped, true), (other, false)]) {
        expect(
          tester.getSemantics(find.text(text)),
          isSemantics(isChecked: isChecked, isInMutuallyExclusiveGroup: true),
        );
      }
    }
    semantics.dispose();
  });

  testWidgets('dragging the scale sets a number in range', (tester) async {
    await openForm(tester, ok);
    expect(typed(tester, 'age'), '');
    await tester.drag(scale, const Offset(-110, 0));
    await tester.pumpAndSettle();
    final first = int.parse(typed(tester, 'age'));
    expect(first, inInclusiveRange(60, 75));

    await tester.fling(scale, const Offset(-300, 0), 5000);
    await tester.pumpAndSettle();
    expect(int.parse(typed(tester, 'age')), greaterThan(first));
    for (var i = 0; i < 8; i++) {
      await tester.drag(scale, const Offset(320, 0));
      await tester.pumpAndSettle();
    }
    expect(typed(tester, 'age'), '18');

    // A typed number moves the scale, which must not change the number.
    await tester.enterText(field('age'), '73');
    await tester.pumpAndSettle();
    expect(typed(tester, 'age'), '73');
    await tapText(tester, 'Next');
    expect(find.text('2 of 13'), findsOneWidget);
  });

  testWidgets('the scale of a decimal moves in tenths', (tester) async {
    await openForm(tester, ok, example: lowRiskSample);
    await tapText(tester, 'ST depression');
    await tester.timedDrag(
      scale,
      const Offset(-60, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(double.parse(typed(tester, 'oldpeak')), inInclusiveRange(0.6, 1.2));
  });

  testWidgets('back goes to the question before, then out', (tester) async {
    await openForm(tester, ok);
    await tester.enterText(field('age'), '54');
    await tapText(tester, 'Next');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('1 of 13'), findsOneWidget);
    expect(typed(tester, 'age'), '54');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
  });

  testWidgets('an answer can be edited from the list', (tester) async {
    await openForm(tester, ok, example: lowRiskSample);
    await tapText(tester, 'Age');
    await tester.enterText(field('age'), '61');
    await tapText(tester, 'Save');
    expect(find.text('61 years'), findsOneWidget);

    // Going back without saving keeps the old answer, even after clearing it.
    await tapText(tester, 'Age');
    await tester.enterText(field('age'), '');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('61 years'), findsOneWidget);

    await tapText(tester, 'Sex');
    await tapText(tester, 'Male');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Female'), findsOneWidget);
  });

  testWidgets('taps while loading do not send a second request', (
    tester,
  ) async {
    var requests = 0;
    final pending = Completer<http.Response>();
    await openForm(tester, (_) {
      requests++;
      return pending.future;
    }, example: lowRiskSample);
    // Two taps in one frame.
    await tester.tap(find.text('Get my estimate'));
    await tester.tap(find.text('Get my estimate'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(EmberButton), warnIfMissed: false);
    await tester.pump();
    expect(requests, 1);

    pending.complete(http.Response(jsonEncode(reply()), 200));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsOneWidget);
  });

  final failures = <String, Future<http.Response> Function(http.Request)>{
    'Could not reach': (_) => throw const SocketException('refused'),
    'took too long': (_) => Completer<http.Response>().future,
    'error 500': (_) async => http.Response('boom', 500),
    'rejected one': (_) async => http.Response('{}', 422),
    'unexpected reply': (_) async => http.Response('{"a": 1}', 200),
  };
  failures.forEach((message, handler) {
    testWidgets('shows "$message" with a retry', (tester) async {
      var works = false;
      await openForm(
        tester,
        (request) => works ? ok(request) : handler(request),
        example: lowRiskSample,
      );
      await tester.tap(find.text('Get my estimate'));
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsOneWidget);
      expect(find.text('Get my estimate'), findsOneWidget);

      works = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);
    });
  });

  for (final leaves in [true, false]) {
    testWidgets(
      leaves
          ? 'leaving drops a pending result'
          : 'editing an answer drops a pending result',
      (tester) async {
        final pending = Completer<http.Response>();
        await openForm(tester, (_) => pending.future, example: lowRiskSample);
        await tester.tap(find.text('Get my estimate'));
        await tester.pump();
        if (leaves) {
          Get.back<void>();
        } else {
          await tester.tap(find.text('Age'));
        }
        await tester.pump(const Duration(milliseconds: 100));
        pending.complete(http.Response(jsonEncode(reply()), 200));
        await tester.pumpAndSettle();
        expect(find.byType(ResultScreen), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );
  }

  testWidgets('typing works with the keyboard open on a small phone', (
    tester,
  ) async {
    await openForm(tester, ok, size: const Size(320, 568), textScale: 2);
    await tester.tap(field('age'));
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 253);
    await tester.pumpAndSettle();
    await tester.enterText(field('age'), '61');
    await tester.pumpAndSettle();
    expect(field('age').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(find.text('2 of 13'), findsOneWidget);
  });

  testWidgets('an example leads to a result and back', (tester) async {
    setScreen(tester, const Size(360, 640));
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tapText(tester, 'Try an example');
    await tapText(tester, 'High-risk example');
    expect(find.text('68 years'), findsOneWidget);

    Get.to<void>(
      () => ResultScreen(
        result: PredictionResult.fromJson(reply()),
        input: highRiskSample,
      ),
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'What you entered');
    expect(find.text('Reversible defect'), findsOneWidget);
    await tapText(tester, 'Change my answers');
    expect(find.text('Does this look right?'), findsOneWidget);

    Get.to<void>(
      () => ResultScreen(result: PredictionResult.fromJson(reply())),
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Start over');
    expect(find.text('Begin'), findsOneWidget);
  });

  for (final button in ['Save', 'Back', 'typing']) {
    testWidgets('a gliding scale gives way to $button', (tester) async {
      await openForm(tester, ok, example: lowRiskSample);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      await tester.tap(find.text('Cholesterol'));
      await run(tester, 600);
      await tester.fling(scale, const Offset(-100, 0), 3000);
      await run(tester, 60);
      final shown = typed(tester, 'chol');
      expect(shown, isNot('200'));
      if (button == 'typing') {
        await tester.enterText(field('chol'), '250');
        await run(tester, 2000);
        expect(typed(tester, 'chol'), '250');
        return;
      }
      await tester.tap(
        button == 'Save' ? find.text('Save') : find.byTooltip('Back'),
      );
      await run(tester, 2000);
      expect(
        find.text('${button == 'Save' ? shown : 200} mg/dl'),
        findsOneWidget,
      );
    });
  }

  testWidgets('a mouse wheel moves the number with the scale', (tester) async {
    await openForm(tester, ok, example: lowRiskSample);
    await tapText(tester, 'Cholesterol');
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(scale),
        scrollDelta: const Offset(330, 0),
      ),
    );
    await tester.pumpAndSettle();
    expect(typed(tester, 'chol'), '230');
  });

  testWidgets('screen readers hear sensible steps of the scale', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openForm(tester, ok, example: {...lowRiskSample, 'age': 100});
    for (final (label, up, down) in [
      ('ST depression', '0.6 mm', '0.4 mm'),
      ('Age', '100 years', '99 years'),
    ]) {
      await tapText(tester, label);
      expect(
        tester.getSemantics(find.bySemanticsLabel('$label, scale')),
        isSemantics(isSlider: true, increasedValue: up, decreasedValue: down),
      );
      await tapText(tester, 'Save');
    }
    semantics.dispose();
  });

  testWidgets('a double tap on Save does not send the answers', (tester) async {
    var requests = 0;
    await openForm(tester, (request) {
      requests++;
      return ok(request);
    }, example: lowRiskSample);
    await tapText(tester, 'Age');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(EmberButton));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(EmberButton));
    await tester.pumpAndSettle();
    expect(find.text('Does this look right?'), findsOneWidget);
    expect(requests, 0);
  });

  testWidgets('back from an example leaves the questions', (tester) async {
    await openForm(tester, ok, example: lowRiskSample);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
  });

  testWidgets('errors are in view on a small phone at 2x text', (tester) async {
    await openForm(tester, ok, size: const Size(320, 568), textScale: 2);
    for (final field in heartFields) {
      await tapText(tester, 'Next');
      expect(find.byIcon(Icons.error_outline).hitTestable(), findsOneWidget);
      await answer(tester, field, lowRiskSample[field.key]!);
      await tapText(tester, 'Next');
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Does this look right?'), findsOneWidget);
  });

  testWidgets('just under one half is not shown as 50%', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        home: ResultScreen(
          result: PredictionResult.fromJson({
            ...reply(logistic: 0, ann: 0),
            'logistic_probability': 0.497,
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('under 50%'), findsOneWidget);
  });

  testWidgets('the heart moves unless motion is reduced', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: EmberHeart()));
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    // What iOS reports.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
  });

  test('server address mistakes are handled', () async {
    late Uri called;
    final client = MockClient((request) async {
      called = request.url;
      return http.Response(jsonEncode(reply()), 200);
    });
    await ApiService(client: client, baseUrl: 'http://a:8000/').predict({});
    expect('$called', 'http://a:8000/predict');
    for (final bad in ['localhost:8000', '192.168.1.5:8000']) {
      await expectLater(
        ApiService(client: client, baseUrl: bad).predict({}),
        throwsA(isA<ApiException>()),
      );
    }
  });

  test('numbers are parsed strictly', () {
    final oldpeak = heartFields.firstWhere((f) => f.key == 'oldpeak');
    expect(oldpeak.parse('1,5'), 1.5);
    expect(oldpeak.parse(' 2 '), 2.0);
    for (final bad in ['NaN', 'Infinity', '-1', '11', '1e3', '.']) {
      expect(oldpeak.parse(bad), isNull, reason: bad);
    }
  });

  testWidgets('says when the models disagree', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: ResultScreen(result: PredictionResult.fromJson(reply(ann: 0))),
      ),
    );
    expect(find.text('Inconclusive'), findsOneWidget);
    expect(find.text('Neural network'), findsOneWidget);
    expect(find.textContaining('under 1%'), findsOneWidget);
    expect(find.textContaining('not a medical diagnosis'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(915, 412), 1.0),
    (const Size(915, 412), 2.0),
    (const Size(1280, 800), 1.0),
  ]) {
    testWidgets('fits $size at ${scale}x text', (tester) async {
      setScreen(tester, size, textScale: scale);
      await tester.pumpWidget(const MyApp());
      await tester.ensureVisible(find.text('Begin'));
      await tester.pump();
      await tester.tap(find.text('Begin'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(InputScreen), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: ResultScreen(result: PredictionResult.fromJson(reply())),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

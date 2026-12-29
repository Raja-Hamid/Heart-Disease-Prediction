import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:heart_disease_predicion_app/main.dart';
import 'package:heart_disease_predicion_app/models/heart_field.dart';
import 'package:heart_disease_predicion_app/models/prediction_result.dart';
import 'package:heart_disease_predicion_app/screens/input_screen.dart';
import 'package:heart_disease_predicion_app/screens/result_screen.dart';
import 'package:heart_disease_predicion_app/services/api_service.dart';
import 'package:heart_disease_predicion_app/theme.dart';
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

Future<void> openForm(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler, {
  Size size = const Size(360, 640),
}) async {
  setScreen(tester, size);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: appTheme,
      home: InputScreen(apiService: ApiService(client: MockClient(handler))),
    ),
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
}

Future<void> typeAge(WidgetTester tester, String text) async {
  await tester.enterText(field('age'), text);
  // Let the field finish scrolling its cursor into view.
  await tester.pumpAndSettle();
}

Finder field(String key) => find.byKey(ValueKey(key));

void main() {
  tearDown(Get.reset);

  testWidgets('sends all 13 values and shows the result', (tester) async {
    late Map<String, dynamic> sent;
    await openForm(tester, (request) async {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(jsonEncode(reply()), 200);
    });
    await tapText(tester, 'High-risk example');
    await tester.pumpAndSettle();
    await tapText(tester, 'Get my estimate');
    await tester.pumpAndSettle();

    expect(sent, highRiskSample);
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.textContaining('80%'), findsOneWidget);
  });

  for (final bad in ['', '54.5', '4x', '999', '0x2D', '-45']) {
    testWidgets('age "$bad" is blocked and scrolled into view', (tester) async {
      var requests = 0;
      await openForm(tester, (_) async {
        requests++;
        return http.Response(jsonEncode(reply()), 200);
      });
      await tapText(tester, 'Low-risk example');
      await tester.pumpAndSettle();
      await typeAge(tester, bad);
      await tapText(tester, 'Get my estimate');
      await tester.pumpAndSettle();

      expect(requests, 0);
      expect(find.byType(ResultScreen), findsNothing);
      expect(find.text('Check the highlighted fields.'), findsOneWidget);
      expect(field('age').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('an empty choice is blocked', (tester) async {
    var requests = 0;
    await openForm(tester, (_) async {
      requests++;
      return http.Response(jsonEncode(reply()), 200);
    });
    await tapText(tester, 'Get my estimate');
    await tester.pumpAndSettle();
    expect(requests, 0);
    expect(find.text('Choose an option'), findsNWidgets(8));
  });

  testWidgets('loading a sample clears errors and can be undone', (
    tester,
  ) async {
    await openForm(tester, (_) async => http.Response('', 500));
    await typeAge(tester, '61');
    await tapText(tester, 'Get my estimate');
    await tester.pumpAndSettle();
    expect(find.text('Choose an option'), findsWidgets);

    await tapText(tester, 'Low-risk example');
    await tester.pumpAndSettle();
    expect(find.text('Choose an option'), findsNothing);
    expect(find.text('Enter a value'), findsNothing);
    expect(find.text('Check the highlighted fields.'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(field('age')).controller!.text, '61');
  });

  testWidgets('taps while loading do not send a second request', (
    tester,
  ) async {
    var requests = 0;
    final pending = Completer<http.Response>();
    await openForm(tester, (_) {
      requests++;
      return pending.future;
    });
    await tapText(tester, 'Low-risk example');
    await tester.pumpAndSettle();
    await tapText(tester, 'Get my estimate');
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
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
      await openForm(tester, handler);
      await tapText(tester, 'Low-risk example');
      await tester.pumpAndSettle();
      await tapText(tester, 'Get my estimate');
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();

      expect(find.textContaining(message), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Get my estimate'), findsOneWidget);
    });
  });

  testWidgets('Predict can be tapped while a message is showing', (
    tester,
  ) async {
    await openForm(
      tester,
      (_) async => http.Response(jsonEncode(reply()), 200),
    );
    await tapText(tester, 'Low-risk example');
    await tester.pumpAndSettle();
    await tapText(tester, 'High-risk example');
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await tester.tap(find.text('Get my estimate'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsOneWidget);
  });

  testWidgets('two taps in one frame send one request', (tester) async {
    var requests = 0;
    final pending = Completer<http.Response>();
    await openForm(tester, (_) {
      requests++;
      return pending.future;
    });
    await tapText(tester, 'Low-risk example');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get my estimate'));
    await tester.tap(find.text('Get my estimate'));
    pending.complete(http.Response(jsonEncode(reply()), 200));
    await tester.pumpAndSettle();
    expect(requests, 1);
  });

  testWidgets('going back drops messages and pending results', (tester) async {
    setScreen(tester, const Size(360, 640));
    final pending = Completer<http.Response>();
    await tester.pumpWidget(
      GetMaterialApp(theme: appTheme, home: const Text('previous')),
    );
    Get.to<void>(
      () => InputScreen(
        apiService: ApiService(client: MockClient((_) => pending.future)),
      ),
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Low-risk example');
    await tester.pumpAndSettle();
    await tapText(tester, 'High-risk example');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get my estimate'));
    await tester.pump();
    Get.back<void>();
    await tester.pump(const Duration(milliseconds: 100));
    pending.complete(http.Response(jsonEncode(reply()), 200));
    await tester.pumpAndSettle();
    expect(find.text('previous'), findsOneWidget);
    expect(find.byType(ResultScreen), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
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

  for (final (key, label) in [
    ('trestbps', 'Resting blood pressure'),
    ('chol', 'Cholesterol'),
  ]) {
    testWidgets('an error scrolls to "$label" at 2x text', (tester) async {
      await openForm(tester, (_) async => http.Response('', 500));
      setScreen(tester, const Size(360, 640), textScale: 2);
      await tester.pump();
      await tapText(tester, 'Low-risk example');
      await tester.pumpAndSettle();
      await tester.enterText(field(key), '');
      await tester.pumpAndSettle();
      await tapText(tester, 'Get my estimate');
      await tester.pumpAndSettle();
      expect(find.text(label).hitTestable(), findsOneWidget);
    });
  }

  testWidgets('typing keeps its place when the keyboard opens and closes', (
    tester,
  ) async {
    await openForm(tester, (_) async => http.Response('', 500));
    await tester.ensureVisible(field('age'));
    await tester.pumpAndSettle();
    await tester.tap(field('age'));
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 270);
    await tester.pumpAndSettle();
    await tester.enterText(field('age'), '999');
    await tester.pumpAndSettle();
    expect(field('age').hitTestable(), findsOneWidget);
    final input = find.descendant(
      of: field('age'),
      matching: find.byType(EditableText),
    );
    bool hasFocus() =>
        tester.widget<EditableText>(input).focusNode.hasPrimaryFocus;
    expect(hasFocus(), isTrue);

    // Choosing an option closes the keyboard and checks the number.
    await tapText(tester, 'Male');
    await tester.pumpAndSettle();
    expect(hasFocus(), isFalse);
    expect(find.text('Enter a whole number from 18 to 100'), findsOneWidget);
  });

  testWidgets('counts only valid answers as entered', (tester) async {
    await openForm(tester, (_) async => http.Response('', 500));
    expect(find.text('0 of 13 results entered'), findsOneWidget);
    await typeAge(tester, '61');
    await tapText(tester, 'Female');
    await tester.pumpAndSettle();
    expect(find.text('2 of 13 results entered'), findsOneWidget);
    await typeAge(tester, '999');
    expect(find.text('1 of 13 results entered'), findsOneWidget);
    await tapText(tester, 'Low-risk example');
    await tester.pumpAndSettle();
    expect(find.text('All 13 results entered'), findsOneWidget);
  });

  testWidgets('a choice can be changed and is announced', (tester) async {
    final semantics = tester.ensureSemantics();
    await openForm(tester, (_) async => http.Response('', 500));
    for (final (tapped, other) in [('Male', 'Female'), ('Female', 'Male')]) {
      await tapText(tester, tapped);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text(tapped)),
        isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
      );
      expect(
        tester.getSemantics(find.text(other)),
        isSemantics(isChecked: false, isInMutuallyExclusiveGroup: true),
      );
    }
    expect(find.bySemanticsLabel('Sex'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the result lists the answers and leads back', (tester) async {
    setScreen(tester, const Size(360, 640));
    await tester.pumpWidget(
      GetMaterialApp(theme: appTheme, home: const Text('first')),
    );
    Get.to<void>(
      () => InputScreen(
        apiService: ApiService(
          client: MockClient(
            (_) async => http.Response(jsonEncode(reply()), 200),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'High-risk example');
    await tester.pumpAndSettle();
    await tapText(tester, 'Get my estimate');
    await tester.pumpAndSettle();
    await tapText(tester, 'What you entered');
    await tester.pumpAndSettle();
    expect(find.text('68 years'), findsOneWidget);
    expect(find.text('Reversible defect'), findsOneWidget);

    await tapText(tester, 'Change my answers');
    await tester.pumpAndSettle();
    expect(find.text('All 13 results entered'), findsOneWidget);
    await tapText(tester, 'Get my estimate');
    await tester.pumpAndSettle();
    await tapText(tester, 'Start over');
    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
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
      await tester.ensureVisible(find.text('Enter test results'));
      await tester.pump();
      await tester.tap(find.text('Enter test results'));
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

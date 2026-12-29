import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/heart_field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/choice_field.dart';
import '../widgets/ecg.dart';
import '../widgets/page_scaffold.dart';
import 'result_screen.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key, this.apiService});

  /// Replaced in tests.
  final ApiService? apiService;

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  final _formKey = GlobalKey<FormState>();

  // This screen's own messenger, so its messages disappear with it.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final ApiService _api = widget.apiService ?? ApiService();

  final Map<String, TextEditingController> _numbers = {
    for (final field in heartFields)
      if (field.options == null) field.key: TextEditingController(),
  };
  final Map<String, int?> _choices = {};
  bool _isLoading = false;

  /// The label and the input of each field, for scrolling to it.
  final _questions = {for (final field in heartFields) field.key: GlobalKey()};

  @override
  void dispose() {
    for (final controller in _numbers.values) {
      controller.dispose();
    }
    _api.close();
    super.dispose();
  }

  void _loadSample(Map<String, num> sample) {
    final oldNumbers = _numbers.map((key, c) => MapEntry(key, c.text));
    final oldChoices = Map.of(_choices);
    final hadValues =
        oldNumbers.values.any((text) => text.isNotEmpty) ||
        oldChoices.values.any((code) => code != null);

    _fill(
      sample.map((key, value) => MapEntry(key, '$value')),
      sample.map((key, value) => MapEntry(key, value.toInt())),
    );
    // Clears old errors once the fields have rebuilt with the new values.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _formKey.currentState?.validate(),
    );

    _messengerKey.currentState?.hideCurrentSnackBar();
    if (hadValues) {
      _showMessage(
        'Your values were replaced with the example.',
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (mounted) _fill(oldNumbers, oldChoices);
          },
        ),
      );
    }
  }

  void _fill(Map<String, String> numbers, Map<String, int?> choices) {
    setState(() {
      for (final field in heartFields) {
        if (field.options == null) {
          _numbers[field.key]!.text = numbers[field.key] ?? '';
        } else {
          _choices[field.key] = choices[field.key];
        }
      }
    });
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          persist: false,
          duration: const Duration(seconds: 6),
        ),
      );
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      final first = heartFields.firstWhere((field) => !_isAnswered(field));
      Scrollable.ensureVisible(
        _questions[first.key]!.currentContext!,
        duration: const Duration(milliseconds: 300),
      );
      _showMessage('Check the highlighted fields.');
      return;
    }

    final input = <String, num>{
      for (final field in heartFields)
        field.key: field.options == null
            ? field.parse(_numbers[field.key]!.text)!
            : _choices[field.key]!,
    };

    _messengerKey.currentState?.hideCurrentSnackBar();
    setState(() => _isLoading = true);
    try {
      final result = await _api.predict(input);
      // Not current means the user has gone back while waiting.
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      Get.to<void>(() => ResultScreen(result: result, input: input));
    } on ApiException catch (e) {
      if (!mounted) return;
      _showMessage(
        e.message,
        action: SnackBarAction(
          label: 'Retry',
          onPressed: () {
            if (mounted) _submit();
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Leaves the focus alone when someone moves through the form with Tab.
  void _closeKeyboard() {
    final focus = FocusManager.instance.primaryFocus;
    final isTyping =
        focus?.context?.findAncestorWidgetOfExactType<EditableText>() != null;
    if (isTyping) focus!.unfocus();
  }

  bool _isAnswered(HeartField field) => field.options == null
      ? field.parse(_numbers[field.key]!.text) != null
      : _choices[field.key] != null;

  Widget _buildField(HeartField field) {
    if (field.options != null) {
      return ChoiceField(
        key: ValueKey(field.key),
        field: field,
        value: _choices[field.key],
        enabled: !_isLoading,
        onChanged: (code) {
          _closeKeyboard();
          setState(() => _choices[field.key] = code);
        },
      );
    }

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldLabel(field),
          const SizedBox(height: 10),
          TextFormField(
            key: ValueKey(field.key),
            controller: _numbers[field.key],
            enabled: !_isLoading,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            keyboardType: TextInputType.numberWithOptions(
              decimal: field.isDecimal,
            ),
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUnfocus,
            decoration: InputDecoration(
              suffixText: field.unit,
              helperText: 'From ${field.min} to ${field.max} ${field.unit}',
            ),
            validator: field.validate,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _messengerKey,
      child: PageScaffold(
        title: 'Your test results',
        header: ListenableBuilder(
          listenable: Listenable.merge(_numbers.values),
          builder: (_, _) =>
              EcgProgress(answered: heartFields.map(_isAnswered).toList()),
        ),
        bottomBar: FilledButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox.square(
                  dimension: 26,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    semanticsLabel: 'Getting your estimate',
                  ),
                )
              : const Text('Get my estimate'),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'No results to hand? Fill in an example instead.',
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _isLoading
                        ? null
                        : () => _loadSample(lowRiskSample),
                    child: const Text('Low-risk example'),
                  ),
                  OutlinedButton(
                    onPressed: _isLoading
                        ? null
                        : () => _loadSample(highRiskSample),
                    child: const Text('High-risk example'),
                  ),
                ],
              ),
              for (final section in heartSections) ...[
                const SizedBox(height: 44),
                Semantics(
                  header: true,
                  child: Text(section.title, style: AppText.section),
                ),
                const SizedBox(height: 2),
                Text(section.source, style: AppText.note),
                for (final field in section.fields)
                  Padding(
                    key: _questions[field.key],
                    padding: const EdgeInsets.only(top: 26),
                    child: _buildField(field),
                  ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

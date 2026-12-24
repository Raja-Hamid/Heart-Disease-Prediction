import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/heart_field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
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
        'Your values were replaced with the sample.',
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

    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      double top(FormFieldState<Object?> field) =>
          (field.context.findRenderObject()! as RenderBox)
              .localToGlobal(Offset.zero)
              .dy;
      final first = invalid.reduce((a, b) => top(a) <= top(b) ? a : b);
      Scrollable.ensureVisible(
        first.context,
        alignment: 0.1,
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
      Get.to<void>(() => ResultScreen(result: result));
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

  Widget _buildField(HeartField field) {
    final options = field.options;
    if (options == null) {
      return TextFormField(
        key: ValueKey(field.key),
        controller: _numbers[field.key],
        enabled: !_isLoading,
        style: const TextStyle(color: Colors.white, fontSize: 18),
        keyboardType: TextInputType.numberWithOptions(decimal: field.isDecimal),
        textInputAction: TextInputAction.next,
        autovalidateMode: AutovalidateMode.onUnfocus,
        decoration: InputDecoration(
          labelText: field.label,
          helperText: '${field.min} to ${field.max} ${field.unit}',
        ),
        validator: field.validate,
      );
    }

    return DropdownButtonFormField<int>(
      key: ValueKey(field.key),
      initialValue: _choices[field.key],
      isExpanded: true,
      itemHeight: null,
      isDense: false,
      dropdownColor: AppColors.navyLight,
      iconEnabledColor: Colors.white70,
      style: const TextStyle(color: Colors.white, fontSize: 18),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: field.label,
        helperText: field.hint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      items: [
        for (final MapEntry(key: code, value: text) in options.entries)
          DropdownMenuItem(value: code, child: Text(text)),
      ],
      onChanged: _isLoading
          ? null
          : (code) => setState(() => _choices[field.key] = code),
      validator: (code) => code == null ? 'Choose an option' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _messengerKey,
      child: GradientScaffold(
        title: 'New Prediction',
        bottomBar: FilledButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox.square(
                  dimension: 26,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    semanticsLabel: 'Getting your prediction',
                  ),
                )
              : const Text('Predict'),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter Your Details',
                style: TextStyle(
                  fontSize: 28,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'Just trying it out? Load an example:',
                style: TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _isLoading
                        ? null
                        : () => _loadSample(lowRiskSample),
                    child: const Text('Low-risk sample'),
                  ),
                  OutlinedButton(
                    onPressed: _isLoading
                        ? null
                        : () => _loadSample(highRiskSample),
                    child: const Text('High-risk sample'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final field in heartFields)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: _buildField(field),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

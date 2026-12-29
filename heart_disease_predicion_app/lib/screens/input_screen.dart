import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';

import '../models/heart_field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/ember_heart.dart';
import '../widgets/ember_page.dart';
import '../widgets/number_dial.dart';
import '../widgets/option_cards.dart';
import 'result_screen.dart';

/// Asks the 13 questions one at a time and ends with a list of the answers.
class InputScreen extends StatefulWidget {
  const InputScreen({super.key, this.apiService, this.example});

  /// Replaced in tests.
  final ApiService? apiService;

  /// Answers to start with. The list of answers is then shown first.
  final Map<String, num>? example;

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  static final _review = heartFields.length;
  static const _slide = Duration(milliseconds: 320);

  // This screen's own messenger, so its messages disappear with it.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final ApiService _api = widget.apiService ?? ApiService();

  late final Map<String, TextEditingController> _numbers = {
    for (final field in heartFields)
      if (field.options == null)
        field.key: TextEditingController(
          text: widget.example?[field.key]?.toString(),
        )..addListener(_onTyped),
  };
  late final Map<String, int> _choices = {
    if (widget.example case final example?)
      for (final field in heartFields)
        if (field.options != null) field.key: example[field.key]!.toInt(),
  };

  /// The question on screen, or [_review] for the list of answers.
  late int _step = widget.example == null ? 0 : _review;
  bool _forwards = true;

  /// Whether the question was opened from the list, to go back there after.
  bool _isEditing = false;
  num? _unedited;
  String? _error;

  /// Runs while one step makes way for the next. The button then ignores taps,
  /// so that a double tap does not also press the button of the next step.
  Timer? _changing;
  final _leaving = ValueNotifier(0);

  /// The request being waited for. Leaving the list abandons it.
  Object? _request;
  bool get _isLoading => _request != null;

  @override
  void dispose() {
    _changing?.cancel();
    _leaving.dispose();
    for (final controller in _numbers.values) {
      controller.dispose();
    }
    _api.close();
    super.dispose();
  }

  void _onTyped() => setState(() => _error = null);

  num? _answer(HeartField field) => field.options == null
      ? field.parse(_numbers[field.key]!.text)
      : _choices[field.key];

  void _goTo(int step, {bool editing = false}) {
    FocusScope.of(context).unfocus();
    _leaving.value++;
    _changing?.cancel();
    _changing = Timer(_slide, () {});
    _messengerKey.currentState?.hideCurrentSnackBar();
    setState(() {
      _forwards = step > _step;
      _step = step;
      _isEditing = editing;
      _unedited = editing ? _answer(heartFields[step]) : null;
      _error = null;
      _request = null;
    });
    // A screen reader would not notice that the question has changed.
    SemanticsService.sendAnnouncement(
      View.of(context),
      step == _review
          ? 'Your answers. Does this look right?'
          : '${step + 1} of $_review. ${heartFields[step].question}',
      Directionality.of(context),
    );
  }

  void _next() {
    final field = heartFields[_step];
    final error = field.options == null
        ? field.validate(_numbers[field.key]!.text)
        : _choices[field.key] == null
        ? 'Choose an option'
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _goTo(_isEditing ? _review : _step + 1);
  }

  /// Whether going back leaves this screen. An example starts at the list.
  bool get _isFirst =>
      !_isEditing && _step == (widget.example == null ? 0 : _review);

  void _back() {
    if (_isEditing) {
      // Going back without saving restores the answer.
      _leaving.value++;
      final field = heartFields[_step];
      if (field.options == null) {
        _numbers[field.key]!.text = '$_unedited';
      } else {
        _choices[field.key] = _unedited!.toInt();
      }
      _goTo(_review);
    } else if (_step > 0 && !_isFirst) {
      _goTo(_step - 1);
    } else {
      Get.back<void>();
    }
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    final input = {for (final f in heartFields) f.key: _answer(f)!};
    final request = Object();

    _messengerKey.currentState?.hideCurrentSnackBar();
    setState(() => _request = request);
    try {
      final result = await _api.predict(input);
      // Not current means the user has gone back while waiting.
      if (!mounted ||
          _request != request ||
          !(ModalRoute.of(context)?.isCurrent ?? false)) {
        return;
      }
      Get.to<void>(() => ResultScreen(result: result, input: input));
    } on ApiException catch (e) {
      if (!mounted || _request != request) return;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(e.message),
          persist: false,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () {
              if (mounted) _submit();
            },
          ),
        ),
      );
    } finally {
      if (mounted && _request == request) setState(() => _request = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReview = _step == _review;
    final answered = heartFields.where((f) => _answer(f) != null).length;
    final still = prefersStillness(context);

    // The heart gives way when there is little room, as with a keyboard open.
    final media = MediaQuery.of(context);
    final room =
        (media.size.height - media.viewInsets.bottom) /
        media.textScaler.scale(1);
    final heartHeight = room < 640
        ? 0.0
        : (110 + (room - 640) * 0.5).clamp(110.0, isReview ? 170.0 : 210.0);

    return PopScope(
      canPop: _isFirst,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: ScaffoldMessenger(
        key: _messengerKey,
        child: EmberPage(
          child: SafeArea(
            child: Column(
              children: [
                _Header(step: _step, onBack: _back),
                AnimatedContainer(
                  duration: Duration(milliseconds: still ? 0 : 250),
                  curve: Curves.easeOut,
                  height: heartHeight,
                  child: EmberHeart(fill: answered / heartFields.length),
                ),
                Expanded(
                  child: _FadedEnd(
                    child: AnimatedSwitcher(
                      // Every question starts at the same height.
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.topCenter,
                        children: [...previous, ?current],
                      ),
                      duration: still ? Duration.zero : _slide,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        final isNew = child.key == ValueKey('step $_step');
                        final side = isNew == _forwards ? 0.18 : -0.18;
                        return FadeTransition(
                          opacity: animation,
                          child: IgnorePointer(
                            ignoring: !isNew,
                            child: SlideTransition(
                              position: Tween(
                                begin: Offset(side, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: SingleChildScrollView(
                        key: ValueKey('step $_step'),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.only(top: 12, bottom: 24),
                        child: PageColumn(
                          child: isReview
                              ? _Review(
                                  answers: {
                                    for (final f in heartFields)
                                      f.key: _answer(f)!,
                                  },
                                  onEdit: (step) => _goTo(step, editing: true),
                                )
                              : _buildQuestion(heartFields[_step]),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_error case final error?)
                  PageColumn(child: _ErrorLine(error)),
                PageColumn(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 16),
                    child: EmberButton(
                      label: isReview
                          ? 'Get my estimate'
                          : _isEditing
                          ? 'Save'
                          : 'Next',
                      isLoading: _isLoading,
                      onPressed: _isLoading
                          ? null
                          : () {
                              if (_changing?.isActive ?? false) return;
                              isReview ? _submit() : _next();
                            },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(HeartField field) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BigTitle(field.question, style: AppText.question),
        if (field.hint case final hint?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(hint, style: AppText.lead),
          ),
        const SizedBox(height: 22),
        if (field.options == null)
          NumberDial(
            field: field,
            controller: _numbers[field.key]!,
            onSubmitted: _next,
            leaving: _leaving,
          )
        else
          OptionCards(
            field: field,
            value: _choices[field.key],
            onChanged: (code) => setState(() {
              _choices[field.key] = code;
              _error = null;
            }),
          ),
      ],
    );
  }
}

/// What is wrong with the answer. Next to the button, so it is always in view.
class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Semantics(
        liveRegion: true,
        child: Row(
          spacing: 8,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error),
            Expanded(
              child: Text(
                text,
                style: AppText.label.copyWith(color: AppColors.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lets the content fade out just above the button.
class _FadedEnd extends StatelessWidget {
  const _FadedEnd({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Colors.white, Colors.white, Colors.transparent],
        stops: [0, 1 - (24 / bounds.height).clamp(0, 0.5), 1],
      ).createShader(bounds),
      child: child,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.step, required this.onBack});

  final int step;
  final VoidCallback onBack;

  String get _section {
    var count = 0;
    for (final section in heartSections) {
      count += section.fields.length;
      if (step < count) return section.title;
    }
    return 'Your answers';
  }

  @override
  Widget build(BuildContext context) {
    final isReview = step == heartFields.length;
    return MediaQuery.withClampedTextScaling(
      // Larger, the longest section would not fit beside the progress.
      maxScaleFactor: 1.2,
      child: PageColumn(
        child: Row(
          children: [
            Transform.translate(
              offset: const Offset(-12, 0),
              child: IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                iconSize: 26,
                color: AppColors.text,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            Expanded(child: Text(_section, style: AppText.label)),
            if (!isReview)
              Text('${step + 1} of ${heartFields.length}', style: AppText.lead),
          ],
        ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.answers, required this.onEdit});

  final Map<String, num> answers;
  final ValueChanged<int> onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BigTitle('Does this look right?', style: AppText.question),
        const SizedBox(height: 8),
        const Text('Tap an answer to change it.', style: AppText.lead),
        const SizedBox(height: 16),
        for (final (index, field) in heartFields.indexed)
          Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onEdit(index),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Row(
                  spacing: 16,
                  children: [
                    Expanded(child: Text(field.label, style: AppText.note)),
                    Expanded(
                      child: Text(
                        field.describe(answers[field.key]!),
                        textAlign: TextAlign.end,
                        style: AppText.label.copyWith(fontSize: 17),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

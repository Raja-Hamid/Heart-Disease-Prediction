import 'package:flutter/material.dart';

import '../models/heart_field.dart';
import '../theme.dart';
import 'ecg.dart';

/// A question with a few answers, all of them visible.
class ChoiceField extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.field,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final HeartField field;
  final int? value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return FormField<int>(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      // The form owns the value, so that a sample can replace it.
      validator: (_) => value == null ? 'Choose an option' : null,
      builder: (state) {
        final options = [
          for (final MapEntry(key: code, value: text) in field.options!.entries)
            _Option(
              text: text,
              detail: field.details[code],
              glyph: field.key == 'slope' ? code : null,
              selected: value == code,
              hasError: state.hasError,
              onTap: enabled
                  ? () {
                      onChanged(code);
                      state.didChange(code);
                    }
                  : null,
            ),
        ];
        // Short answers fit next to each other unless the text is enlarged.
        final sideBySide =
            field.options!.values.every((text) => text.length <= 6) &&
            MediaQuery.textScalerOf(context).scale(16) <= 24;

        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: [field.label, ?field.hint, ?state.errorText].join('. '),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(child: FieldLabel(field)),
              const SizedBox(height: 10),
              if (sideBySide)
                Row(
                  spacing: 8,
                  children: [for (final o in options) Expanded(child: o)],
                )
              else
                Column(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: options,
                ),
              if (state.errorText case final error?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: ExcludeSemantics(
                    child: Text(
                      error,
                      style: Theme.of(context).inputDecorationTheme.errorStyle,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The name of a field with its explanation in plain words.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.field, {super.key});

  final HeartField field;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(field.label, style: AppText.label),
        if (field.hint case final hint?) Text(hint, style: AppText.note),
      ],
    );
  }
}

class _Option extends StatefulWidget {
  const _Option({
    required this.text,
    required this.detail,
    required this.glyph,
    required this.selected,
    required this.hasError,
    required this.onTap,
  });

  final String text;
  final String? detail;
  final int? glyph;
  final bool selected;
  final bool hasError;
  final VoidCallback? onTap;

  @override
  State<_Option> createState() => _OptionState();
}

class _OptionState extends State<_Option> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final _Option(:text, :detail, :glyph, :selected, :hasError, :onTap) =
        widget;
    final color = selected ? Colors.white : AppColors.ink;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: onTap != null,
      child: Material(
        color: selected ? AppColors.ink : AppColors.page,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
            width: _focused ? 3 : 1,
            color: _focused
                ? (selected ? AppColors.gridMajor : AppColors.ink)
                : selected
                ? AppColors.ink
                : hasError
                ? AppColors.higherRisk
                : AppColors.outline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text,
                          style: AppText.label.copyWith(
                            fontSize: 16,
                            color: color,
                          ),
                        ),
                        if (detail case final detail?)
                          Text(
                            detail,
                            style: AppText.note.copyWith(
                              color: selected ? Colors.white : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (glyph case final code?)
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: SlopeGlyph(code: code, color: color),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

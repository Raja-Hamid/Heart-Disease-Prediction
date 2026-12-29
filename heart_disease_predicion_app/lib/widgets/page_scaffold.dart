import 'package:flutter/material.dart';

import '../theme.dart';

/// The page behind the form and the result. The content scrolls whenever it
/// does not fit, so landscape and large system text never hide a button.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    this.header,
    this.bottomBar,
    required this.child,
  });

  static const maxWidth = 600.0;

  final String title;

  /// Full-width strip under the title. Stays in place on tall screens.
  final Widget? header;

  /// Stays on screen below the scrolling content. Snack bars appear above it.
  final Widget? bottomBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Large text and an open keyboard leave no room for a fixed strip.
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final pinHeader =
        MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom >=
        480 * textScale;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      bottomNavigationBar: bottomBar == null
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.page,
                border: Border(top: BorderSide(color: AppColors.gridMajor)),
              ),
              child: SafeArea(
                top: false,
                child: _Column(vertical: 12, child: bottomBar!),
              ),
            ),
      body: Column(
        children: [
          if (pinHeader) ?header,
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                children: [
                  if (!pinHeader) ?header,
                  SafeArea(
                    top: false,
                    child: _Column(vertical: 24, child: child),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Centres the content and keeps its lines readable on wide screens.
class _Column extends StatelessWidget {
  const _Column({required this.vertical, required this.child});

  final double vertical;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: vertical),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: PageScaffold.maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

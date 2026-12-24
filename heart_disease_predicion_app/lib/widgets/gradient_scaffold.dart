import 'package:flutter/material.dart';

import '../theme.dart';

/// The navy page used by every screen. The content scrolls whenever it does
/// not fit, so landscape and large system text never hide a button.
class GradientScaffold extends StatelessWidget {
  const GradientScaffold({
    super.key,
    this.title,
    this.centerContent = false,
    this.bottomBar,
    required this.child,
  });

  final String? title;
  final bool centerContent;

  /// Stays on screen below the scrolling content. Snack bars appear above it.
  final Widget? bottomBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: child,
    );

    return Scaffold(
      appBar: title == null ? null : AppBar(title: Text(title!)),
      bottomNavigationBar: bottomBar == null
          ? null
          : ColoredBox(
              color: AppColors.navyLight,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: bottomBar,
                    ),
                  ),
                ),
              ),
            ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navy, AppColors.navyLight],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Align(
                  alignment: centerContent
                      ? Alignment.center
                      : Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

class DraftingScaffold extends StatelessWidget {
  const DraftingScaffold({
    super.key,
    required this.child,
    this.balanceVerticalInsets = false,
    this.resizeToAvoidBottomInset = true,
    this.backgroundFrame,
  });

  final Widget child;
  final bool balanceVerticalInsets;
  final bool resizeToAvoidBottomInset;
  final CustomPainter? backgroundFrame;

  EdgeInsets _minimumInsets(BuildContext context) {
    if (!balanceVerticalInsets) return EdgeInsets.zero;
    final insets = MediaQuery.paddingOf(context);
    return EdgeInsets.symmetric(vertical: math.max(insets.top, insets.bottom));
  }

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final overlays = sheet.brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlays.copyWith(systemNavigationBarColor: sheet.paper),
      child: Scaffold(
        backgroundColor: sheet.paper,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        body: DraftingPaper(
          child: CustomPaint(
            painter: backgroundFrame,
            child: SafeArea(minimum: _minimumInsets(context), child: child),
          ),
        ),
      ),
    );
  }
}

class DraftingAlertDialog extends StatelessWidget {
  const DraftingAlertDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return TextButtonTheme(
      data: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: sheet.ink,
          textStyle: draftingControlLettering,
        ),
      ),
      child: AlertDialog(
        backgroundColor: sheet.paper,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: sheet.ink, width: 1.6),
        ),
        scrollable: true,
        title: Text(title),
        titleTextStyle: draftingLettering(18, color: sheet.ink),
        content: content,
        contentTextStyle: draftingLettering(15, color: sheet.ink),
        actions: actions,
      ),
    );
  }
}

const consoleButtonSize = Size.square(44);

Widget consoleButton({
  Key? key,
  required String tooltip,
  required VoidCallback? onPressed,
  required Widget icon,
  bool emphasized = false,
}) => Builder(
  builder: (context) {
    final sheet = context.sheet;
    final workshop = sheet == SheetStyle.harborWorkshop;
    final button = IconButton.filled(
      key: key,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: icon,
      style: IconButton.styleFrom(
        minimumSize: Size(0, consoleButtonSize.height),
        maximumSize: Size(double.infinity, consoleButtonSize.height),
        iconSize: 20,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: emphasized ? sheet.paper : sheet.ink,
        backgroundColor: emphasized && !workshop
            ? sheet.ink
            : Colors.transparent,
        disabledForegroundColor: emphasized
            ? sheet.ink
            : sheet.faint.withValues(alpha: .6),
        disabledBackgroundColor: emphasized && !workshop
            ? sheet.ink.withValues(alpha: .14)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: workshop
              ? const BorderRadius.all(Radius.circular(5))
              : BorderRadius.zero,
        ),
      ),
    );
    if (!workshop) return button;

    final brass = emphasized && onPressed != null;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          left: 2,
          top: 2,
          right: 2,
          bottom: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(5)),
              border: Border.all(
                color: brass
                    ? const Color(0xffdcc39b)
                    : const Color(0xff68838b),
              ),
              boxShadow: const [
                BoxShadow(color: Color(0xff0a131c), offset: Offset(0, 2.5)),
              ],
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: brass
                    ? const [
                        Color(0xffffe7bd),
                        Color(0xffdcc39b),
                        Color(0xffaa8765),
                      ]
                    : const [
                        Color(0xff55717a),
                        Color(0xff2a4658),
                        Color(0xff182e3f),
                      ],
                stops: const [0, .15, 1],
              ),
            ),
          ),
        ),
        button,
      ],
    );
  },
);

class ConsoleHeader extends StatelessWidget {
  const ConsoleHeader({
    super.key,
    required this.title,
    this.caption,
    this.onBack,
    this.backLabel = 'Return to title',
    this.action,
  });

  final String title;
  final String? caption;
  final VoidCallback? onBack;
  final String backLabel;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        style: draftingLettering(18, spacing: 2, weight: FontWeight.w600),
      ),
    );
    final subtitle = caption == null
        ? null
        : Text(
            caption!,
            style: draftingLettering(12, color: sheet.faint, spacing: 1.2),
          );
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: sheet.ink, width: 1.2)),
      ),
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.only(bottom: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520 || usesLargeText(context);
          return Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: sheet.ink, width: .9),
                ),
                child: SizedBox.fromSize(
                  size: consoleButtonSize,
                  child: consoleButton(
                    tooltip: context.t(backLabel),
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: compact && subtitle != null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [heading, subtitle],
                      )
                    : heading,
              ),
              if (action case final action?) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * .55,
                  ),
                  child: action,
                ),
              ],
              if (!compact && subtitle != null) ...[
                const SizedBox(width: 8),
                subtitle,
              ],
            ],
          );
        },
      ),
    );
  }
}

class ConsoleTools extends StatelessWidget {
  const ConsoleTools({
    super.key,
    required this.onUndo,
    required this.onRedo,
    required this.onReset,
    this.undoKey,
    this.redoKey,
  });

  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final VoidCallback? onReset;
  final Key? undoKey;
  final Key? redoKey;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: consoleButton(
          key: undoKey,
          tooltip: context.t('Undo'),
          onPressed: onUndo,
          icon: const Icon(Icons.undo),
        ),
      ),
      const DraftingCellDivider(),
      Expanded(
        child: consoleButton(
          key: redoKey,
          tooltip: context.t('Redo'),
          onPressed: onRedo,
          icon: const Icon(Icons.redo),
        ),
      ),
      const DraftingCellDivider(),
      Expanded(
        child: consoleButton(
          tooltip: context.t('Reset room'),
          onPressed: onReset,
          icon: const Icon(Icons.restart_alt),
        ),
      ),
    ],
  );
}

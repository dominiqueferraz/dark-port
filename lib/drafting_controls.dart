import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_rules.dart';

class SolutionStar extends StatelessWidget {
  const SolutionStar({super.key, required this.earned, required this.size});
  final bool earned;
  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    earned ? Icons.star : Icons.star_border,
    size: size,
    color: earned ? context.sheet.stamp : context.sheet.faint,
  );
}

class SheetDoneBadge extends StatelessWidget {
  const SheetDoneBadge({super.key, this.fontSize = 9});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final ink = Color.lerp(sheet.approval, sheet.faint, .55)!;
    final label = context.t('Done');
    return Transform.rotate(
      angle: -.10,
      child: CustomPaint(
        foregroundPainter: SheetRule(sheet, tint: ink),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          child: Text(
            label.toUpperCase(),
            semanticsLabel: label,
            style: draftingLettering(
              fontSize,
              color: ink.withValues(alpha: .90),
              spacing: .7,
            ),
          ),
        ),
      ),
    );
  }
}

/// A painted index tab attached to its panel at the open base.
class SheetSectionLabel extends StatelessWidget {
  const SheetSectionLabel(this.label, {super.key, this.trailing});
  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ink = context.sheet.ink;
    if (context.sheet.usesFiberConsole) {
      return DecoratedBox(
        decoration: const BoxDecoration(
          color: SheetStyle.fiberPanel,
          border: Border(
            left: BorderSide(color: SheetStyle.fiberJacket, width: 3),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: draftingLettering(
                    17,
                    color: ink,
                    spacing: .8,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      );
    }
    final edge = BorderSide(color: ink.withValues(alpha: .52), width: .7);
    const corners = BorderRadius.vertical(top: Radius.circular(5));
    final shoulder = SizedBox(
      height: 1,
      child: CustomPaint(
        painter: SheetRule(context.sheet, tint: ink, bottomOnly: true),
      ),
    );
    return LayoutBuilder(
      builder: (context, bounds) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(width: 5, child: shoulder),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: trailing == null
                  ? bounds.maxWidth - 17
                  : bounds.maxWidth * .60,
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border(left: edge, top: edge, right: edge),
                borderRadius: corners,
              ),
              child: ClipRRect(
                borderRadius: corners,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Opacity(
                        opacity: .65,
                        child: WatercolourArt.tabWash.illustration(
                          fit: BoxFit.fill,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 2,
                        horizontal: 9,
                      ),
                      child: Text(
                        label,
                        style: draftingLettering(
                          19,
                          color: ink,
                          spacing: .3,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: trailing == null
                ? shoulder
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 8, 4),
                        child: trailing,
                      ),
                      shoulder,
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class DraftingScaffold extends StatelessWidget {
  const DraftingScaffold({
    super.key,
    required this.child,
    this.resizeToAvoidBottomInset = true,
    this.backgroundFrame,
  });

  final Widget child;
  final bool resizeToAvoidBottomInset;
  final CustomPainter? backgroundFrame;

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
            child: SafeArea(top: false, bottom: false, child: child),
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
    this.caption,
    this.actions = const [],
    this.tabs,
    this.fixedFrame = false,
    this.scrollKey,
  });

  final String title;
  final String? caption;
  final Widget content;
  final Widget? tabs;
  final bool fixedFrame;
  final Key? scrollKey;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      constraints: fixedFrame
          ? const BoxConstraints.tightFor(width: 390, height: 380)
          : const BoxConstraints(maxWidth: 390),
      backgroundColor: sheet.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(sheet.usesFiberConsole ? 8 : 0),
        side: BorderSide(
          color: sheet.usesFiberConsole
              ? SheetStyle.fiberCopper
              : sheet.fineRule,
        ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (sheet.usesWatercolourPaper)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: .32,
                  child: WatercolourArt.paper.illustration(fit: BoxFit.fill),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (caption != null)
                            Text(
                              caption!,
                              style: draftingLettering(
                                13,
                                color: sheet.faint,
                                spacing: 1,
                              ),
                            ),
                          Text(
                            title,
                            style: draftingLettering(
                              24,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.t('Close'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 19),
                      style: IconButton.styleFrom(
                        foregroundColor: sheet.ink,
                        side: BorderSide(color: sheet.fineRule),
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.padded,
                        shape: const RoundedRectangleBorder(),
                      ),
                    ),
                  ],
                ),
                Divider(color: sheet.grid, height: 12),
                ?tabs,
                Flexible(
                  fit: fixedFrame ? FlexFit.tight : FlexFit.loose,
                  child: SingleChildScrollView(
                    key: scrollKey,
                    padding: const EdgeInsets.only(right: 6, top: 3, bottom: 3),
                    child: DefaultTextStyle(
                      style: draftingLettering(
                        17,
                        color: sheet.ink,
                        spacing: .25,
                      ),
                      child: content,
                    ),
                  ),
                ),
                if (actions.isNotEmpty) ...[
                  Divider(color: sheet.grid, height: 12),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 7,
                    children: actions,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DraftingDialogButton extends StatelessWidget {
  const DraftingDialogButton(
    this.label,
    this.icon,
    this.onPressed, {
    super.key,
    this.primary = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: primary
            ? sheet.ink
            : Color.alphaBlend(sheet.ink.withValues(alpha: .09), sheet.paper),
        foregroundColor: primary ? sheet.paper : sheet.ink,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: draftingControlLettering,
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
            : sheet.usesFiberConsole
            ? SheetStyle.fiberPanel
            : Colors.transparent,
        disabledForegroundColor: emphasized
            ? sheet.ink
            : sheet.faint.withValues(alpha: .6),
        disabledBackgroundColor: emphasized && !workshop
            ? sheet.ink.withValues(alpha: .14)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          side: sheet.usesFiberConsole
              ? BorderSide(color: sheet.fineRule)
              : BorderSide.none,
          borderRadius: workshop || sheet.usesFiberConsole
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
                  color: sheet.usesWatercolourPaper
                      ? sheet.paper.withValues(alpha: .92)
                      : null,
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

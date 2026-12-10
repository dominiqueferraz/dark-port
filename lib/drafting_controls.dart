import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'sheet_icons.dart';
import 'sheet_rules.dart';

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

class SheetCompletionTick extends StatelessWidget {
  const SheetCompletionTick({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: SheetStyle.deliveryInk,
      border: Border.all(color: SheetStyle.mazeIvory, width: 1.2),
    ),
    child: Icon(
      Icons.check,
      size: size * .72,
      color: Colors.white,
      semanticLabel: context.t('Done'),
    ),
  );
}

class SheetSectionLabel extends StatelessWidget {
  const SheetSectionLabel(
    this.label, {
    super.key,
    this.trailing,
    this.inventory = false,
    required this.padding,
    this.labelMark,
  });
  final String label;
  final Widget? labelMark, trailing;
  final bool inventory;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final ink = inventory ? sheet.controlInk : sheet.headingInk;
    return SheetBar(
      child: Padding(
        padding: EdgeInsets.only(left: padding.left, right: padding.right),
        child: LayoutBuilder(
          builder: (context, bounds) => Row(
            // Keep the rule with the label when the status needs a taller tap target.
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: padding.top, bottom: padding.bottom),
                  child: Row(
                    children: [
                      if (inventory && sheet.usesFiberConsole) ...[
                        Icon(Icons.inventory_2_outlined, size: 16, color: ink),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: draftingLettering(
                            inventory ? 16 : 23,
                            color: ink,
                            spacing: inventory ? 1.1 : .2,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (labelMark != null) ...[
                        const SizedBox(width: 4),
                        labelMark!,
                      ],
                    ],
                  ),
                ),
              ),
              if (trailing != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: bounds.maxWidth * .45),
                  child: trailing!,
                ),
            ],
          ),
        ),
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
          ? const BoxConstraints.tightFor(width: 520, height: 380)
          : const BoxConstraints(maxWidth: 390),
      backgroundColor: sheet.paper,
      surfaceTintColor: Colors.transparent,
      shape: sheet.usesFiberConsole
          ? const BeveledRectangleBorder(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(SheetPanelFrame.cornerCut),
                bottomRight: Radius.circular(SheetPanelFrame.cornerCut),
              ),
            )
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(sheet.usesEnamel ? 6 : 0)),
      clipBehavior: Clip.antiAlias,
      child: SheetBackground(
        style: sheet,
        child: CustomPaint(
          painter: SheetPanelFrame(sheet),
          child: Padding(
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
                              color: sheet.isDark ? sheet.headingInk : sheet.controlInk,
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
                const SheetDivider(height: 12),
                ?tabs,
                Flexible(
                  fit: fixedFrame ? FlexFit.tight : FlexFit.loose,
                  child: DefaultTextStyle(
                    style: draftingLettering(
                      17,
                      color: sheet.ink,
                      spacing: .25,
                    ),
                    child: tabs == null
                        ? SingleChildScrollView(
                            key: scrollKey,
                            padding: const EdgeInsets.only(
                              right: 6,
                              top: 3,
                              bottom: 3,
                            ),
                            child: content,
                          )
                        : content,
                  ),
                ),
                if (actions.isNotEmpty) ...[
                  const SheetDivider(height: 12),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 7,
                    children: actions,
                  ),
                ],
              ],
            ),
          ),
        ),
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
  final Widget icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return FilledButton.icon(
      onPressed: onPressed,
      icon: icon,
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: primary
            ? sheet.controlInk
            : Color.alphaBlend(
                sheet.controlInk.withValues(alpha: .08),
                sheet.paper,
              ),
        foregroundColor: primary
            ? sheet.paper
            : sheet.isDark ? sheet.ink : sheet.controlInk,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(sheet.usesFiberConsole ? 3 : 8),
        ),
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
            ? sheet.fiberControlPaper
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
        style: draftingLettering(
          18,
          color: sheet.isDark ? sheet.headingInk : sheet.controlInk,
          spacing: 2,
          weight: FontWeight.w600,
        ),
      ),
    );
    final subtitle = caption == null
        ? null
        : Text(
            caption!,
            style: draftingLettering(12, color: sheet.faint, spacing: 1.2),
          );
    return SheetBar(
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.only(bottom: 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 520 || usesLargeText(context);
            return Row(
              children: [
                SizedBox.fromSize(
                  size: consoleButtonSize,
                  child: consoleButton(
                    tooltip: context.t(backLabel),
                    onPressed: onBack,
                    icon: const SheetIcon(SheetGlyph.back),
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
          icon: const SheetIcon(SheetGlyph.undo),
        ),
      ),
      const DraftingCellDivider(),
      Expanded(
        child: consoleButton(
          key: redoKey,
          tooltip: context.t('Redo'),
          onPressed: onRedo,
          icon: const SheetIcon(SheetGlyph.redo),
        ),
      ),
      const DraftingCellDivider(),
      Expanded(
        child: consoleButton(
          tooltip: context.t('Reset room'),
          onPressed: onReset,
          icon: const SheetIcon(SheetGlyph.reset),
        ),
      ),
    ],
  );
}

/// A reference term and its rule, read together in the same order as displayed.
class HelpEntry extends StatelessWidget {
  const HelpEntry({
    super.key,
    required this.title,
    this.description,
    this.body,
    this.leading,
  }) : assert((description == null) != (body == null));
  final String title;
  final String? description;
  final Widget? body;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 9)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t(title),
                  style: draftingLettering(
                    16,
                    color: context.sheet.controlInk,
                    weight: FontWeight.w700,
                    spacing: .4,
                  ),
                ),
                body ?? Text(context.t(description!)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

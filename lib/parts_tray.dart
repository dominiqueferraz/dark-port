import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'sheet_style.dart';
import 'watercolour_rules.dart';
import 'localization.dart';
import 'machine.dart';

/// Keep the same inventory slots across sheets, including single-part lessons.
class PartsTray extends StatelessWidget {
  const PartsTray({super.key, required this.parts});
  final List<Widget> parts;

  static final labelStyle = draftingLettering(15, spacing: .05);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Size for the whole catalog so changing sheets never resizes a slot.
      final label = TextPainter(
        text: TextSpan(
          text: Part.values.map((part) => context.t(part.label)).join('\n'),
          style: labelStyle,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final widest = label.width;
      label.dispose();
      const gap = 5.0;
      const inset = 4.0;
      final twoColumns = (box.maxWidth - 2 * inset - gap) / 2 >= widest + 12;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: WatercolourBar(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                child: Text(
                  context.t('Tray').toUpperCase(),
                  semanticsLabel: context.t('Tray'),
                  style: draftingLettering(
                    13,
                    color: context.sheet.ink,
                    spacing: 1,
                    weight: FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
          for (var i = 0; i < parts.length; i += twoColumns ? 2 : 1)
            Padding(
              padding: EdgeInsets.only(
                left: inset,
                right: inset,
                bottom: i + (twoColumns ? 2 : 1) < parts.length ? gap : 3,
              ),
              child: Row(
                spacing: gap,
                children: [
                  Expanded(child: parts[i]),
                  if (twoColumns)
                    Expanded(
                      child: i + 1 < parts.length
                          ? parts[i + 1]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

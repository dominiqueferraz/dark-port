import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'drafting_controls.dart';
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
      final twoColumns = (box.maxWidth - gap) / 2 >= widest + 12;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: SheetSectionLabel(context.t('Tray')),
          ),
          for (var i = 0; i < parts.length; i += twoColumns ? 2 : 1)
            Padding(
              padding: EdgeInsets.only(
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

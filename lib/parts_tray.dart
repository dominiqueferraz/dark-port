import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';

/// Keep the same inventory slots across sheets, including single-part lessons.
class PartsTray extends StatelessWidget {
  const PartsTray({super.key, required this.stock, required this.parts});
  final Map<String, int?> stock;
  final List<Widget> parts;
  static const tileHeight = 34.0;
  static const glyphSize = 26.0;
  static final countStyle = draftingLettering(
    13,
    spacing: 0,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static final labelStyle = draftingLettering(15, spacing: .05);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final measure = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      );
      const gap = 2.0;
      const inset = 3.0;
      final halfWidth = (box.maxWidth - 2 * inset - gap) / 2;
      final twoColumns = stock.entries.every((entry) {
        measure.text = TextSpan(
          children: [
            TextSpan(text: context.t(entry.key), style: labelStyle),
            if (entry.value != null)
              TextSpan(text: '×${entry.value}', style: countStyle),
          ],
        );
        measure.layout();
        // Two borders, four points of padding and the two internal gaps.
        return glyphSize + 9 + measure.width.ceil() <= halfWidth;
      });
      measure.dispose();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 2),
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

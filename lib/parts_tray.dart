import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

/// A two-column parts inventory with a stable touch target for each tool.
class PartsTray extends StatelessWidget {
  const PartsTray({
    super.key,
    required this.parts,
    required this.expanded,
    required this.onToggle,
  });
  final List<Widget> parts;
  final bool expanded;
  final VoidCallback onToggle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Divider(height: 1, color: context.sheet.fineRule),
      Semantics(
        expanded: expanded,
        child: InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.t('Tray'),
                    style: draftingLettering(16, weight: FontWeight.w600),
                  ),
                ),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
      if (expanded)
        for (var i = 0; i < parts.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 5,
                children: [
                  Expanded(child: parts[i]),
                  if (i + 1 < parts.length)
                    Expanded(child: parts[i + 1])
                  else if (parts.length > 1)
                    const Spacer(),
                ],
              ),
            ),
          ),
    ],
  );
}

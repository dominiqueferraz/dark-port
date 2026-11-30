import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';

/// A two-column inventory with a stable touch target for every part.
class PartsTray extends StatelessWidget {
  const PartsTray({super.key, required this.parts});
  final List<Widget> parts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Text(
          context.t('Tray'),
          style: draftingLettering(16, weight: FontWeight.w600),
        ),
      ),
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

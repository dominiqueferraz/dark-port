import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'localization.dart';

class SolutionStarsButton extends StatelessWidget {
  const SolutionStarsButton({
    super.key,
    required this.marks,
    required this.onPressed,
  });

  final int marks;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const masks = [1, 2, 4];
    final earned = masks.where((mask) => marks & mask != 0).length;
    return Semantics(
      button: true,
      label: context.t('{earned} of {total} Solution Stars', {
        'earned': earned,
        'total': 3,
      }),
      child: Tooltip(
        excludeFromSemantics: true,
        message: context.t('Solution stars'),
        child: InkWell(
          key: const ValueKey('solution-stars'),
          onTap: onPressed,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mask in masks)
                  SolutionStar(earned: marks & mask != 0, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

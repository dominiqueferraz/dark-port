import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'localization.dart';

class SolutionStarsButton extends StatelessWidget {
  const SolutionStarsButton({
    super.key,
    required this.marks,
    required this.starBits,
    required this.onPressed,
  });

  final int marks;
  final List<int> starBits;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final earned = starBits.where((mask) => marks & mask != 0).length;
    return Semantics(
      button: true,
      label: context.t('{earned} of {total} Solution Stars', {
        'earned': earned,
        'total': starBits.length,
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
                for (final mask in starBits)
                  SolutionStar(earned: marks & mask != 0, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

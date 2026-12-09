import 'package:material_ui/material_ui.dart';

import 'sheet_style.dart';

class StationIllustration extends StatelessWidget {
  const StationIllustration({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/stations/${context.sheet.playerTheme.id}.webp',
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}

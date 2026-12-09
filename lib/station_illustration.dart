import 'package:material_ui/material_ui.dart';

class StationIllustration extends StatelessWidget {
  const StationIllustration({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/stations/fiber-console.webp',
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}

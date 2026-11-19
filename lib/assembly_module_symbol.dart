import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'assembly.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'part_symbols.dart';
import 'sheet_style.dart';

class AssemblyModuleSymbol extends StatelessWidget {
  const AssemblyModuleSymbol({
    super.key,
    required this.module,
    this.selected = false,
    this.power = 0,
  });

  final AssemblyModule module;
  final bool selected;
  final double power;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final symbols = context.symbols;
    if (symbols == PartSymbols.brass) {
      return BrassModuleSymbol(module: module, selected: selected);
    }
    final label = FittedBox(
      fit: symbols is HarborWorkshopSymbols ? BoxFit.scaleDown : BoxFit.contain,
      child: Text(context.t(module.symbol), style: draftingLettering(11)),
    );
    if (symbols case final HarborWorkshopSymbols workshop) {
      return CustomPaint(
        painter: _WorkshopModuleDrawing(workshop, sheet, module, selected),
        child: Center(
          child: FractionallySizedBox(widthFactor: .56, child: label),
        ),
      );
    }
    final glass = symbols == PartSymbols.glass;
    final rim = BorderSide(
      color: selected ? sheet.beam : sheet.ink,
      width: selected ? 2 : 1,
    );
    return GlassSymbols.animatePower(
      context,
      power,
      (power) => Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(4),
        decoration: ShapeDecoration(
          color: glass ? null : sheet.paper,
          gradient: glass ? GlassSymbols.sheen(sheet) : null,
          shape: glass
              ? BeveledRectangleBorder(
                  side: rim,
                  borderRadius: BorderRadius.circular(4),
                )
              : RoundedRectangleBorder(side: rim),
        ),
        child: glass
            ? SizedBox.expand(
                child: CustomPaint(
                  painter: _ModuleGlow(power),
                  child: Center(child: label),
                ),
              )
            : label,
      ),
    );
  }
}

class _WorkshopModuleDrawing extends CustomPainter {
  const _WorkshopModuleDrawing(
    this.symbols,
    this.sheet,
    this.module,
    this.selected,
  );

  final HarborWorkshopSymbols symbols;
  final SheetStyle sheet;
  final AssemblyModule module;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * .91,
      height: math.min(size.height * .76, size.width * .62),
    );
    symbols.paintModule(canvas, bounds, sheet, module, selected: selected);
  }

  @override
  bool shouldRepaint(_WorkshopModuleDrawing oldDelegate) =>
      symbols != oldDelegate.symbols ||
      sheet != oldDelegate.sheet ||
      module != oldDelegate.module ||
      selected != oldDelegate.selected;
}

class _ModuleGlow extends CustomPainter {
  const _ModuleGlow(this.power);

  final double power;

  @override
  void paint(Canvas canvas, Size size) =>
      GlassSymbols.paintPower(canvas, Offset.zero & size, power);

  @override
  bool shouldRepaint(_ModuleGlow oldDelegate) => power != oldDelegate.power;
}

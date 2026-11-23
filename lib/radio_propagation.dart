import 'dart:math' as math;

enum RadioLoss { perStep5, perRing10 }

double radioStrength(
  double emitted,
  double distance, {
  RadioLoss loss = RadioLoss.perStep5,
}) => math.max(
  0,
  emitted -
      switch (loss) {
        RadioLoss.perStep5 => 5 * distance,
        RadioLoss.perRing10 => 10 * (distance - 1e-9).ceil(),
      },
);

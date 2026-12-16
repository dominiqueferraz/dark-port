import 'dart:ui';

/// Board area after subtracting controls, frames and safe insets. Include
/// short phones and both Duo displays and a tablet with the console below.
const fitViewports = [
  (Size(350, 240), false),
  (Size(540, 310), false),
  (Size(548, 199), true),
  (Size(835, 402), true),
  (Size(1204, 552), true),
];

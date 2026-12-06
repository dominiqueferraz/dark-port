import 'dart:math';

typedef Cell = Point<int>;
const headings = [Point(1, 0), Point(0, 1), Point(-1, 0), Point(0, -1)];

String cellLabel(Cell cell) {
  var column = cell.x + 1;
  var letters = '';
  while (column > 0) {
    column--;
    letters = String.fromCharCode(65 + column % 26) + letters;
    column ~/= 26;
  }
  return '$letters${cell.y + 1}';
}

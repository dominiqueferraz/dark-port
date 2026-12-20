part of 'junction_maze.dart';

const _expandedFinalStateGoals = <String, FinalStateGoal>{
  'return-crossing': FinalStateGoal(
    'East Half Turn',
    'Deliver with the East plate triangle at the lower-right corner.',
    bearings: {1: 2},
  ),
  'coupled-return': FinalStateGoal(
    'West Half Turn',
    'Fill OUT with the West plate triangle at the lower-right corner.',
    bearings: {0: 2},
  ),
  'counterflow': FinalStateGoal(
    'East Bearing',
    'Deliver with the East plate triangle at the lower-left corner.',
    bearings: {1: 3},
  ),
  'return-passage': FinalStateGoal(
    'East Home',
    'Deliver with the East plate at its opening bearing.',
    bearings: {1: 0},
  ),
  'sealed-circuit': FinalStateGoal(
    'Insert Half Turn',
    'Deliver with insert A a half-turn from its opening bearing within the frame.',
    bearings: {1: 2},
  ),
  'branch-home-signal': FinalStateGoal(
    'West Half Turn',
    'Deliver with the West plate triangle at the lower-right corner.',
    bearings: {0: 2},
  ),
  'latch-loop': FinalStateGoal(
    'Right Next',
    'Deliver with the Toggle ready to send its next bit right.',
    toggleNextRight: [(Cell(1, 3), true)],
  ),
  'branch-turning-loom': FinalStateGoal(
    'Home Bearing',
    'Deliver with the plate at its opening bearing.',
    bearings: {0: 0},
  ),
  'radio-two-listeners': FinalStateGoal(
    'Home Bearing',
    'Deliver with the plate at its opening bearing.',
    bearings: {0: 0},
  ),
  'radio-remote-turn': FinalStateGoal(
    'Home Bearing',
    'Deliver with the plate at its opening bearing.',
    bearings: {0: 0},
  ),
  'radio-return-receipt': FinalStateGoal(
    'East Half Turn',
    'Deliver with the East plate triangle at the lower-right corner.',
    bearings: {1: 2},
  ),
  'radio-harbour-exchange': FinalStateGoal(
    'Middle Half Turn',
    'Deliver with the middle plate triangle at the lower-right corner.',
    bearings: {1: 2},
  ),
  'radio-quiet-crossing': FinalStateGoal(
    'Home Bearing',
    'Deliver with the plate at its opening bearing.',
    bearings: {0: 0},
  ),
  'memory-twin-aerials': FinalStateGoal(
    'Clear Register',
    'Deliver with 0 stored in register M.',
    registerBit: 0,
  ),
  'memory-receipt-carrier': FinalStateGoal(
    'East Home',
    'Deliver with the East plate at its opening bearing.',
    bearings: {1: 0},
  ),
  'memory-split-verdict': FinalStateGoal(
    'Paired Half Turns',
    'Deliver with the plate a half-turn from launch and insert A a half-turn within its frame.',
    bearings: {0: 2, 1: 2},
  ),
  'memory-exchange-register': FinalStateGoal(
    'Middle Half Turn',
    'Deliver with the middle plate triangle at the lower-right corner.',
    bearings: {1: 2},
  ),
  'rail-second-sailing': FinalStateGoal(
    'Opening Stop',
    'Deliver with the sliding plate at its opening stop.',
    shiftedStops: {0: false},
  ),
  'rail-closing-time': FinalStateGoal(
    'Opening Stop',
    'Deliver with both sliding plates at their opening stops.',
    shiftedStops: {0: false, 1: false},
  ),
  'rail-port-authority': FinalStateGoal(
    'Insert Half Turn',
    'Deliver with insert A a half-turn from its opening bearing within the frame.',
    bearings: {3: 2},
  ),
};

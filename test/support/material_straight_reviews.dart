// The keys identify individual leads from the reference replay. Retain a lead
// only when its fittings or traversal make a difference to the solve.
const materialStraightReviews = <String, Map<String, String>>{
  'materials-memory-mirror': {
    'DET K1 → B0 N1 | 3 steps | 0 bends | printed fiber | inputs: unused / 0':
        'Only the token route uses this lead. K1 catches 1, T1 at L1 gives it '
        'a token, and NOT at M1 turns it to 0 for a token-bearing receipt at '
        'N1. The short route stamps D5 before the laser and catches 0 at K3. '
        'Sending the long launch to K3 instead reaches R1 without a receipt.',
  },
  'materials-carrier-wave': {
    'DET F9 → NOT B9 | 4 steps | 0 bends | printed fiber | inputs: unused / 1':
        'After screening the 0, F9 catches 1. The bit collects T1 at D9 '
        'before B9 inverts it, so B0 at D8 issues a token-bearing receipt. '
        'The other screen passes a 0 through J4 for a tokenless receipt '
        'before the laser reaches F7.',
  },
  'materials-latent-image': {
    'Read B5 → A1 E5 | 3 steps | 0 bends | printed fiber | inputs: 1 / unused':
        'The near catch stamps B4 without a token. B5 restores the saved 1 '
        'and D5 supplies the token that opens E5. The far catch instead '
        'stamps a token-bearing 0, reads 0 at B5 and needs NOT at C5 '
        'between Read and T1.',
  },
  'materials-final-exposure': {
    'Copy through F7 → Delay coil K7 | 5 steps | 0 bends | printed fiber | inputs: 1 / unused':
        'Putting Copy at F7 splits the short build on beat 27. Its 1s '
        'reach K7 and the fitted coil at J8 together on 32, then the two '
        'SYNC inlets on 40. Removing either coil misses SYNC on 40.',
    'NOT C10 → Copy G10 | 4 steps | 0 bends | printed fiber | inputs: 0 / 0':
        'C10 inverts 1. G10 sends its 0 to the side of XOR at G11 on '
        '67/150. The through arm reads back the stored 1 at I10. AND '
        'supplies the other XOR input on 87/170. Without C10 the gate '
        'receives two 1s. Its 0 closes G18 on short beat 128 and sends '
        'the full build into an orbit on 193.',
    'Copy through K10 → Copy O10 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        'K10 branches a restored 1 into AND and sends its through bit to '
        'O10 on 74/157. O10 supplies 1 to XOR and sends the other copy '
        'around NOT for its 0. Removing O10 leaves the short/full runs '
        'waiting for gate inputs on 79/162.',
    'XOR O11 → AND K11 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        'The fitted XOR combines its 1 and 0 on 79/162. Its output reaches '
        'the AND on 83/166, releasing the 1 parked there on 71/154. '
        'Removing that XOR opens the side inlet at O11 on 75/158.',
    'AND K11 → XOR G11 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        'The fitted AND releases its 1 on 83/166. It reaches G11 on '
        '87/170 and combines with the stored 0 at XOR. '
        'Removing K11 opens the side inlet on 71/154. Removing G10 Copy '
        'leaves the same AND output waiting at G11 on 87/170.',
    'AND F1 → Turn B1 | 4 steps | 0 bends | printed fiber | inputs: unused / 0':
        'On the coverage launch F1 stores 1 on beat 6, receives the '
        'inverted 0 on 28 and feeds 0 through B1 on 32. The upper '
        'aperture sends that 0 to the radio. The short launch bypasses '
        'AND and sends 1 through B1 on 2. Without AND the full build opens '
        'at F1 on 6.',
    'NOT F6 → Copy K6 | 5 steps | 0 bends | printed fiber | inputs: unused / 1':
        'The shielded radio returns 0. F6 inverts it on 49. K6 splits '
        'the 1 on 54. Its branch supplies 1 to OR on 56. Its through '
        'bit reads 0 from M6, clocks the plate at O6 and reaches OR on '
        '74. Without K6 the gate waits on 74. Without F6 the build '
        'misses SYNC on 123.',
    'OR K4 → Write N4 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        'Coverage needs its writer upstream. OR combines the 0 from the '
        'empty register with the recovered 1 on 74, then N4 writes 1 on '
        '77. Removing N4 makes SYNC miss at 123. The short build keeps '
        'Write downstream at C11 and writes there on 57.',
    'Read E5 → Copper screen B5 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        'The screen both blocks a channel B receiver and lets the fiber '
        'through. Without it the upper catch reaches an open end at C3 '
        'on 47. With it the register supplies 1 at E5 on 91. The lower '
        'catch bypasses radio, reads 0 on 9 and needs NOT at D5 instead.',
    'Copy through B7 → Delay coil I7 | 7 steps | 0 bends | printed fiber | inputs: unused / 1':
        'Moving Copy to B7 splits the full build on 105. Its through bit '
        'reaches the fitted coil at I7 on 112 as the other bit reaches '
        'F8. Both reach SYNC on 123. Removing I7 misses SYNC on 123. '
        'The short build fits Copy at F7 and the delay at J8 instead.',
  },
};

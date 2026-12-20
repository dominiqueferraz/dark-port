// The keys identify individual leads from the reference replay. Retain a lead
// only when its fittings or traversal make a difference to the solve.
const materialStraightReviews = <String, Map<String, String>>{
  'materials-periscope': {
    'NOT C3 → LAS F3 | 3 steps | 0 bends | printed fiber | inputs: 0 / unused':
        'B3 sends 0 to F3 through C3 on beat 5. The token branch rejoins '
        'at D3 with 1, fires on 11 and needs the inversion at M5 instead.',
  },
  'materials-witness-glass': {
    'NOT D5 → LAS G5 | 3 steps | 0 bends | printed fiber | inputs: 0 / unused':
        'C5 selects the inversion or bypasses it through E5. The first '
        'launch stamps a tokenless 0 on beat 10. The other fires 1 on '
        'beat 8 and the wired carrier stamps the token on beat 23.',
  },
  'materials-memory-mirror': {
    'DET K1 → B0 N1 | 3 steps | 0 bends | printed fiber | inputs: unused / 0':
        'Only the token route uses this lead. K1 catches 1, T1 at L1 gives it '
        'a token, and NOT at M1 turns it to 0 for a token-bearing receipt at '
        'N1. The short route stamps D5 before the laser and catches 0 at K3. '
        'Sending the long launch to K3 instead reaches R1 without a receipt.',
  },
  'materials-opposite-inputs': {
    'DET N1 → B0 R1 | 4 steps | 0 bends | printed fiber | inputs: 0 / unused':
        'On the 23-beat build N1 receives 1. P1 flips it before the receipt '
        'on beat 11. The 27-beat build sends 0 to N3 instead and registers '
        'the wired 0 at N4 on beat 19.',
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
    'Copy through F2 → Elbow I2 | 3 steps | 0 bends | printed fiber | inputs: 0 / unused':
        'H2 flips the second operand. The two elbows return it to OR, '
        'which sends 1 to the near detector. AND here leaves B0 empty.',
    'Copy through F2 → Straight I2 | 3 steps | 0 bends | printed fiber | inputs: unused / 0':
        'The full loop carries the inverted operand to AND. The 0 sent '
        'to H4 must then be restored through the radio return.',
    'OR F1 → Write A1 | 5 steps | 0 bends | printed fiber | inputs: 1 / unused':
        'The near path saves 1 for D5. The inverted sample stamps B0 '
        'on beat 19 before the shutter opens on 21.',
    'AND F1 → Write A1 | 5 steps | 0 bends | printed fiber | inputs: unused / 0':
        'Write saves 0. K6 feeds it to the side of OR against the inverted '
        'radio bit. L4 saves the resulting 1 for D5.',
    'NOT F6 → Copy I6 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        'F6 turns the radio’s 0 into 1 for the rear of OR. Without it OR '
        'produces 0 and B0 never issues the receipt needed by A1.',
  },
};

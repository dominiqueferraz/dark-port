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
    'AND F1 → Turn B1 | 4 steps | 0 bends | printed fiber | inputs: unused / 0':
        'The upper route combines 1 and 0 at F1. Turn sends the resulting 0 '
        'to the laser. The lower route launches its original 1.',
    'AND F1 → Write A1 | 5 steps | 0 bends | printed fiber | inputs: unused / 0':
        'Write saves the upper launch’s 0. K6 reads it into the side of OR '
        'against the inverted radio sample. OR replaces the stored bit with '
        '1 via L4. The near build saves its original 1 directly at A1.',
    'NOT F6 → Copy I6 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        'F6 turns the radio’s 0 into 1 for the rear of OR. Without it OR '
        'produces 0 and B0 never issues the receipt needed by A1.',
  },
};

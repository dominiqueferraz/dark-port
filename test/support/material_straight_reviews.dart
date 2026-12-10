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
    'NOT C10 → Copy G10 | 4 steps | 0 bends | printed fiber | inputs: 0 / 0':
        'C10 supplies the 0 to the side of XOR at G11. Without it the two 1s '
        'produce 0, closing the short-route shutter and sending the full route into an orbit.',
    'Copy through K10 → Copy O10 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        'K10 sends the restored 1 into AND. O10 supplies 1 to XOR and routes '
        'the other copy through NOT for its 0. Both inputs are needed for delivery.',
    'XOR O11 → AND K11 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        'XOR combines 1 and 0. AND needs its output to release the other 1 from K10.',
    'AND K11 → XOR G11 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        'The AND result combines with the 0 stored at XOR. Removing the G10 '
        'branch leaves the AND output waiting at G11.',
    'AND F1 → Turn B1 | 4 steps | 0 bends | printed fiber | inputs: unused / 0':
        'The upper build stores 1 at F1 and combines it with the inverted 0. '
        'Turn sends that 0 to the laser. The lower build sends 1 instead.',
    'NOT F6 → Copy I6 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        'On the shielded return NOT turns the received 0 into 1. Copy feeds '
        'that 1 to the rear of OR. The rim Read restores 0 for the clock and the side inlet.',
    'Read E5 → Copper screen B5 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        'The screen blocks the unwanted channel B listener. Read restores the '
        'written 1 before the bit crosses the screen. The lower route bypasses the radio.',
    'Copy through B7 → Delay coil G7 | 5 steps | 0 bends | printed fiber | inputs: unused / 1':
        'The full route splits earlier at B7. Moving the fitted coil to the '
        'through arm makes its 1 meet the returning 1 at SYNC.',
  },
};

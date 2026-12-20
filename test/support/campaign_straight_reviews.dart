// Keep a single rationale for leads that form one decision. The audit
// matches each measured lead independently, including every reference digit.
const campaignStraightReviews = <String, Map<String, String>>{
  // 1.7 Change Bit
  'change-bit': {
    'NOT D2 → junction G2 | 3 steps | 0 bends | printed fiber | inputs: 0 / unused': 'D2 sends 0 through the direct pairing. The alternate pairing reaches B0 with T1, preserving the NOT lesson.',
  },
  // 1.9 Switchback
  '1.8': {
    'source A5 → junction E5 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1 / 1':
        _switchback,
    'NOT K6 → T1 K9 | 3 steps | 0 bends | printed fiber | inputs: unused / 1 / unused / 1':
        _switchback,
  },
  // 1.15 Relay Copies
  'relay-copies': {
    'Copy through C4 → junction F4 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1 / 1 / 1010': 'F4 first sees 1. With feedback it sees 1010 on the same fiber while the split supplies the other OUT inputs.',
  },
  // 1.18 Archive Receipt
  'archive-receipt': {
    'source A2 → NOT E2 | 4 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _archiveReceipt,
    'NOT E4 → A1 A4 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _archiveReceipt,
    'source A2 → junction G2 | 6 steps | 0 bends | printed fiber | inputs: unused / 1':
        _archiveReceipt,
  },
  // 1.20 Halfway Round
  'halfway-round': {
    'source A4 → Elbow D4 | 3 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _halfwayRound,
    'source A4 → Straight D4 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _halfwayRound,
  },
  // 1.22 Change of Shift
  'change-of-shift': {
    'NOT E2 → R1 B2 | 3 steps | 0 bends | printed fiber | inputs: unused / 1': 'Only the second approach uses the printed inversion at H2. The exit through E2 restores 1 before B2.',
  },
  // 1.23 Negative Space
  'negative-space': {
    'source A4 → Copy D4 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0':
        _negativeSpace,
    'NOT L7 → OUT L4 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _negativeSpace,
  },
  // 2.5 Shift Change
  'branch-shift-change': {
    'S1 A3 → Turn E3 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1': 'Keep S1 predictable at E3 while changing the lower path that the two launches share. H6 identifies the longer pairing.',
  },
  // 2.6 Marked Exits
  'branch-marked-exits': {
    'NOT D4 → Turn G4 | 3 steps | 0 bends | printed fiber | inputs: 01 / unused':
        _branchMarkedExits,
    'NOT D4 → Sorter H4 | 4 steps | 0 bends | printed fiber | inputs: 01 / unused':
        _branchMarkedExits,
  },
  // 2.9 Arrival Order
  'branch-arrival-order': {
    'Copy through E5 → Turn H5 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _branchArrivalOrder,
    'Copy through E5 → Turn I5 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _branchArrivalOrder,
    'Copy through E5 → Toggle K5 | 6 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _branchArrivalOrder,
  },
  // 2.10 Signed Return
  'branch-signed-return': {
    'NOT B5 → Sorter G5 | 5 steps | 0 bends | printed fiber | inputs: 0 / unused':
        _branchSignedReturn,
    'source A5 → Turn D5 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _branchSignedReturn,
    'source A5 → Sorter G5 | 6 steps | 0 bends | printed fiber | inputs: unused / 1':
        _branchSignedReturn,
  },
  // 2.13 Quarter Shift
  'branch-quarter-shift': {
    'source A6 → Toggle E6 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1 / 1':
        _branchQuarterShift,
    'NOT F6 → CLK I6 | 3 steps | 0 bends | printed fiber | inputs: unused / unused / 1 / unused':
        _branchQuarterShift,
  },
  // 2.18 Open Return
  'branch-open-return': {
    'source A4 → Toggle F4 | 5 steps | 0 bends | printed fiber | inputs: 1 / 1': 'The fixed merge protects the first visit. Returning through C3 changes whether the second Toggle exit needs the loose inverter.',
  },
  // 2.19 Customs Yard
  'branch-customs-yard': {
    'NOT B5 → Sorter G5 | 5 steps | 0 bends | printed fiber | inputs: 0 / unused':
        _branchCustomsYard,
    'source A5 → Turn D5 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _branchCustomsYard,
    'source A5 → Sorter G5 | 6 steps | 0 bends | printed fiber | inputs: unused / 1':
        _branchCustomsYard,
  },
  // 2.20 Turning Loom
  'branch-turning-loom': {
    'source A6 → Toggle E6 | 4 steps | 0 bends | printed fiber | inputs: 0 / 0 / 0 / 0':
        _branchTurningLoom,
    'NOT B6 → Toggle E6 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0 / 0 / 0':
        _branchTurningLoom,
  },
  // 3.3 Aiming Line
  'radio-aiming-line': {
    'RX A E1 → NOT I1 | 4 steps | 0 bends | printed fiber | inputs: unused / 0':
        _radioAimingLine,
    'RX A E1 → T1 L1 | 7 steps | 0 bends | printed fiber | inputs: unused / 1':
        _radioAimingLine,
    'NOT I1 → T1 L1 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _radioAimingLine,
  },
  // 3.4 Two Channels
  'radio-two-channels': {
    'RX B H3 → R1 K3 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1': 'B supplies the stable 1 at K3 while choosing the approach to A determines the pickup at K7.',
  },
  // 3.6 Across the Gap
  'radio-across-the-gap': {
    'RX A K2 → Sorter N2 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0 / 1': 'The recovered bit reaches N2 as 0 or 1. Which side of the gap carries NOT determines the Sorter exit.',
  },
  // 3.7 Narrow Beam
  'radio-narrow-beam': {
    'RX A D1 → T1 G1 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _radioNarrowBeam,
    'RX A D1 → Elbow L1 | 8 steps | 0 bends | printed fiber | inputs: unused / 1':
        _radioNarrowBeam,
    'NOT E1 → Elbow L1 | 7 steps | 0 bends | printed fiber | inputs: unused / 1':
        _radioNarrowBeam,
  },
  // 3.9 Remote Turn
  'radio-remote-turn': {
    'Copy branch C7 → TX A C4 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1 / 1 / 1 / 1':
        _radioRemoteTurn,
    'RX A G4 → NOT K4 | 4 steps | 0 bends | printed fiber | inputs: 1 / unused / unused / unused / unused / unused':
        _radioRemoteTurn,
    'RX A G4 → B0 L4 | 5 steps | 0 bends | printed fiber | inputs: 0 / unused / unused / unused / unused / unused':
        _radioRemoteTurn,
    'RX A G4 → CLK J4 | 3 steps | 0 bends | printed fiber | inputs: unused / 1 / 1 / unused / unused / unused':
        _radioRemoteTurn,
  },
  // 3.10 Crossed Channels
  'radio-crossed-channels': {
    'Copy through B4 → Turn G4 | 5 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _radioCrossedChannels,
    'Copy through B4 → Sorter I4 | 7 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _radioCrossedChannels,
  },
  // 3.11 Round Trip
  'radio-round-trip': {
    'source B3 → Turn F3 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1': 'F3 has to accept the launch and the return. Their pairing determines whether the second call sends a 1 or a 0 to the clock.',
  },
  // 3.12 Parity Loop
  'radio-parity-loop': {
    'NOT H8 → Turn E8 | 3 steps | 0 bends | printed fiber | inputs: 1 / unused': 'The direct return uses J8. The token loop changes to K9 and needs its 1 restored before the pickup.',
  },
  // 3.13 Chain of Custody
  'radio-chain-of-custody': {
    'source A6 → Copy D6 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _radioChainOfCustody,
    'Copy through D6 → junction G6 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _radioChainOfCustody,
  },
  // 3.14 Second Call
  'radio-second-call': {
    'Copy through E4 → TX A H4 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1': 'Keep the first 1 on H4 so the copy can return to Toggle. Sending it to H6 first earns B0 but loses the second call.',
  },
  // 3.18 Split Horizon
  'radio-split-horizon': {
    'Copy branch C4 → TX A C8 | 4 steps | 0 bends | printed fiber | inputs: 0 / 0':
        _radioSplitHorizon,
    'NOT I5 → OUT L5 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0':
        _radioSplitHorizon,
  },
  // 3.20 Carrier Word
  'radio-carrier-word': {
    'NOT D2 → Copy I2 | 5 steps | 0 bends | printed fiber | inputs: 0 / 0': 'D2 complements only the launch. Moving NOT beyond F2 complements every lap, saving the second NOT on the elbow route.',
  },
  // 3.24 Selective Hearing
  'radio-selective-hearing': {
    'RX A I3 → CLK M3 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1 / unused': 'M3 needs 1 whether I3 receives 0 or 1. Moving NOT across the radio gap determines which transmitter the receiver must face.',
  },
  // 3.25 Quiet Crossing
  'radio-quiet-crossing': {
    'NOT Q3 → B0 T3 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0 / 0 / 0':
        _radioQuietCrossing,
    'RX A O3 → Turn S3 | 4 steps | 0 bends | printed fiber | inputs: unused / unused / 0 / 0':
        _radioQuietCrossing,
    'RX A O3 → B0 T3 | 5 steps | 0 bends | printed fiber | inputs: unused / unused / 0 / 0':
        _radioQuietCrossing,
  },
  // 3.26 Channel Exchange
  'radio-harbour-exchange': {
    'RX B H2 → Sorter E2 | 3 steps | 0 bends | printed fiber | inputs: unused / unused / 10 / 10': 'The extra bearing routes move the clock off the B receiver lead. E2 still separates the first 1 from the returning 0.',
  },
  // 3.29 Air Bridge
  'radio-air-bridge': {
    'Copy through B4 → Turn G4 | 5 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _radioAirBridge,
    'Copy through B4 → Sorter I4 | 7 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _radioAirBridge,
  },
  // 3.30 Staggered Calls
  'radio-staggered-calls': {
    'NOT I5 → OUT L5 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0': 'I5 holds the last output at 0. The receiver choice and constructed approach change the order in which the calls reach OUT.',
  },
  // 4.2 Saved Bit
  'memory-saved-bit': {
    'Read D5 → R1 A5 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1': 'Read must restore the saved 1 after B0. The choice is whether the pickup precedes the receipt.',
  },
  // 4.3 Change Detector
  'memory-change-detector': {
    'Copy through D3 → XOR G3 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0': 'Keep 0 on the reference inlet. The other arm supplies 1 around the direct or token path, isolating the XOR comparison.',
  },
  // 4.4 Permission
  'memory-permission': {
    'Copy through G3 → AND C3 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1': 'Hold one AND input at 1 while routing the other 1 through the side inlet or the pickup at E4.',
  },
  // 4.7 Saved Dispatch
  'memory-saved-dispatch': {
    'Read G3 → Sorter J3 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memorySavedDispatch,
    'RX A Q5 → T1 U5 | 4 steps | 0 bends | printed fiber | inputs: unused / 1':
        _memorySavedDispatch,
    'Read S3 → R1 S7 | 4 steps | 0 bends | printed fiber | inputs: unused / 1':
        _memorySavedDispatch,
  },
  // 4.10 Quiet Reference
  'memory-quiet-reference': {
    'NOT Q3 → B0 T3 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0 / 0 / 0': 'Q3 protects B0 from the 1. On the alternative approach the saved bit replaces the first build’s write and recovery sequence.',
  },
  // 4.11 Four Samples
  'memory-four-samples': {
    'source A3 → Copy D3 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1': 'D3 supplies the same launch. The two loops exchange the 1100 and 1001 streams at the OR inputs.',
  },
  // 4.12 Running Difference
  'memory-running-difference': {
    'source A5 → Copy F5 | 5 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memoryRunningDifference,
    'Copy through F5 → Write I5 | 3 steps | 0 bends | printed fiber | inputs: 10011 / 10011':
        _memoryRunningDifference,
    'Read G3 → XOR K3 | 4 steps | 0 bends | printed fiber | inputs: 01001 / 01001':
        _memoryRunningDifference,
  },
  // 4.13 Sum and Carry
  'memory-sum-carry': {
    'source A3 → Copy D3 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memorySumCarry,
    'Copy branch O1 → AND O5 | 4 steps | 0 bends | printed fiber | inputs: 11001 / 11001':
        _memorySumCarry,
    'XOR Q1 → OUT T1 | 3 steps | 0 bends | printed fiber | inputs: 0101 / 0101':
        _memorySumCarry,
  },
  // 4.15 Watch Change
  'memory-watch-change': {
    'S2 D3 → Turn D7 | 4 steps | 0 bends | printed fiber | inputs: 0 / unused':
        _memoryWatchChange,
    'S1 A7 → Turn D7 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _memoryWatchChange,
  },
  // 4.18 Two Reports
  'memory-two-reports': {
    'AND I2 → OR F2 | 3 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _memoryTwoReports,
    'OR F2 → R1 A2 | 5 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memoryTwoReports,
  },
  // 4.22 Proof of Carry
  'memory-proof-of-carry': {
    'Read E6 → Copy H6 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0':
        _memoryProofOfCarry,
    'Copy branch H6 → XOR H2 | 4 steps | 0 bends | printed fiber | inputs: 0 / 0':
        _memoryProofOfCarry,
  },
  // 4.23 Receipt Carrier
  'memory-receipt-carrier': {
    'Copy branch B9 → Write B5 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1 / 1': 'B5 saves the original 1. A transmits 1 or 0, changing whether the reply needs inversion before the returned operand reaches the gate.',
  },
  // 4.24 Exchange Register
  'memory-exchange-register': {
    'XOR K2 → TX C K5 | 3 steps | 0 bends | printed fiber | inputs: 01 / 01 / 01 / 01':
        _memoryExchangeRegister,
    'RX B H3 → Sorter E3 | 3 steps | 0 bends | printed fiber | inputs: unused / unused / 10 / 10':
        _memoryExchangeRegister,
  },
  // 4.25 Final Dispatch
  'memory-final-dispatch': {
    'NOT C1 → Copy G1 | 4 steps | 0 bends | printed fiber | inputs: 0 / 0':
        _memoryFinalDispatch,
    'Copy through K1 → Copy O1 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memoryFinalDispatch,
    'XOR O2 → AND K2 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memoryFinalDispatch,
    'AND K2 → OR G2 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memoryFinalDispatch,
  },
  // 4.26 Dispatch Matrix
  'memory-dispatch-matrix': {
    'Read G3 → Sorter J3 | 3 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _memoryDispatchMatrix,
    'Read S2 → Turn S5 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _memoryDispatchMatrix,
    'Read S2 → R1 S7 | 5 steps | 0 bends | printed fiber | inputs: unused / 1':
        _memoryDispatchMatrix,
  },
  // 4.27 Operand Weave
  'memory-operand-weave': {
    'RX A H1 → Straight K1 | 3 steps | 0 bends | printed fiber | inputs: 0 / unused':
        _memoryOperandWeave,
    'RX A H1 → Elbow K1 | 3 steps | 0 bends | printed fiber | inputs: unused / 1':
        _memoryOperandWeave,
  },
  // 4.28 Feedback Grid
  'memory-feedback-grid': {
    'source A5 → Copy F5 | 5 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _memoryFeedbackGrid,
    'Copy through F5 → Write I5 | 3 steps | 0 bends | printed fiber | inputs: 10011 / 10011':
        _memoryFeedbackGrid,
  },
  // 4.31 Twin Totals
  'memory-twin-totals': {
    'Copy through P6 → Display S6 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0': 'Keep input 1 of B at 0. On the longer build the pickup at L3 must travel with that bit.',
  },
  // 5.3 Side Slip
  'rail-side-slip': {
    'NOT L7 → NOT L4 | 3 steps | 0 bends | printed fiber | inputs: unused / 0': 'Only the token loop uses L7 to send 0 toward L4. The second inversion restores 1 after the sliding bend changes the passage.',
  },
  // 5.4 Call Ahead
  'rail-call-ahead': {
    'source A7 → Crossing D7 | 3 steps | 0 bends | printed fiber | inputs: 1 / unused': 'The direct build uses the D7 crossing. The token approach exchanges the fitted and printed clock while the empty frame moves.',
  },
  // 5.7 Switch Timing
  'rail-deck-crew': {
    'Copy through C4 → NOT F4 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _railDeckCrew,
    'Copy through C4 → Trip switch G4 | 4 steps | 0 bends | printed fiber | inputs: 0 / unused':
        _railDeckCrew,
    'Copy through C4 → NOT G4 | 4 steps | 0 bends | printed fiber | inputs: unused / 0':
        _railDeckCrew,
  },
  // 5.8 Stored Transfer
  'rail-bonded-transfer': {
    'source A2 → Trip switch F2 | 5 steps | 0 bends | printed fiber | inputs: unused / 1': 'The F2 command belongs to the direct route. The longer crossing changes whether B0 is stamped with the token.',
  },
  // 5.9 Radio Trigger
  'rail-pilot-radio': {
    'Copy branch C4 → TX A C1 | 3 steps | 0 bends | printed fiber | inputs: 0 / 0':
        _railPilotRadio,
    'Copy through C4 → Crossing J4 | 7 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _railPilotRadio,
    'RX A G1 → Trip switch J1 | 3 steps | 0 bends | printed fiber | inputs: 0 / unused':
        _railPilotRadio,
  },
  // 5.11 Traveling Bend
  'rail-traveling-bend': {
    'NOT L7 → NOT L4 | 3 steps | 0 bends | printed fiber | inputs: unused / 0': 'Construction changes the route into the sliding bend. The token lead again needs both inversions to restore the delivered bit.',
  },
  // 5.12 Waiting Input
  'rail-held-at-dock': {
    'Copy through C3 → Crossing I3 | 6 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _railHeldAtDock,
    'Copy through C3 → T1 J3 | 7 steps | 0 bends | printed fiber | inputs: unused / 1':
        _railHeldAtDock,
  },
  // 5.20 Receipt Handoff
  'rail-port-authority': {
    'NOT C1 → Copy G1 | 4 steps | 0 bends | printed fiber | inputs: 0 / 0 / 0':
        _railPortAuthority,
    'Copy through K1 → Copy O1 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1':
        _railPortAuthority,
    'XOR O2 → AND K2 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1':
        _railPortAuthority,
    'AND K2 → OR G2 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1 / 1':
        _railPortAuthority,
  },
  // 6.12 Waiting Room
  'timed-waiting-room': {
    'Copy through C3 → Copy F3 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _timedWaitingRoom,
    'AND F6 → Coincidence gate J6 | 4 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _timedWaitingRoom,
    'Coincidence gate J6 → R1 M6 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _timedWaitingRoom,
  },
  // 6.15 Turn the Inlet
  'timed-turn-the-inlet': {
    'Copy through C5 → Turn F5 | 3 steps | 0 bends | printed fiber | inputs: 1 / 1':
        _timedTurnTheInlet,
    'Copy through C5 → AND I5 | 6 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _timedTurnTheInlet,
    'Copy through C5 → XOR I5 | 6 steps | 0 bends | printed fiber | inputs: unused / 1':
        _timedTurnTheInlet,
  },
  // 6.18 Sample Window
  'timed-sample-window': {
    'NOT F3 → Delay coil I3 | 3 steps | 0 bends | printed fiber | inputs: 0 / unused':
        _timedSampleWindow,
    'Read F7 → Shutter I7 | 3 steps | 0 bends | printed fiber | inputs: 1 / unused':
        _timedSampleWindow,
  },
  // 6.21 Final Window
  'timed-final-window': {
    'Copy through B1 → Delay coil G1 | 5 steps | 0 bends | printed fiber | inputs: unused / 1': 'The branch into G1 sets the parity at G4. The other build puts the delay at H2 and changes which shutter setting passes the 1.',
  },
};

const _switchback =
    'The approach to E5 is common. Its pairing changes the plate entry, and only the K6 return restores 1 for K9.';

const _archiveReceipt =
    'Reach the dock before the pickup or carry the token through it. Either way E4 must supply the archive with 1.';

const _halfwayRound =
    'At D4 the elbow and straight send the launch to different plate contacts. The shared approach makes that comparison visible.';

const _negativeSpace =
    'The two zeros split at D4. On the long path L7 supplies the final 1 from the south instead of the west.';

const _branchMarkedExits =
    'D4 sends opposite digits through the same merge and Sorter. The other build inverts on a different lead and reaches D2.';

const _branchArrivalOrder =
    'The through bit reaches K5 first. H5 and I5 insert the siblings in different orders. Sorter collides on the short build and works on the long one.';

const _branchSignedReturn =
    'Supplying 0 before the fork changes which visit stamps the receipt. The alternative sends 1 across the merge and carries T1 to B0.';

const _branchQuarterShift =
    'E6 sees 1 first. Change the approach to I6 to decide whether the first clock holds or turns the plate.';

const _branchCustomsYard =
    'The first digit at G5 selects the dock visit. The construction field changes how often the fitted inversion is used before the receipt.';

const _branchTurningLoom =
    'B6 supplies the same 0 at E6. The field and the next inversion determine whether the clock holds before the reverse turn.';

const _radioAimingLine =
    'Aim at E1 for the token approach. I1 must raise the recovered 0 before L1. The other aim reaches K4 instead.';

const _radioNarrowBeam =
    'Only the longer aim reaches D1. It must carry 1 through G1 to the elbow while the other aim uses J4.';

const _radioRemoteTurn =
    'The copy goes to C4 on each build. Whether it or the original clocks the plate changes the recovered bit and where it must be inverted for B0.';

const _radioCrossedChannels =
    'G4 merges the returning 0 behind the first 1 at I4. Replacing Sorter with Toggle sends the wrong channel first and strands the bit at P12.';

const _radioChainOfCustody =
    'D6 feeds the wired path to G6. Changing the transmitter makes F4 receive 1 or 0 and changes which side needs the inversion.';

const _radioSplitHorizon =
    'The two 0s are the reference for the order at OUT. On the alternate route the other receiver and H8 supply the changed bit.';

const _radioQuietCrossing =
    'Q3 restores 0 for B0. On the home-bearing builds the extra clock must also act between O3 and the dock.';

const _radioAirBridge =
    'G4 again merges a 0 behind the 1. This time S9 and the built bridge determine how the second transmitted 1 becomes the other output.';

const _memorySavedDispatch =
    'J3 must see the restored 1. The U5 detour crosses a second inverter and needs the second Read at S3 to deliver.';

const _memoryRunningDifference =
    'I5 stores 10011 while G3 supplies the previous values 01001. Writing earlier changes the first comparison. OR spoils the fifth.';

const _memorySumCarry =
    'Keep the input at D3 and compare the carry stream at O5 with the sum at Q1. The token loop changes which returns need inversion.';

const _memoryWatchChange =
    'Either S1 or S2 can supply the straight approach to D7. The other branch determines when the stored bit survives the launch change.';

const _memoryTwoReports =
    'Both AND inputs change from 1 to 0. OR must still send 1 to R1, so its other operand matters on the second route.';

const _memoryProofOfCarry =
    'E6 supplies 0 before the split. On the token path the register is overwritten twice and the carry must replace the last Read.';

const _memoryExchangeRegister =
    'K2 supplies 01 on C. The clock moves off the B approach on the bearing builds, leaving the two arrivals to choose the Sorter exits.';

const _memoryFinalDispatch =
    'The feeder compares 0 with the saved 1 and its complement. The gates must release 1 to start either relay. Moving the clock changes the insert entry.';

const _memoryDispatchMatrix =
    'Reading before J3 selects the 1 at Q5. Sending 0 instead needs the S2 recovery before the token and S7.';

const _memoryOperandWeave =
    'K1 carries 0 straight or bends the 1. The pairing affects both the XOR inlet and the final outlet needed for M.';

const _memoryFeedbackGrid =
    'I5 stores the current lap. The field can exchange which XOR inlet sees it first and which holds the previous sample.';

const _railDeckCrew =
    'The carrier uses the moving NOT before the pilot. The pickup route must restore its 1 before the switch can hand over the plate.';

const _railPilotRadio =
    'The radio recovers 0 to trip the switch on the direct route. The longer branch saves 1 while the original chooses a different crossing.';

const _railHeldAtDock =
    'The original reaches I3 on the direct build. Routing it through J3 changes the stored rear input of XOR from 1 to 0.';

const _railPortAuthority =
    'The feeder must release 1 before either route can start. The choice of switch then lets the token clear the shared bend before the reply moves it.';

const _timedWaitingRoom =
    'The first pair must reach SYNC together with 1 on both inputs. The wrong detour times the arrival correctly but changes one input to 0.';

const _timedTurnTheInlet =
    'F5 sends two arrivals through one contact. The first 1 waits through the turn. E10 makes the token return a 0, requiring XOR in place of AND.';

const _timedSampleWindow =
    'The short writer beats the radio. On the long route the radio supplies 0 first and the earlier sample needs a coil before I7.';

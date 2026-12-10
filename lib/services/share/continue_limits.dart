// Times of «Continua qui» in one place (D-777, D-779, D-807).

/// How long «Annulla» works on the arrival.
const kContinueUndoWindow = Duration(seconds: 10);

/// How often the arrival asks the other devices what they play (foreground only, 172.3).
const kContinuePollPeriod = Duration(seconds: 10);

/// Longest wait for the other device.
const kContinueTimeout = Duration(seconds: 15);

// Invariant of the receiving side (F-1308, R-294), whatever the sender: every step of the body has its own
// budget, the body (apply + put-back) is over (committed or fully put back) before the route answers, and the
// route answers before the sender's [kContinueTimeout] gives up (1.9.0 senders use the same 15 s: wire compat).
// So the sender never keeps playing while the receiver commits: a body past its budget is stale (`_applyGen`).

/// Longest the arrival works on a queue sent to it before the old queue is put back.
const kContinueApplyTimeout = Duration(seconds: 6);

/// Longest the put-back of the old queue takes (after a timed-out apply or a refused release).
const kContinueRevertTimeout = Duration(seconds: 4);

/// Longest a handover body (take/release) runs on this device, however hung the player is: room for the apply
/// and its put-back; then busy is freed and a late body changes nothing (F-1308).
const kContinueBodyTimeout = Duration(seconds: 11);

/// Longest a route works for its caller: just above [kContinueBodyTimeout] (the answer is the one of the body,
/// never an error given while the body can still commit) and well below [kContinueTimeout] (2 s of margin for
/// the network), so the sender hears the answer before it gives up.
const kContinueServeTimeout = Duration(seconds: 13);

/// Longest a whole handover started here may run (every step has its own timeout; this one only frees `busy` when
/// a local call hangs for good).
const kContinueGuardTimeout = Duration(seconds: 90);

/// How long the file lease of a handover is good for, counted from the grant and from each file served: a lost
/// `/release` leaves it alive for minutes, not hours (F-1309).
const kContinueLeaseTtl = Duration(minutes: 30);

/// How long a granted lease nobody fetched from yet keeps the hub up.
const kContinueFirstFetch = Duration(minutes: 2);

/// Header that carries the secret of a lease on the plain HTTP file route (like `x-jam-file`).
const continueFileHeader = 'x-continue-file';

/// Hex length of a lease id (8 random bytes) and of its secret (24 bytes): minted by the leases, checked by the snapshot.
const kLeaseHexLength = 16;
const kSecretHexLength = 48;

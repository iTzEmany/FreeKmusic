// Times of «Continua qui» in one place (D-777, D-779, D-807).

/// How long «Annulla» works on the arrival.
const kContinueUndoWindow = Duration(seconds: 10);

/// How often the arrival asks the other devices what they play (foreground only, 172.3).
const kContinuePollPeriod = Duration(seconds: 10);

/// Longest wait for the other device.
const kContinueTimeout = Duration(seconds: 15);

/// Longest the arrival works on a queue sent to it: shorter than [kContinueTimeout], so the arrival has put
/// itself back before the sender says «scaduto» (R-294).
const kContinueApplyTimeout = Duration(seconds: 10);

/// Longest a route works for its caller: longer than [kContinueBodyTimeout], so the answer is always the one of
/// the body (done or failed), never an error given while the body can still commit; then the lock is freed.
const kContinueServeTimeout = Duration(seconds: 30);

/// Longest a handover body (take/release) runs on this device, however hung the player is: room for a slow
/// apply and its put-back ([kContinueApplyTimeout] twice); then busy is freed and a late body changes nothing (F-1308).
const kContinueBodyTimeout = Duration(seconds: 25);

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

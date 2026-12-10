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

/// Longest a route works for its caller; then the lock is freed and the answer is an error, so a hung player
/// never keeps the device «busy» for good.
const kContinueServeTimeout = Duration(seconds: 20);

/// Longest a handover body (take/release) runs on this device, however hung the player is: room for a slow
/// apply and its put-back ([kContinueApplyTimeout] twice); then busy is freed and a late body changes nothing (F-1308).
const kContinueBodyTimeout = Duration(seconds: 25);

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

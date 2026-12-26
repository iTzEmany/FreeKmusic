/// Keep in sync with `version:` in pubspec.yaml.
const kAppVersion = '1.10.0';

/// `owner/name` of the GitHub repository whose releases «Controlla
/// aggiornamenti» reads. Empty = the feature is hidden.
const kReleaseRepo = 'iTzEmany/FreeKmusic';

/// How to reach whoever runs this app: an e-mail, a web address or a wiki user
/// name. Sent in the `User-Agent` of every request to the online services,
/// which is what Wikimedia and MusicBrainz ask of automated clients; with it
/// Wikimedia allows 200 requests a minute instead of 10. Empty = not sent.
/// It is public: put in it only what you are happy to show those services.
const kApiContact = 'https://github.com/iTzEmany/FreeKmusic';

/// Application key of FreeKmusic at AcoustID (public by design, D-313). The
/// user's own key never goes in the repo.
const kAcoustIdClient = 'Hsn5w6Tjwv';

/// Raw Ed25519 public key (32 bytes, base64) that desktop updates must be signed with; the
/// private half is the GitHub secret `UPDATE_SIGNING_KEY` (D-900). Public by design.
const kUpdatePublicKey = '/s006F7904IDi9qnOmexpiitxPezP7sIlBfgUE5MdQ4=';

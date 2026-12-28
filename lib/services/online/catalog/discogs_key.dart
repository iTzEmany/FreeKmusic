import '../../../core/app_log.dart';
import '../../../data/settings/jam_secret_store.dart';

/// The user's Discogs token and whether Discogs refused it, in the store of the local secrets.
class DiscogsKeyStore {
  DiscogsKeyStore(this._store);

  final JamSecretStore _store;

  /// A refused token keeps this in front; a real one is only letters.
  static const _refused = '!';

  Future<({String token, bool refused})?> read() async {
    try {
      final v = await _store.read(discogsTokenKey) ?? '';
      final refused = v.startsWith(_refused);
      final token = refused ? v.substring(1) : v;
      return token.isEmpty ? null : (token: token, refused: refused);
    } on Object catch (e, st) {
      AppLog.w('discogs key not read', e.runtimeType, st);
      return null;
    }
  }

  Future<void> save(String token, {bool refused = false}) =>
      _store.write(discogsTokenKey, '${refused ? _refused : ''}${token.trim()}');

  /// Only if [token] is still the stored one: a late answer must not mark a new key.
  Future<void> markRefused(String token) async {
    if ((await read())?.token == token) await save(token, refused: true);
  }

  Future<void> remove() => _store.write(discogsTokenKey, '');
}

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/core/daylist/mood_table.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('shipped table: 20 genres, compared without case or accents', () {
    final t = MoodTable.defaults();
    expect(t.genres.length, 20);
    expect(t.moodsOf('Jazz'), {Mood.relaxing, Mood.focus, Mood.melancholic});
    expect(t.moodsOf('LO-FI'), {Mood.relaxing, Mood.focus});
    expect(t.moodsOf('Elettronica'), t.moodsOf('elettrónica'));
  });

  test('an unknown genre has no mood', () {
    expect(MoodTable.defaults().moodsOf('Zouk'), isEmpty);
  });

  test('user changes are saved and read back, only the differences', () async {
    final t = MoodTable.defaults()
        .withMoods('Zouk', {Mood.cheerful})
        .withMoods('metal', {});
    expect(t.moodsOf('zouk'), {Mood.cheerful});
    expect(t.moodsOf('metal'), isEmpty);
    SharedPreferences.setMockInitialValues({});
    var store = await SettingsStore.open();
    await store.writeMoodTable(t);
    store = await SettingsStore.open();
    final back = store.readMoodTable();
    expect(back.moodsOf('zouk'), {Mood.cheerful});
    expect(back.moodsOf('metal'), isEmpty);
    expect(back.moodsOf('rock'), MoodTable.defaults().moodsOf('rock'));
    expect(MoodTable.defaults().toJsonString(), '{}');
  });

  test('unreadable data means the shipped table', () {
    expect(MoodTable.fromJsonString('{{').moodsOf('rock'), isNotEmpty);
  });

  test('an entry with only unknown mood names is skipped, an empty list stays «no mood»', () {
    final t = MoodTable.fromJsonString('{"rock": ["nope"], "jazz": []}');
    expect(t.moodsOf('rock'), MoodTable.defaults().moodsOf('rock'));
    expect(t.moodsOf('jazz'), isEmpty);
  });

  test('an entry saved equal to the shipped one is own, through save and load, until restored', () {
    final t = MoodTable.defaults().withMoods('punk', {Mood.energetic});
    expect(t.isOwn('punk'), isTrue);
    final back = MoodTable.fromJsonString(t.toJsonString());
    expect(back.isOwn('punk'), isTrue);
    expect(back.moodsOf('punk'), {Mood.energetic});
    final restored = back.without(['punk']);
    expect(restored.isOwn('punk'), isFalse);
    expect(restored.moodsOf('punk'), {Mood.energetic});
    expect(restored.toJsonString(), '{}');
  });

  test('settings saved by the previous version load as before; an untouched table saves empty', () {
    final t = MoodTable.fromJsonString('{"rock":["calm"],"zouk":["cheerful"]}');
    expect(t.moodsOf('rock'), {Mood.calm});
    expect([t.isOwn('rock'), t.isOwn('zouk'), t.isOwn('punk')], [true, true, false]);
    expect(t.toJsonString(), '{"rock":["calm"],"zouk":["cheerful"]}');
    expect(MoodTable.fromJsonString('{}').toJsonString(), '{}');
    expect(MoodTable.fromJsonString(null).toJsonString(), '{}');
  });
}

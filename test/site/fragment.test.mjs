import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { decodeFragment, openAppUrl, FragmentError } from '../../docs/site/fragment.js';

const gz = async (bytes) => Buffer.from(await new Response(new Blob([bytes]).stream().pipeThrough(new CompressionStream('gzip'))).arrayBuffer());
const b64u = (b) => b.toString('base64url');
const enc = async (text) => b64u(await gz(Buffer.from(text, 'utf8')));
const ID1 = 'dQw4w9WgXcQ', ID2 = 'a-b_c1234Zz';

test('roundtrip, with and without padding and leading #', async () => {
  const f = await enc(`FK1\np\nÈ Mix ✓\n${ID1}${ID2}`);
  const want = { kind: 'p', title: 'È Mix ✓', rows: [ID1, ID2] };
  assert.deepEqual(await decodeFragment(f), want);
  assert.deepEqual(await decodeFragment('#' + f), want);
  assert.deepEqual(await decodeFragment(f + '='.repeat((4 - (f.length % 4)) % 4)), want);
});

test('rejects invalid payloads', async () => {
  for (const t of [
    `FK3\nt\nx\n${ID1}`, `FK1\nx\nx\n${ID1}`, `FK1\nt\n\n${ID1}`, `FK1\nt\n  \n${ID1}`, `FK1\nt\n${'x'.repeat(121)}\n${ID1}`, `FK1\nt\nx\n${ID1.slice(0, 5)}\n${ID1.slice(5)}`, `FK1\nt\nx\n${ID1}abc`,
    `FK1\nt\nx\n`, `FK1\nt\nx\nabc!efghijk`, `FK1\nt\nx\n${ID1}\nextra`,
    `FK1\np\nx\n${ID1.repeat(51)}`, `FK1\nt\nx\n${ID1}${ID2}`, // a track link holds exactly one row
  ]) await assert.rejects(decodeFragment(await enc(t)), t);
  await assert.doesNotReject(decodeFragment(await enc(`FK1\np\nx\n${ID1.repeat(50)}`)));
});

test('FK2: id and search rows; empty, long and malformed rows are rejected', async () => {
  assert.deepEqual(await decodeFragment(await enc(`FK2\np\nMix\n${ID1}\n~Oasis\tWonderwall\n~\tSolo`)), { kind: 'p', title: 'Mix', rows: [ID1, { artist: 'Oasis', title: 'Wonderwall' }, { artist: '', title: 'Solo' }] });
  for (const t of [`${ID1}\n`, `\n${ID1}`, `~A\t${'x'.repeat(81)}`, `~${'A'.repeat(61)}\tx`, '~A\t ', '~Ax', 'not an id', Array(51).fill('~A\tB').join('\n')])
    await assert.rejects(decodeFragment(await enc(`FK2\nt\nT\n${t}`)), t);
});

test('rejects corrupt, truncated, oversized and non-utf8 input', async () => {
  const f = await enc(`FK1\nt\nx\n${ID1}`);
  for (const bad of ['', '#', 'a', '!!!', f.slice(0, f.length - 6), f.slice(0, 8), 'A'.repeat(40)])
    await assert.rejects(decodeFragment(bad), bad);
  await assert.rejects(decodeFragment(b64u(await gz(Buffer.alloc(70000, 65)))));
  await assert.rejects(decodeFragment(b64u(await gz(Buffer.from([0x46, 0x4b, 0x31, 0x0a, 0xff, 0xfe, 0x0a, 0x0a])))));
  // A leading BOM must not be stripped silently: Dart rejects it too.
  await assert.rejects(decodeFragment(b64u(await gz(Buffer.from(`\ufeffFK1\nt\nx\n${ID1}`, 'utf8')))));
});

test('title limit counts code points; kind is exactly one of t, a, p', async () => {
  for (const t of ['x'.repeat(120), '🎵'.repeat(61), '🎵'.repeat(120)]) await assert.doesNotReject(decodeFragment(await enc(`FK1\nt\n${t}\n${ID1}`)));
  for (const t of ['🎵'.repeat(121), 'x'.repeat(121)]) await assert.rejects(decodeFragment(await enc(`FK1\nt\n${t}\n${ID1}`)));
  for (const k of ['ta', 't ', '', 'T']) await assert.rejects(decodeFragment(await enc(`FK1\n${k}\nx\n${ID1}`)), k);
  await assert.rejects(decodeFragment(b64u(await gz(Buffer.concat([Buffer.from('FK1\nt\nab'), Buffer.from([0xff]), Buffer.from(`\n${ID1}`)])))));
});

test('malformed base64url wrapper and 64 KB boundary', async () => {
  const f = await enc(`FK1\nt\nx\n${ID1}`);
  for (const bad of ['##' + f, f + '!', f + '===', f + '%3D', f + '?x=1', f + ' x']) await assert.rejects(decodeFragment(bad), bad);
  // Neither payload is valid; only the reason tells the limit apart.
  await assert.rejects(decodeFragment(b64u(await gz(Buffer.alloc(65536, 65)))), /header/);
  await assert.rejects(decodeFragment(b64u(await gz(Buffer.alloc(65537, 65)))), /too big/);
});

test('errors are typed, bomb of ~200 MB is cut quickly', async () => {
  await assert.rejects(decodeFragment('!!!'), FragmentError);
  await assert.rejects(decodeFragment('AAAA'), FragmentError);
  const bomb = b64u(await gz(Buffer.alloc(200 * 1024 * 1024, 65)));
  const t0 = Date.now();
  await assert.rejects(decodeFragment(bomb), FragmentError);
  assert.ok(Date.now() - t0 < 2000, 'bomb took too long');
});

test('openAppUrl: intent on Android, null elsewhere or with odd characters', () => {
  const ua = 'Mozilla/5.0 (Linux; Android 14; Pixel 8)';
  const u = openAppUrl('#abc-_=', ua);
  assert.ok(u.startsWith('intent://itzemany.github.io/FreeKmusic/#abc-_=#Intent;scheme=https;package=com.freekmusic.player;'));
  assert.ok(u.endsWith(';S.browser_fallback_url=' + encodeURIComponent('https://github.com/iTzEmany/FreeKmusic/releases/latest') + ';end'));
  assert.equal(openAppUrl('#abc', 'Mozilla/5.0 (X11; Linux x86_64)'), null);
  for (const bad of ['#a;b', '#a#Intent', '#a b', '#', '']) assert.equal(openAppUrl(bad, ua), null, bad);
});

test('shared vectors (positive and negative)', () => {
  const v = JSON.parse(readFileSync(new URL('../services/share/fragment_vectors.json', import.meta.url), 'utf8'));
  assert.ok(v.length > 0);
  return Promise.all(v.map(async (c) => {
    if (c.error) await assert.rejects(decodeFragment(c.fragment), c.name);
    else assert.deepEqual(await decodeFragment(c.fragment), { kind: c.kind, title: c.title, rows: c.rows ?? c.ids });
  }));
});

const fk3 = (...rows) => `FK3\np\nMix\n${rows.join('\n')}`;
const R3 = (id, sec, artist, title) => [id, sec, artist, title].join('\t');

test('FK3: id and search rows with metadata', async () => {
  const got = await decodeFragment(await enc(fk3(R3(ID1, '221', 'Oasis', 'Wonderwall'), R3(ID2, '', '', ''), R3('~', '0', 'A', '🎵 Solo'), R3('~', '86400', '', 'T'))));
  assert.deepEqual(got.rows, [
    { id: ID1, artist: 'Oasis', title: 'Wonderwall', seconds: 221 },
    { id: ID2, artist: '', title: '', seconds: null },
    { id: null, artist: 'A', title: '🎵 Solo', seconds: 0 },
    { id: null, artist: '', title: 'T', seconds: 86400 },
  ]);
  for (const t of [R3(ID1, '', 'a'.repeat(60), 'b'.repeat(80)), R3(ID1, '', '🎵'.repeat(60), '🎵'.repeat(80))]) await assert.doesNotReject(decodeFragment(await enc(fk3(t))));
  await assert.doesNotReject(decodeFragment(await enc(fk3(...Array(50).fill(R3(ID1, '1', '', ''))))));
});

test('FK3: hostile payloads are rejected', async () => {
  const bad = [
    [ID1], [ID1 + '\t1\ta'], [R3(ID1, '1', 'a', 'b') + '\tx'], [R3(ID1, '1', 'a', 'b') + '\t'],
    [R3(ID1, '86401', '', '')], [R3(ID1, '-1', '', '')], [R3(ID1, '1.5', '', '')], [R3(ID1, '1e3', '', '')], [R3(ID1, ' 1', '', '')], [R3(ID1, '٣', '', '')], [R3(ID1, '9'.repeat(30), '', '')], [R3(ID1, '+1', '', '')],
    [R3(ID1.slice(1), '', '', '')], [R3(ID1 + 'a', '', '', '')], [R3('', '', '', '')], [R3('~~', '', '', '')], [R3('a b c d e f', '', '', '')],
    [R3(ID1, '', 'a'.repeat(61), '')], [R3(ID1, '', '', 'b'.repeat(81))], [R3(ID1, '', '🎵'.repeat(61), '')], [R3('~', '', 'A', '')], [R3('~', '', 'A', '  ')],
    [R3(ID1, '', '', '') + '\n'], [''], ['\n' + R3(ID1, '', '', '')], Array(51).fill(R3(ID1, '', '', '')),
  ];
  for (const rows of bad) await assert.rejects(decodeFragment(await enc(fk3(...rows))), FragmentError, JSON.stringify(rows).slice(0, 80));
  for (const t of ['FK3\nx\nMix\n' + R3(ID1, '', '', ''), 'FK3\np\n\n' + R3(ID1, '', '', ''), 'FK3\np\n' + 'x'.repeat(121) + '\n' + R3(ID1, '', '', ''), 'FK3\np\nMix', 'FK4\np\nMix\n' + R3(ID1, '', '', '')])
    await assert.rejects(decodeFragment(await enc(t)), FragmentError, t);
  // 64 KB limit on an otherwise well-formed FK3 payload
  const head = 'FK3\np\nMix\n' + R3(ID1, '', '', '');
  await assert.rejects(decodeFragment(await enc(head + '\n' + 'x'.repeat(65537))), /too big/);
});

test('FK1/FK2 keep their shape (no seconds key)', async () => {
  const r = await decodeFragment(await enc(`FK2\np\nMix\n${ID1}\n~A\tB`));
  assert.ok(r.rows.every((x) => typeof x === 'string' || !('seconds' in x)));
});

test('the page offers «Ho già l’app: aprila» outside Android, copying the link, with a status line', () => {
  const html = readFileSync(new URL('../../docs/site/index.html', import.meta.url), 'utf8');
  assert.match(html, /Ho già l\\u2019app: aprila/);
  assert.match(html, /Link copiato: incollalo nella ricerca di FreeKmusic\./);
  assert.match(html, /setAttribute\('role', 'status'\)/);
  assert.match(html, /navigator\.clipboard\.writeText\(location\.href\)/);
});

test('titles and artists lose control, bidi and zero-width characters; a title left empty is refused', async () => {
  const r = await decodeFragment(await enc(`FK3\np\n\u202EMix\u200B\n${R3(ID1, '', 'A\u200Bb', 'T\u0007x')}\n${R3('~', '', '\u202Ea', 'Z\u200Fz')}`));
  assert.equal(r.title, 'Mix');
  assert.deepEqual(r.rows.map((x) => [x.artist, x.title]), [['Ab', 'Tx'], ['a', 'Zz']]);
  assert.equal((await decodeFragment(await enc(`FK3\np\nMix\n${R3(ID1, '', '👨\u200D👩', '')}`))).rows[0].artist, '👨\u200D👩');
  for (const t of [`FK1\np\n\u200B\n${ID1}`, `FK2\np\nMix\n~A\t\u200B`, fk3(R3('~', '', 'A', '\u200B\u202E'))]) await assert.rejects(decodeFragment(await enc(t)), FragmentError, t);
});

test('the page shows the new list when the address changes inside the tab', () => {
  const html = readFileSync(new URL('../../docs/site/index.html', import.meta.url), 'utf8');
  assert.match(html, /addEventListener\('hashchange', \(\) => location\.reload\(\)\)/);
});

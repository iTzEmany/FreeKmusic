import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart' show kInputDebounce;
import '../../core/platform.dart' show isDesktop;
import '../../core/theme/cc_colors.dart';

extension CcContext on BuildContext {
  CcColors get cc => Theme.of(this).extension<CcColors>() ?? CcColors.notte;

  /// The dock's height under the page (MediaQuery.padding.bottom, which the
  /// shell's extendBody Scaffold sets): the end padding of every scrollable.
  double get dockInset => MediaQuery.paddingOf(this).bottom;

  /// The window's width: inside a tab the shell gives MediaQuery the page's own.
  double get windowWidth => MediaQuery.sizeOf(Navigator.maybeOf(this, rootNavigator: true)?.context ?? this).width;
}

extension DockPadding on EdgeInsets {
  /// This padding with the dock's height added at the bottom.
  EdgeInsets withDock(BuildContext context) =>
      copyWith(bottom: bottom + context.dockInset);
}

/// Radii, spacing and sizes shared by every screen.
abstract final class CcDims {
  static const rList = 4.0; // covers in lists, tags
  static const rGrid = 8.0; // grid covers, tiles, menus, snackbars
  static const rCard = 12.0; // mini-player, cards
  static const rSheet = 16.0; // top edge of sheets and dialogs
  static const rPanel = 24.0; // the player panels, sheet or docked
  static const margin = 16.0;

  /// «Filo e perla»: the played arc of the small rings and of the player's.
  static const ringStroke = 2.0;
  static const playerRingStroke = 3.0;
  static const playerRingInset = 8.0; // ring radius from the player ring edge

  /// Measures shared by every screen (D-1141).
  static const pageTitle = 24.0; // tab and page titles, see [ccPageTitle]
  static const rowCover = 48.0; // cover in a list row
  static const rowCoverRadius = rList;
  static const chipRadius = rGrid; // filters and selectors
  static const shelfCard = 128.0; // card of a horizontal shelf
  static const listWidth = 960.0; // widest a list page gets; grids: PageFrame.maxWidth

  /// Spacing scale (D-23).
  static const gap4 = 4.0;
  static const gap8 = 8.0;
  static const gap12 = 12.0;
  static const gap16 = 16.0;
  static const gap24 = 24.0;
  static const gap32 = 32.0;

  /// Off-scale gaps: values that repeat in dense rows, chips and tiles (3+
  /// uses each); anything rarer stays a literal in no_stray_dims_test.dart.
  static const gap2 = 2.0;
  static const gap6 = 6.0;
  static const gap10 = 10.0;
  static const gap14 = 14.0;
  static const gap18 = 18.0;
  static const gap20 = 20.0;
  static const gap48 = 48.0;
  static const shortViewport = 240.0; // below it (times the text scale) a page's fixed top scrolls
  static const highlightBars = 72.0; // day bars of the Home month

  /// Ranking rows and hero of the statistics (fase 255).
  static const rankImage = 48.0;
  static const rankImageLead = 72.0;
  static const rankImageSmall = 40.0;
  static const rankNumber = 22.0;
  static const rankBar = 3.0;
  static const rankRow = 60.0;
  static const rankRowSmall = 56.0;
  static const rankRowLead = 96.0;
  static const rankValues = 64.0;
  static const heroHeight = 272.0;
  static const heroHeightSmall = 132.0;
  static const heroHeightWide = 400.0;
  static const statsBars = 128.0; // the plot and stubs, the axis text goes below
  static const statsGridAlpha = 0.14; // the scale lines behind them
  static const statsFactLabel = 112.0;
  /// Body width from which the statistics take two columns (times the text scale).
  static const statsTwoColumns = 720.0;

  /// Space between two blocks (24 dp phone, 32 px desktop); each block puts
  /// half of it above and half below, so the gap is the same on both sides.
  static double get blockGap => isDesktop ? gap32 : gap24;
  static double get blockPad => blockGap / 2;

  /// Fixed height of a section header, with or without its action.
  static const sectionHeaderHeight = 48.0;

  /// Off-scale radii: pills and hairline bars.
  static const rPill = 999.0;
  static const rBar = 2.0;
  static const rHair = 1.0;
  static const rChip = 6.0; // small chips, badges, thumbnails

  static const miniPlayerHeight = 64.0;
  static const dockRadius = 28.0;
  static const dockMargin = 12.0;
  static const dockBottom = 16.0;
  static const bottomBarHeight = 56.0;
  static const desktopPlayerBarHeight = 80.0;
  static const sidebarWidth = 240.0;
  static const sidebarCollapsedWidth = 72.0;
  static const sidePanelWidth = 320.0;

  /// Search on the computer: from this width the section buttons and the field
  /// share one row.
  static const searchOneRow = 760.0;
  static const searchSwitch = 440.0;
  static const searchField = 600.0;
  static const wideBreakpoint = 840.0;

  /// The shell with sidebar and player bar: a computer keeps it in a smaller window.
  static double get shellBreakpoint => isDesktop ? 600 : wideBreakpoint;

  /// From this window width the sidebar has room for its labels.
  static const sidebarBreakpoint = 1000.0;

  /// A page with this much room takes its wide layout, whatever the window.
  static const pageWide = 640.0;

  /// The least a page keeps beside the right panel; with less the panel covers it.
  static const pageMin = 560.0;

  /// Widest a bottom sheet or a centred form gets.
  static const sheetMaxWidth = 560.0;

  /// Tablets, unfolded foldables and wide windows: the right panel opens by
  /// itself and is wider, and grids and shelves hold more.
  static const xlBreakpoint = 1200.0;
  static const sidePanelWidthXl = 360.0;
}

/// Text over a picture: the same light on a dark scrim in every theme.
abstract final class CcOnPicture {
  static final text = CcColors.notte.text;
  static final onText = CcColors.notte.onAccent;
  static final scrim = CcColors.notte.bg.withValues(alpha: 0.65);

  /// Lighter, for the low Home picture; still 4.5:1 for [text] over white.
  static final scrimLight = CcColors.notte.bg.withValues(alpha: 0.6);
}

/// The one motion scale (D-23): press 120, enter 180, sheet 250, page/hero 320
/// ms; ease-out-cubic in, ease-in-cubic out. Durations go through [ccDuration]
/// (zero with «Riduci animazioni»).
abstract final class CcMotion {
  static const press = Duration(milliseconds: 120);
  static const enter = Duration(milliseconds: 180);
  static const sheet = Duration(milliseconds: 250);
  static const page = Duration(milliseconds: 320);
  static const skeletonDelay = Duration(milliseconds: 150); // skeletons appear only after this
  static const curveIn = Curves.easeOutCubic;
  static const curveOut = Curves.easeInCubic;

  /// Delay between rows that come in one after the other (not a duration of
  /// the scale).
  static const stagger = Duration(milliseconds: 20);
  static const staggered = 12;
}

/// Waits and loops that are not movement: they keep their value whatever the
/// motion scale says.
abstract final class CcTiming {
  static const debounce = kInputDebounce;
  /// The rays' loading wave: a cached analysis arrives well before it.
  static const spectrumWaveAfter = Duration(milliseconds: 300);
  static const radioDebounce = Duration(milliseconds: 400);
  static const afterRefresh = Duration(milliseconds: 400);
  static const poll = Duration(milliseconds: 500);
  static const avatarPulse = Duration(milliseconds: 1200);
  static const coverSpin = Duration(seconds: 30);

  /// One-second clock tick (countdowns, retry) and the slower 3 s refresh.
  static const tick = Duration(seconds: 1);
  static const slowTick = Duration(seconds: 3);

  /// Queue drag: wait before going back to the live list (> 250 ms Flutter drop animation).
  static const dropSettle = Duration(milliseconds: 400);

  /// Snackbar: Material default for plain text; shorter with an action (a
  /// snackbar with an action would otherwise never time out).
  static const msg = Duration(seconds: 4);
  static const msgAction = Duration(seconds: 3);

  /// [persist] snackbars (undo, «Ascolta»…): longer, but every snackbar closes by itself (D-541).
  static const msgLong = Duration(seconds: 5);

  /// How long the setting reached from the search stays lit.
  static const highlight = Duration(milliseconds: 2700);
}

/// The ground under a station's logo, in every theme: a transparent logo must not show a dark corner.
const ccLogoGround = Color(0xFFF2EEF9);

Duration ccDuration(BuildContext context, Duration d) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;

const _figtree = 'Figtree';
const _unbounded = 'Unbounded';

/// Both families are variable fonts: weight goes in `fontWeight` (so the
/// engine doesn't fake-bold) and in `fontVariations` (so the axis moves).
TextStyle ccStyle(
  String family,
  double size,
  int weight, {
  required Color color,
  double? height,
  bool tabular = false,
}) => TextStyle(
  fontFamily: family,
  fontSize: size,
  fontWeight: FontWeight.values[(weight ~/ 100) - 1],
  fontVariations: [FontVariation.weight(weight.toDouble())],
  color: color,
  height: height,
  fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
);

/// The only place a size is set outside [buildTextTheme]: sizes that follow
/// a widget's own size (monograms) or a fit-to-width factor.
extension CcTextStyle on TextStyle {
  TextStyle sized(double size) => copyWith(fontSize: size);
}

/// The page title, a style of its own: `titleMedium` stays for dialogs and sections.
TextStyle ccPageTitle(CcColors c) =>
    ccStyle(_figtree, CcDims.pageTitle, 800, color: c.text, height: 1.15);

TextTheme buildTextTheme(CcColors c) => TextTheme(
  displaySmall: ccStyle(_unbounded, 28, 700, color: c.text, height: 1.1),
  headlineSmall: ccStyle(_unbounded, 20, 600, color: c.text),
  titleLarge: ccStyle(_figtree, 22, 700, color: c.text),
  titleMedium: ccStyle(_figtree, 18, 700, color: c.text),
  titleSmall: ccStyle(_figtree, 14, 700, color: c.text),
  bodyLarge: ccStyle(_figtree, 15, 600, color: c.text),
  bodyMedium: ccStyle(_figtree, 13, 400, color: c.textMuted),
  bodySmall: ccStyle(_figtree, 12, 400, color: c.textMuted),
  labelLarge: ccStyle(_figtree, 14, 700, color: c.text),
  labelMedium: ccStyle(_figtree, 12, 600, color: c.textMuted),
  labelSmall: ccStyle(_figtree, 12, 500, color: c.textMuted, tabular: true),
);

/// Destructive actions (F-708, D-887): a deep red on light themes and a light red on dark ones, so it
/// stays apart from a red accent (1.4:1 or more against it) and reads at 4.5:1 on the page; screens add an icon.
extension DangerColor on CcColors {
  Color get danger => isLight ? const Color(0xFF8E1020) : const Color(0xFFFF9AA8);
}

/// The History calendar: a day's fill and number by how much was heard (level 1-4). Fixed pairs, light or
/// dark by the theme's background, so the number reads at 4.5:1 on any theme.
extension CalendarHeat on CcColors {
  ({Color fill, Color text}) heat(int level) => (isLight ? _heatLight : _heatDark)[level - 1];
}

const _heatDark = [
  (fill: Color(0xFF2A2140), text: Color(0xFFF4F0FA)),
  (fill: Color(0xFF44307A), text: Color(0xFFF4F0FA)),
  (fill: Color(0xFF7A4BD0), text: Color(0xFFFFFFFF)),
  (fill: Color(0xFFA06BFF), text: Color(0xFF12081F)),
];

const _heatLight = [
  (fill: Color(0xFFE1D3FA), text: Color(0xFF1B1427)),
  (fill: Color(0xFFC7ADF5), text: Color(0xFF1B1427)),
  (fill: Color(0xFF9B73EA), text: Color(0xFF1B1427)),
  (fill: Color(0xFF6A35D8), text: Color(0xFFFFFFFF)),
];

/// Now Playing colours that must read on the cover-tinted page (F-1415): derived from the text
/// colour, so they follow a dark or yellow tint instead of a fixed grey.
extension NowPlayingColors on CcColors {
  /// Unplayed part of the seek bar: needs 3:1 on the page.
  Color get npTrack => text.withValues(alpha: 0.6);

  /// Times and other secondary text: needs 4.5:1 on the page.
  Color get npSecondary => Color.lerp(textMuted, text, 0.4)!;
}

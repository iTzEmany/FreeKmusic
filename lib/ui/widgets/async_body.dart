import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../theme/tokens.dart';
import 'error_state.dart';
import 'skeleton.dart';

/// Loading / empty / error / data for an [AsyncValue]. Error: «Riprova» when
/// [onRetry] is given; the exception goes to `AppLog` (via `LoadError`, once).
/// A failed refresh keeps the data already on screen (and is logged once).
class AsyncBody<T> extends StatefulWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.data,
    this.isEmpty,
    this.empty,
    this.onRetry,
    this.loading,
    this.errorMessage,
    this.rowHeight,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;

  /// With [empty]: when true on the loaded data, [empty] is shown instead.
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final VoidCallback? onRetry;

  /// Replaces the default row skeleton (e.g. a thin linear bar).
  final Widget? loading;

  /// Replaces the default `loadFailed` text.
  final String? errorMessage;

  /// Height of the real rows, for the default row skeleton.
  final double? rowHeight;

  @override
  State<AsyncBody<T>> createState() => _AsyncBodyState<T>();
}

class _AsyncBodyState<T> extends State<AsyncBody<T>> {
  /// A dependency changed (not a refresh or a retry): the data on screen
  /// answers the old question, so a failure of the new one is shown.
  bool _otherQuery = false;

  @override
  void initState() {
    super.initState();
    _logStale(null);
  }

  @override
  void didUpdateWidget(AsyncBody<T> old) {
    super.didUpdateWidget(old);
    final v = widget.value;
    if (v.isReloading && !old.value.isLoading && !old.value.hasError) {
      _otherQuery = true;
    } else if (!v.isLoading && !v.hasError) {
      _otherQuery = false;
    }
    _logStale(old.value);
  }

  /// The error hidden behind the old data (not while a retry is running).
  void _logStale(AsyncValue<T>? old) {
    final v = widget.value;
    if (_otherQuery || !v.hasError || !v.hasValue || v.isLoading) return;
    if (old != null && !old.isLoading && old.error == v.error) return;
    AppLog.e('load failed', v.error, v.stackTrace);
  }

  @override
  Widget build(BuildContext context) => widget.value.when(
    skipError: !_otherQuery,
    // Riverpod's automatic retry of a failed refresh is a «reload».
    skipLoadingOnReload: !_otherQuery && widget.value.hasValue && widget.value.hasError,
    loading: () => widget.loading ?? RowsLoading(rowHeight: widget.rowHeight),
    error: (e, st) =>
        LoadError(e, st, onRetry: widget.onRetry, message: widget.errorMessage),
    data: (d) => widget.empty != null && (widget.isEmpty?.call(d) ?? false)
        ? widget.empty!
        : widget.data(d),
  );
}

/// [AsyncBody] for a sliver list: the error is a fixed-height box, the
/// loading and data slivers are the caller's (so a list keeps its element
/// across loading and data).
class SliverAsyncBody<T> extends StatelessWidget {
  const SliverAsyncBody({
    super.key,
    required this.value,
    required this.data,
    this.loading,
    this.onRetry,
    this.errorHeight = 240,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget? loading;
  final VoidCallback? onRetry;
  final double errorHeight;

  @override
  Widget build(BuildContext context) => value.when(
    loading: () =>
        loading ?? const SliverToBoxAdapter(child: Skeleton.list()),
    error: (e, st) => SliverToBoxAdapter(
      child: SizedBox(
        height: errorHeight,
        child: LoadError(e, st, onRetry: onRetry),
      ),
    ),
    data: data,
  );
}

/// The states of a list inside a scroll view: [data]'s slivers, or one that fills
/// what is left (loading, error, [empty]) and scrolls when it does not fit.
List<Widget> sliverStates<T>({
  required AsyncValue<T> value,
  required List<Widget> Function(T data) data,
  required bool Function(T data) isEmpty,
  required Widget Function() empty,
  required VoidCallback onRetry,
}) {
  final shown = value.value;
  if (shown != null && !isEmpty(shown)) {
    // Draws nothing: it logs a failed refresh hidden behind the data, as on any page.
    final log = AsyncBody<T>(value: value, loading: const SizedBox.shrink(), data: (_) => const SizedBox.shrink());
    return [SliverToBoxAdapter(child: log), ...data(shown)];
  }
  return [
    SliverFillRemaining(
      hasScrollBody: false,
      child: AsyncBody<T>(
        value: value,
        onRetry: onRetry,
        isEmpty: isEmpty,
        empty: empty(),
        // A fixed height: the fill asks for one, the skeleton cannot tell its own.
        loading: const SizedBox(height: CcDims.shortViewport, child: RowsLoading()),
        data: (_) => const SizedBox.shrink(),
      ),
    ),
  ];
}

/// Row skeleton, shown only if the data takes longer than
/// [CcMotion.skeletonDelay] (a fast screen never flashes it). Clipped at the
/// bottom when the height is bounded, natural height (8 rows) when unbounded
/// (e.g. inside a sheet). [rowHeight]: the height of the real rows.
class RowsLoading extends StatefulWidget {
  const RowsLoading({super.key, this.rowHeight});

  final double? rowHeight;

  @override
  State<RowsLoading> createState() => _RowsLoadingState();
}

class _RowsLoadingState extends State<RowsLoading> {
  late final Timer _timer;
  bool _late = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(CcMotion.skeletonDelay, () => setState(() => _late = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_late) return const SizedBox.shrink();
    final rows = Skeleton.list(rowHeight: widget.rowHeight);
    return LayoutBuilder(
      builder: (context, box) => box.hasBoundedHeight
          ? ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: rows,
              ),
            )
          : rows,
    );
  }
}

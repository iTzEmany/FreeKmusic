import 'package:material_ui/material_ui.dart';

import '../../core/app_log.dart';
import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';

/// Friendly failure view. The exception itself goes to `AppLog`, never here.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.icon,
    this.help,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String message;
  final VoidCallback? onRetry;
  final IconData? icon;
  final String? help, secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          CcDims.margin,
          CcDims.gap24,
          CcDims.margin,
          0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 32, color: context.cc.textMuted),
              const SizedBox(height: CcDims.gap8),
            ],
            Text(message, style: Theme.of(context).textTheme.titleSmall),
            if (help != null) ...[
              const SizedBox(height: CcDims.gap4),
              Text(help!, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: CcDims.gap16),
              FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
            ],
            if (secondaryLabel != null) ...[
              const SizedBox(height: CcDims.gap8),
              OutlinedButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// [ErrorState] that logs its exception once, when it first appears (not on
/// every rebuild, so it is safe to build from `build`).
class LoadError extends StatefulWidget {
  const LoadError(
    this.error,
    this.stack, {
    super.key,
    this.onRetry,
    this.message,
    this.icon,
    this.help,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData? icon;
  final String? help, secondaryLabel;
  final VoidCallback? onSecondary;

  final Object error;
  final StackTrace stack;
  final VoidCallback? onRetry;
  final String? message;

  @override
  State<LoadError> createState() => _LoadErrorState();
}

class _LoadErrorState extends State<LoadError> {
  @override
  void initState() {
    super.initState();
    AppLog.e('load failed', widget.error, widget.stack);
  }

  @override
  void didUpdateWidget(LoadError old) {
    super.didUpdateWidget(old);
    if (widget.error != old.error) {
      AppLog.e('load failed', widget.error, widget.stack);
    }
  }

  @override
  Widget build(BuildContext context) => ErrorState(
    message: widget.message ?? context.l10n.loadFailed,
    onRetry: widget.onRetry,
    icon: widget.icon,
    help: widget.help,
    secondaryLabel: widget.secondaryLabel,
    onSecondary: widget.onSecondary,
  );
}

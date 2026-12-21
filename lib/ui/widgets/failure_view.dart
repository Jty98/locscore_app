import 'package:flutter/material.dart';

import '../../core/error/failure.dart';

/// 오류 문구 + 다시 시도.
class FailureView extends StatelessWidget {
  const FailureView({super.key, required this.error, this.onRetry, this.onBack});

  final Object error;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final f = error is Failure ? error as Failure : const UnknownFailure();
    final retryable = f is NetworkFailure || f is ServerNotReadyFailure || f is UnknownFailure || f is BadInputFailure;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(f is NotFoundFailure ? Icons.location_off_outlined : Icons.cloud_off_outlined,
              size: 40, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(f.message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          Wrap(spacing: 8, children: [
            if (onBack != null) OutlinedButton(onPressed: onBack, child: const Text('다른 자리 찾기')),
            if (retryable && onRetry != null) FilledButton(onPressed: onRetry, child: const Text('다시 시도')),
          ]),
        ]),
      ),
    );
  }
}

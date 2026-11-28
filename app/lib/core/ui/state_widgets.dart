import 'package:flutter/material.dart';

class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.onRetry,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: compact ? 32 : 64,
          color: Theme.of(context).colorScheme.primary,
        ),
        SizedBox(height: compact ? 8 : 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: compact ? 16 : 18),
        ),
        if (message != null) ...[
          const SizedBox(height: 8),
          Text(message!, textAlign: TextAlign.center),
        ],
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ],
    );

    if (compact) {
      return Padding(padding: const EdgeInsets.all(16), child: content);
    }
    return Center(
      child: Padding(padding: const EdgeInsets.all(24), child: content),
    );
  }
}

class InlineError extends StatelessWidget {
  const InlineError({super.key, required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      leading: const Icon(Icons.error_outline),
      content: Text(message ?? 'Impossible de charger les données.'),
      actions: [TextButton(onPressed: onRetry, child: const Text('Réessayer'))],
    );
  }
}

class CardSkeletonList extends StatelessWidget {
  const CardSkeletonList({super.key, this.count = 5});

  final int count;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: double.infinity, height: 16, color: color),
              const SizedBox(height: 12),
              Container(
                width: MediaQuery.sizeOf(context).width * 0.55,
                height: 12,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status chip with an explicit semantics label for screen readers.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.semanticLabel,
    this.avatar,
  });

  final String label;
  final String? semanticLabel;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? 'Statut : $label',
      child: Chip(label: Text(label), avatar: avatar),
    );
  }
}

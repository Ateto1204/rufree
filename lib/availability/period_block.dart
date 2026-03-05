import 'package:flutter/material.dart';

class PeriodBlock extends StatelessWidget {
  const PeriodBlock({
    super.key,
    required this.userLabel,
    required this.isMe,
    required this.location,
    required this.start,
    required this.end,
  });

  final String userLabel;
  final bool isMe;
  final String location;
  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = isMe ? scheme.primary : scheme.tertiary;
    final background =
        isMe ? scheme.primaryContainer : scheme.surfaceContainerHigh;
    final onBackground = isMe ? scheme.onPrimaryContainer : scheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            userLabel,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: onBackground),
          ),
          const SizedBox(height: 2),
          Text(
            '${_formatTime24h(start)}–${_formatTime24h(end)}',
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: onBackground),
          ),
          const SizedBox(height: 2),
          Text(
            location,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: onBackground),
          ),
        ],
      ),
    );
  }
}

String _formatTime24h(DateTime value) {
  final h = value.hour.toString().padLeft(2, '0');
  final m = value.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

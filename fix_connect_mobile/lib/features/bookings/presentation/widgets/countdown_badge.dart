import 'dart:async';

import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Live countdown pill showing how much time remains before a booking
/// automatically cancels (24h for artisan quote, 24h for customer response).
class BookingCountdownBadge extends StatefulWidget {
  final DateTime deadline;
  final String prefix;
  final bool compact;

  const BookingCountdownBadge({
    super.key,
    required this.deadline,
    required this.prefix,
    this.compact = false,
  });

  @override
  State<BookingCountdownBadge> createState() => _BookingCountdownBadgeState();
}

class _BookingCountdownBadgeState extends State<BookingCountdownBadge> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.deadline.difference(DateTime.now());
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant BookingCountdownBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deadline != widget.deadline) {
      _remaining = widget.deadline.difference(DateTime.now());
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final next = widget.deadline.difference(DateTime.now());
      setState(() => _remaining = next);
      if (next.isNegative) {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatRemaining(Duration d) {
    if (d.isNegative || d.inSeconds <= 0) return 'Expired';
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    final secs = d.inSeconds.remainder(60);
    if (hours > 0) return '${hours}h ${mins}m';
    if (mins > 0) return '${mins}m ${secs}s';
    return '${secs}s';
  }

  @override
  Widget build(BuildContext context) {
    final isExpired = _remaining.isNegative || _remaining.inSeconds <= 0;
    final isUrgent = isExpired || _remaining.inHours < 2;
    final color = isUrgent ? AppColors.error : const Color(0xFFF59E0B);
    final label = isExpired
        ? 'Expired — auto-cancelling'
        : '${widget.prefix} ${_formatRemaining(_remaining)}';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 8 : 12,
        vertical: widget.compact ? 4 : 8,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(widget.compact ? 8 : 12),
      ),
      child: Row(
        mainAxisSize: widget.compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Icon(
            Icons.timer_outlined,
            size: widget.compact ? 12 : 16,
            color: color,
          ),
          SizedBox(width: widget.compact ? 4 : 8),
          Flexible(
            child: Text(
              label,
              style:
                  (widget.compact
                          ? AppTextStyles.bodySmallMedium(color: color)
                          : AppTextStyles.bodySmallSemibold(color: color)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

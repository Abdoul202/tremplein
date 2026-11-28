import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/state_widgets.dart';
import '../../domain/entities/application.dart';

/// Application status chip with a reinforcing icon for decision statuses,
/// so meaning is never carried by color alone.
class ApplicationStatusChip extends StatelessWidget {
  const ApplicationStatusChip({required this.status, super.key});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final Widget? avatar = switch (status) {
      ApplicationStatus.accepted => Icon(
        Icons.check_circle_outline,
        size: 16,
        color: AppTheme.successColor,
      ),
      ApplicationStatus.rejected => Icon(
        Icons.cancel_outlined,
        size: 16,
        color: Theme.of(context).colorScheme.error,
      ),
      _ => null,
    };

    return StatusChip(label: status.label, avatar: avatar);
  }
}

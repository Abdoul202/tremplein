import 'package:flutter/material.dart';

import '../../domain/entities/application.dart';

class ApplicationStatusFilter extends StatelessWidget {
  const ApplicationStatusFilter({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final ApplicationStatus? value;
  final ValueChanged<ApplicationStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: DropdownButtonFormField<ApplicationStatus?>(
        initialValue: value,
        decoration: const InputDecoration(
          labelText: 'Filtrer par statut',
          prefixIcon: Icon(Icons.filter_list),
          border: OutlineInputBorder(),
        ),
        items: [
          const DropdownMenuItem<ApplicationStatus?>(
            value: null,
            child: Text('Tous les statuts'),
          ),
          for (final status in ApplicationStatus.values)
            DropdownMenuItem<ApplicationStatus?>(
              value: status,
              child: Text(status.label),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

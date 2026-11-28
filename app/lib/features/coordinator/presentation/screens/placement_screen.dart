import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/state_widgets.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/presentation/widgets/application_status_filter.dart';
import '../bloc/placement_bloc.dart';
import '../../domain/entities/placement.dart';

class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  void _retry() {
    context.read<PlacementBloc>().add(const PlacementRefreshed());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BlocBuilder<PlacementBloc, PlacementState>(
          buildWhen: (previous, current) => previous.filter != current.filter,
          builder: (context, state) {
            return ApplicationStatusFilter(
              value: state.filter,
              onChanged: (filter) {
                context.read<PlacementBloc>().add(
                  PlacementStatusFilterChanged(filter),
                );
              },
            );
          },
        ),
        Expanded(
          child: BlocBuilder<PlacementBloc, PlacementState>(
            builder: (context, state) {
              switch (state.status) {
                case PlacementStatus.initial:
                case PlacementStatus.loading:
                  return const CardSkeletonList(count: 4);
                case PlacementStatus.empty:
                  return StateView(
                    icon: Icons.bar_chart_outlined,
                    title: 'Aucun placement',
                    message: 'Essayez un autre statut.',
                    onRetry: _retry,
                  );
                case PlacementStatus.error:
                  return StateView(
                    icon: Icons.error_outline,
                    title: 'Chargement impossible',
                    message: state.failure?.message,
                    onRetry: _retry,
                  );
                case PlacementStatus.content:
                  return _bars(context, state.items, state.filter);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _bars(
    BuildContext context,
    List<Placement> items,
    ApplicationStatus? filter,
  ) {
    final maxCount = items.fold<int>(
      0,
      (max, item) => item.count > max ? item.count : max,
    );
    if (maxCount == 0) {
      return StateView(
        icon: Icons.bar_chart_outlined,
        title: 'Aucune donnée',
        message: 'Aucun placement à afficher pour ce filtre.',
        onRetry: _retry,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _retry();
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxBarWidth = constraints.maxWidth * 0.72;
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              final width = (item.count / maxCount * maxBarWidth).clamp(
                24.0,
                maxBarWidth,
              );
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.companyName} · ${item.status.label}',
                            ),
                          ),
                          Text('${item.count}'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: width.toDouble(),
                        height: 16,
                        decoration: BoxDecoration(
                          color: filter != null && item.status != filter
                              ? Theme.of(context).colorScheme.outlineVariant
                              : Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/state_widgets.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/presentation/widgets/application_status_filter.dart';
import '../bloc/pipeline_bloc.dart';

class PipelineScreen extends StatefulWidget {
  const PipelineScreen({super.key});

  @override
  State<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends State<PipelineScreen> {
  void _retry() {
    context.read<PipelineBloc>().add(const PipelineRefreshed());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Candidatures de votre entreprise',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => context.go('/recruiter/offers'),
                icon: const Icon(Icons.work_outline),
                label: const Text('Mes offres'),
              ),
            ],
          ),
        ),
        BlocBuilder<PipelineBloc, PipelineState>(
          buildWhen: (previous, current) => previous.filter != current.filter,
          builder: (context, state) {
            return ApplicationStatusFilter(
              value: state.filter,
              onChanged: (filter) {
                context.read<PipelineBloc>().add(
                  PipelineStatusFilterChanged(filter),
                );
              },
            );
          },
        ),
        Expanded(
          child: BlocBuilder<PipelineBloc, PipelineState>(
            builder: (context, state) {
              switch (state.status) {
                case PipelineStatus.initial:
                case PipelineStatus.loading:
                  if (state.items.isNotEmpty) {
                    return _list(context, state);
                  }
                  return const CardSkeletonList();
                case PipelineStatus.empty:
                  return StateView(
                    icon: Icons.people_outline,
                    title: 'Pipeline vide',
                    message: 'Aucune candidature ne correspond à ce filtre.',
                    onRetry: _retry,
                  );
                case PipelineStatus.error:
                  if (state.items.isEmpty) {
                    return StateView(
                      icon: Icons.error_outline,
                      title: 'Chargement impossible',
                      message: state.failure?.message,
                      onRetry: _retry,
                    );
                  }
                  return Column(
                    children: [
                      InlineError(
                        message: state.failure?.message,
                        onRetry: _retry,
                      ),
                      Expanded(child: _list(context, state)),
                    ],
                  );
                case PipelineStatus.content:
                  return _list(context, state);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, PipelineState state) {
    return RefreshIndicator(
      onRefresh: () async {
        _retry();
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: state.items.length + (state.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == state.items.length) {
            return _loadMore(state);
          }
          return _applicationCard(context, state.items[index]);
        },
      ),
    );
  }

  Widget _loadMore(PipelineState state) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: OutlinedButton(
        onPressed: () {
          context.read<PipelineBloc>().add(const PipelineLoadNextPage());
        },
        child: const Text('Charger plus'),
      ),
    );
  }

  Widget _applicationCard(BuildContext context, Application application) {
    return Card(
      child: ListTile(
        title: Text(
          application.offerTitle.isNotEmpty
              ? application.offerTitle
              : 'Candidature ${application.id.substring(0, 8)}',
        ),
        subtitle: Text(
          application.studentFullName.isNotEmpty
              ? 'Étudiant ${application.studentFullName}'
              : 'Étudiant ${application.studentId.substring(0, 8)}',
        ),
        trailing: Chip(label: Text(application.status.label)),
        onTap: () => context.go('/applications/${application.id}'),
      ),
    );
  }
}

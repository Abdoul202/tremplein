import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/state_widgets.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/presentation/widgets/application_status_filter.dart';
import '../bloc/pipeline_board_bloc.dart';
import '../bloc/pipeline_bloc.dart';
import '../../../applications/presentation/widgets/application_status_chip.dart';

enum _PipelineView { list, board }

class PipelineScreen extends StatefulWidget {
  const PipelineScreen({super.key});

  @override
  State<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends State<PipelineScreen> {
  _PipelineView _view = _PipelineView.list;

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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SegmentedButton<_PipelineView>(
            segments: const [
              ButtonSegment<_PipelineView>(
                value: _PipelineView.list,
                icon: Icon(Icons.view_list_outlined),
                label: Text('Liste'),
              ),
              ButtonSegment<_PipelineView>(
                value: _PipelineView.board,
                icon: Icon(Icons.view_kanban_outlined),
                label: Text('Colonnes'),
              ),
            ],
            selected: <_PipelineView>{_view},
            onSelectionChanged: (selection) {
              setState(() => _view = selection.first);
              if (_view == _PipelineView.board) {
                context.read<PipelineBoardBloc>().add(
                  const PipelineBoardStarted(),
                );
              }
            },
          ),
        ),
        if (_view == _PipelineView.list)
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
          child: _view == _PipelineView.list
              ? _listView(context)
              : const _PipelineBoard(),
        ),
      ],
    );
  }

  Widget _listView(BuildContext context) {
    return BlocBuilder<PipelineBloc, PipelineState>(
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
                InlineError(message: state.failure?.message, onRetry: _retry),
                Expanded(child: _list(context, state)),
              ],
            );
          case PipelineStatus.content:
            return _list(context, state);
        }
      },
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
        trailing: ApplicationStatusChip(status: application.status),
        onTap: () => context.go('/applications/${application.id}'),
      ),
    );
  }
}

class _PipelineBoard extends StatelessWidget {
  const _PipelineBoard();

  void _retry(BuildContext context) {
    context.read<PipelineBoardBloc>().add(const PipelineBoardRefreshed());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PipelineBoardBloc, PipelineBoardState>(
      builder: (context, state) {
        switch (state.status) {
          case PipelineBoardStatus.initial:
          case PipelineBoardStatus.loading:
            return const CardSkeletonList(count: 3);
          case PipelineBoardStatus.error:
            return StateView(
              icon: Icons.error_outline,
              title: 'Chargement impossible',
              message: state.failure?.message,
              onRetry: () => _retry(context),
            );
          case PipelineBoardStatus.content:
            return RefreshIndicator(
              onRefresh: () async {
                _retry(context);
                await Future<void>.delayed(const Duration(milliseconds: 300));
              },
              child: Column(
                children: [
                  if (state.truncated)
                    MaterialBanner(
                      leading: const Icon(Icons.info_outline, size: 20),
                      content: const Text(
                        'Affichage limité aux 50 dernières candidatures.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => _retry(context),
                          child: const Text('Actualiser'),
                        ),
                      ],
                    ),
                  Expanded(child: _columns(context, state)),
                ],
              ),
            );
        }
      },
    );
  }

  Widget _columns(BuildContext context, PipelineBoardState state) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: state.columns.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        final column = state.columns[index];
        return _boardColumn(context, column);
      },
    );
  }

  Widget _boardColumn(BuildContext context, PipelineBoardColumn column) {
    return SizedBox(
      width: 280,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      column.status.label,
                      style: Theme.of(context).textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Badge(
                    isLabelVisible: column.items.isNotEmpty,
                    label: Text('${column.items.length}'),
                    child: const SizedBox(width: 8),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: column.items.isEmpty
                  ? Center(
                      child: Text(
                        'Vide',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(8),
                      itemCount: column.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final application = column.items[index];
                        return _boardCard(context, application);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boardCard(BuildContext context, Application application) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => context.go('/applications/${application.id}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              application.offerTitle.isNotEmpty
                  ? application.offerTitle
                  : 'Candidature ${application.id.substring(0, 8)}',
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              application.studentFullName.isNotEmpty
                  ? 'Étudiant ${application.studentFullName}'
                  : 'Étudiant ${application.studentId.substring(0, 8)}',
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

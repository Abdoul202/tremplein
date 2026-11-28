import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/state_widgets.dart';
import '../../domain/entities/application.dart';
import '../bloc/application_list_bloc.dart';
import '../widgets/application_status_filter.dart';
import '../widgets/application_status_chip.dart';

class ApplicationListScreen extends StatefulWidget {
  const ApplicationListScreen({super.key});

  @override
  State<ApplicationListScreen> createState() => _ApplicationListScreenState();
}

class _ApplicationListScreenState extends State<ApplicationListScreen> {
  void _retry() {
    context.read<ApplicationListBloc>().add(const ApplicationListRefreshed());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BlocBuilder<ApplicationListBloc, ApplicationListState>(
          buildWhen: (previous, current) => previous.filter != current.filter,
          builder: (context, state) {
            return ApplicationStatusFilter(
              value: state.filter,
              onChanged: (filter) {
                context.read<ApplicationListBloc>().add(
                  ApplicationListStatusFilterChanged(filter),
                );
              },
            );
          },
        ),
        Expanded(
          child: BlocBuilder<ApplicationListBloc, ApplicationListState>(
            builder: (context, state) {
              switch (state.status) {
                case ApplicationListStatus.initial:
                case ApplicationListStatus.loading:
                  if (state.items.isNotEmpty) {
                    return _list(context, state);
                  }
                  return const CardSkeletonList();
                case ApplicationListStatus.empty:
                  return StateView(
                    icon: Icons.description_outlined,
                    title: 'Aucune candidature',
                    message:
                        'Postulez à une offre pour la voir apparaître ici.',
                    onRetry: _retry,
                  );
                case ApplicationListStatus.error:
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
                case ApplicationListStatus.content:
                  return _list(context, state);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, ApplicationListState state) {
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

  Widget _loadMore(ApplicationListState state) {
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
          context.read<ApplicationListBloc>().add(
            const ApplicationListLoadNextPage(),
          );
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
          application.companyName.isNotEmpty
              ? application.companyName
              : 'Entreprise ${application.companyId.substring(0, 8)}',
        ),
        trailing: ApplicationStatusChip(status: application.status),
        onTap: () => context.go('/applications/${application.id}'),
      ),
    );
  }
}

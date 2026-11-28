import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/offer.dart';
import '../../domain/entities/offer_filters.dart';
import '../bloc/offer_list_bloc.dart';
import '../bloc/offer_list_event.dart';
import '../bloc/offer_list_state.dart';

class OfferListScreen extends StatefulWidget {
  const OfferListScreen({super.key});

  @override
  State<OfferListScreen> createState() => _OfferListScreenState();
}

class _OfferListScreenState extends State<OfferListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _fieldController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  int? _durationMonths;

  static const List<int> _durationOptions = <int>[1, 2, 3, 4, 6, 9, 12, 24];

  @override
  void dispose() {
    _searchController.dispose();
    _fieldController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    context.read<OfferListBloc>().add(
      OfferListFiltersChanged(
        OfferFilters(
          field: _fieldController.text.trim(),
          city: _cityController.text.trim(),
          durationMonths: _durationMonths,
        ),
      ),
    );
  }

  void _clearFilters() {
    _fieldController.clear();
    _cityController.clear();
    setState(() => _durationMonths = null);
    context.read<OfferListBloc>().add(
      const OfferListFiltersChanged(OfferFilters()),
    );
  }

  void _retry() {
    context.read<OfferListBloc>().add(const OfferListRefreshed());
  }

  void _openOffer(Offer offer) {
    context.go('/offers/${offer.id}', extra: offer);
  }

  Widget _filtersPanel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: BlocBuilder<OfferListBloc, OfferListState>(
        builder: (context, state) {
          final filters = state.filters;
          final activeCount = [
            filters.field != null && filters.field!.isNotEmpty,
            filters.city != null && filters.city!.isNotEmpty,
            filters.durationMonths != null,
          ].where((active) => active).length;

          return ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.fromLTRB(0, 4, 0, 8),
            leading: Badge(
              isLabelVisible: activeCount > 0,
              label: Text('$activeCount'),
              child: const Icon(Icons.filter_list),
            ),
            title: Text(
              'Filtres (domaine, ville, durée)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            children: [
              if (activeCount > 0) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (filters.field != null && filters.field!.isNotEmpty)
                      Chip(label: Text('Domaine : ${filters.field!}')),
                    if (filters.city != null && filters.city!.isNotEmpty)
                      Chip(label: Text('Ville : ${filters.city!}')),
                    if (filters.durationMonths != null)
                      Chip(
                        label: Text('Durée : ${filters.durationMonths!} mois'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: _fieldController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _applyFilters(),
                decoration: const InputDecoration(
                  labelText: 'Domaine',
                  hintText: 'Ex. Informatique',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _cityController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _applyFilters(),
                decoration: const InputDecoration(
                  labelText: 'Ville',
                  hintText: 'Ex. Paris',
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: _durationMonths,
                decoration: const InputDecoration(labelText: 'Durée'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Toutes les durées'),
                  ),
                  for (final months in _durationOptions)
                    DropdownMenuItem<int?>(
                      value: months,
                      child: Text('$months mois'),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _durationMonths = value);
                },
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Réinitialiser'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _applyFilters,
                    icon: const Icon(Icons.check),
                    label: const Text('Appliquer'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Rechercher une offre',
              hintText: 'Titre, entreprise ou description',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                tooltip: 'Effacer la recherche',
                onPressed: () {
                  _searchController.clear();
                  context.read<OfferListBloc>().add(const SearchChanged(''));
                },
              ),
            ),
            onChanged: (value) {
              context.read<OfferListBloc>().add(SearchChanged(value));
            },
          ),
        ),
        _filtersPanel(),
        Expanded(
          child: BlocBuilder<OfferListBloc, OfferListState>(
            builder: (context, state) {
              if (state.fromCache) {
                return Column(
                  children: [
                    MaterialBanner(
                      content: const Text('Données disponibles hors ligne'),
                      leading: const Icon(Icons.cloud_off_outlined),
                      actions: [
                        TextButton(
                          onPressed: _retry,
                          child: const Text('Actualiser'),
                        ),
                      ],
                    ),
                    Expanded(child: _content(context, state)),
                  ],
                );
              }
              return _content(context, state);
            },
          ),
        ),
      ],
    );
  }

  Widget _content(BuildContext context, OfferListState state) {
    switch (state.status) {
      case OfferListStatus.initial:
      case OfferListStatus.loading:
        if (state.offers.isNotEmpty) {
          return _offerList(context, state.offers);
        }
        return const _OfferSkeletonList();
      case OfferListStatus.empty:
        return _EmptyOffers(onRetry: _retry);
      case OfferListStatus.error:
        if (state.offers.isEmpty) {
          return _OfferError(message: state.failure?.message, onRetry: _retry);
        }
        return Column(
          children: [
            _OfferError(
              message: state.failure?.message,
              onRetry: _retry,
              compact: true,
            ),
            Expanded(child: _offerList(context, state.offers)),
          ],
        );
      case OfferListStatus.content:
        return _offerList(context, state.offers);
    }
  }

  Widget _offerList(BuildContext context, List<Offer> offers) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<OfferListBloc>().add(const OfferListRefreshed());
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: offers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final offer = offers[index];
          return Card(
            child: ListTile(
              title: Text(offer.title),
              subtitle: Text('${offer.companyName} · ${offer.city}'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${offer.durationMonths} mois'),
                  const SizedBox(height: 4),
                  Text(
                    offer.status.label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              onTap: () => _openOffer(offer),
            ),
          );
        },
      ),
    );
  }
}

class _OfferSkeletonList extends StatelessWidget {
  const _OfferSkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 16,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              const SizedBox(height: 12),
              Container(
                width: MediaQuery.sizeOf(context).width * 0.55,
                height: 12,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyOffers extends StatelessWidget {
  const _EmptyOffers({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.work_off_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucune offre pour le moment',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'Modifiez votre recherche ou revenez plus tard.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}

class _OfferError extends StatelessWidget {
  const _OfferError({
    required this.onRetry,
    this.message,
    this.compact = false,
  });

  final VoidCallback onRetry;
  final String? message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        const Icon(Icons.error_outline),
        const SizedBox(width: 12),
        Expanded(child: Text(message ?? 'Impossible de charger les offres.')),
        const SizedBox(width: 12),
        FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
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

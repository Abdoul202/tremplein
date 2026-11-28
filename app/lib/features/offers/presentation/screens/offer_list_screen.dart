import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/offer.dart';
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retry() {
    context.read<OfferListBloc>().add(const OfferListRefreshed());
  }

  void _openOffer(Offer offer) {
    context.go('/offers/${offer.id}', extra: offer);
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

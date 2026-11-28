import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/state_widgets.dart';
import '../../domain/entities/offer.dart';
import '../bloc/my_offers_bloc.dart';

class MyOffersScreen extends StatefulWidget {
  const MyOffersScreen({super.key});

  @override
  State<MyOffersScreen> createState() => _MyOffersScreenState();
}

class _MyOffersScreenState extends State<MyOffersScreen> {
  void _retry() {
    context.read<MyOffersBloc>().add(const MyOffersRefreshed());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes offres')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/recruiter/offers/new'),
        icon: const Icon(Icons.add),
        label: const Text('Publier une offre'),
      ),
      body: BlocConsumer<MyOffersBloc, MyOffersState>(
        listener: (context, state) {
          if (state.failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
          }
        },
        builder: (context, state) {
          switch (state.status) {
            case MyOffersStatus.initial:
            case MyOffersStatus.loading:
              if (state.offers.isEmpty) {
                return const CardSkeletonList();
              }
              return _list(context, state);
            case MyOffersStatus.empty:
              return StateView(
                icon: Icons.work_off_outlined,
                title: 'Aucune offre publiée',
                message:
                    'Publiez votre première offre pour attirer des candidats.',
                onRetry: _retry,
              );
            case MyOffersStatus.error:
              return StateView(
                icon: Icons.error_outline,
                title: 'Chargement impossible',
                message: state.failure?.message,
                onRetry: _retry,
              );
            case MyOffersStatus.content:
              return RefreshIndicator(
                onRefresh: () async {
                  _retry();
                  await Future<void>.delayed(const Duration(milliseconds: 300));
                },
                child: _list(context, state),
              );
          }
        },
      ),
    );
  }

  Widget _list(BuildContext context, MyOffersState state) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: state.offers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final offer = state.offers[index];
        return _offerCard(context, offer, state.isClosing);
      },
    );
  }

  Widget _offerCard(BuildContext context, Offer offer, bool isClosing) {
    final canClose =
        offer.status == OfferStatus.published ||
        offer.status == OfferStatus.validated;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    offer.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${offer.companyName} · ${offer.city} · ${offer.durationMonths} mois',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusChip(
              label: offer.status.label,
              semanticLabel: 'Statut de l’offre : ${offer.status.label}',
            ),
            if (canClose) ...[
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: isClosing
                    ? null
                    : () => context.read<MyOffersBloc>().add(
                        MyOfferCloseRequested(offer.id),
                      ),
                child: const Text('Clôturer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

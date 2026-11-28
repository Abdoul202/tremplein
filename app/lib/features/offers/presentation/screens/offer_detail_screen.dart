import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/state_widgets.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/offer.dart';
import '../cubit/offer_detail_cubit.dart';
import '../cubit/offer_detail_state.dart';

class OfferDetailScreen extends StatefulWidget {
  const OfferDetailScreen({required this.offerId, super.key});

  final String offerId;

  @override
  State<OfferDetailScreen> createState() => _OfferDetailScreenState();
}

class _OfferDetailScreenState extends State<OfferDetailScreen> {
  @override
  void initState() {
    super.initState();
    context.read<OfferDetailCubit>().load(widget.offerId);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthBloc, UserRole?>(
      (bloc) => bloc.state.user?.role,
    );
    return BlocBuilder<OfferDetailCubit, OfferDetailState>(
      builder: (context, state) {
        switch (state.status) {
          case OfferDetailStatus.initial:
          case OfferDetailStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case OfferDetailStatus.error:
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      state.failure?.message ??
                          'Impossible de charger cette offre.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () =>
                          context.read<OfferDetailCubit>().load(widget.offerId),
                      child: const Text('Réessayer'),
                    ),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('Retour'),
                    ),
                  ],
                ),
              ),
            );
          case OfferDetailStatus.content:
            final offer = state.offer;
            if (offer == null) {
              return const Center(child: Text('Offre indisponible.'));
            }
            final canApply =
                role == UserRole.student &&
                (offer.status == OfferStatus.published ||
                    offer.status == OfferStatus.validated);
            final isClosedForStudent = role == UserRole.student && !canApply;
            return Scaffold(
              appBar: AppBar(title: Text(offer.title)),
              body: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    offer.companyName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(label: Text(offer.city)),
                      Chip(label: Text('${offer.durationMonths} mois')),
                      Chip(label: Text(offer.field)),
                      StatusChip(
                        label: offer.status.label,
                        semanticLabel:
                            'Statut de l’offre : ${offer.status.label}',
                      ),
                    ],
                  ),
                  if (canApply) ...[
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () =>
                          context.go('/applications/apply/${offer.id}'),
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Postuler avec mon CV'),
                    ),
                  ],
                  if (isClosedForStudent) ...[
                    const SizedBox(height: 24),
                    Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.info_outline,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: const Text('Candidatures fermées'),
                        subtitle: const Text(
                          'Cette offre n’accepte plus de nouvelles candidatures.',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(offer.description),
                ],
              ),
            );
        }
      },
    );
  }
}

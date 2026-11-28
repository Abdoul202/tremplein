import 'package:equatable/equatable.dart';

import '../../domain/entities/offer_filters.dart';

sealed class OfferListEvent extends Equatable {
  const OfferListEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class OfferListStarted extends OfferListEvent {
  const OfferListStarted();
}

final class OfferListRefreshed extends OfferListEvent {
  const OfferListRefreshed();
}

final class SearchChanged extends OfferListEvent {
  const SearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class OfferListFiltersChanged extends OfferListEvent {
  const OfferListFiltersChanged(this.filters);

  final OfferFilters filters;

  @override
  List<Object?> get props => [filters];
}

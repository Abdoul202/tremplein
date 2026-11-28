import 'package:equatable/equatable.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/offer.dart';

enum OfferDetailStatus {
  initial,
  loading,
  content,
  error;

  bool get isLoading => this == OfferDetailStatus.loading;
}

class OfferDetailState extends Equatable {
  const OfferDetailState({
    this.status = OfferDetailStatus.initial,
    this.offer,
    this.failure,
  });

  final OfferDetailStatus status;
  final Offer? offer;
  final Failure? failure;

  @override
  List<Object?> get props => [status, offer, failure];
}

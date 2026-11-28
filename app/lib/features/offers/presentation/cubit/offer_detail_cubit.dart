import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/offers_repository.dart';
import 'offer_detail_state.dart';

class OfferDetailCubit extends Cubit<OfferDetailState> {
  OfferDetailCubit({required OffersRepository offersRepository})
    : _repository = offersRepository,
      super(const OfferDetailState());

  final OffersRepository _repository;

  Future<void> load(String id) async {
    emit(const OfferDetailState(status: OfferDetailStatus.loading));
    final result = await _repository.getOfferById(id);
    emit(
      result.fold(
        onSuccess: (offer) =>
            OfferDetailState(status: OfferDetailStatus.content, offer: offer),
        onFailure: (failure) =>
            OfferDetailState(status: OfferDetailStatus.error, failure: failure),
      ),
    );
  }
}

import '../repositories/ads_repository.dart';

class RecordAdResponseUseCase {
  final AdsRepository repository;

  RecordAdResponseUseCase(this.repository);

  Future<void> call({
    required int adId,
  }) {
    return repository.recordAdResponse(adId: adId);
  }
}
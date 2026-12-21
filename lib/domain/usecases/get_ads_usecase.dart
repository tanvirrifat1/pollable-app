import '../../data/models/ads/ad_model.dart';
import '../repositories/ads_repository.dart';

class GetAdsUseCase {
  final AdsRepository repository;

  GetAdsUseCase(this.repository);

  Future<List<AdModel>> call() {
    return repository.getAds();
  }
}
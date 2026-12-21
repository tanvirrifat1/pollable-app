import '../../domain/repositories/ads_repository.dart';
import '../models/ads/ad_model.dart';
import '../providers/ads_provider.dart';

class AdsRepositoryImpl implements AdsRepository {
  final AdsProvider adsProvider;

  AdsRepositoryImpl({
    required this.adsProvider,
  });

  @override
  Future<List<AdModel>> getAds() {
    return adsProvider.getAds();
  }

  @override
  Future<void> recordAdResponse({
    required int adId,
  }) {
    return adsProvider.recordAdResponse(adId: adId);
  }
}
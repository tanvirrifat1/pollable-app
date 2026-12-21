import '../../data/models/ads/ad_model.dart';

abstract class AdsRepository {
  Future<List<AdModel>> getAds();

  Future<void> recordAdResponse({
    required int adId,
  });
}
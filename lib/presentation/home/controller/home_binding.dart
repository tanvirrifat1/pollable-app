import 'package:davebarzz/domain/usecases/get_profile_usecase.dart';
import 'package:get/get.dart';

import '../../../data/providers/ads_provider.dart';
import '../../../data/providers/poll_provider.dart';
import '../../../data/providers/poll_rest_provider.dart';
import '../../../data/repositories/ads_repository_impl.dart';
import '../../../data/repositories/poll_repository_impl.dart';
import '../../../domain/repositories/ads_repository.dart';
import '../../../domain/repositories/poll_repository.dart';
import '../../../domain/usecases/get_ads_usecase.dart';
import '../../../domain/usecases/get_poll_feed_usecase.dart';
import '../../../domain/usecases/record_ad_response_usecase.dart';
import '../../../services/secure_storage_service.dart';
import 'home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<PollProvider>()) {
      Get.lazyPut<PollProvider>(
            () => PollProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
      );
    }

    if (!Get.isRegistered<PollRestProvider>()) {
      Get.lazyPut<PollRestProvider>(
            () => PollRestProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
      );
    }

    if (!Get.isRegistered<PollRepository>()) {
      Get.lazyPut<PollRepository>(
            () => PollRepositoryImpl(
          pollProvider: Get.find<PollProvider>(),
          pollRestProvider: Get.find<PollRestProvider>(),
        ),
      );
    }

    if (!Get.isRegistered<GetPollFeedUseCase>()) {
      Get.lazyPut<GetPollFeedUseCase>(
            () => GetPollFeedUseCase(
          pollRepository: Get.find<PollRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<AdsProvider>()) {
      Get.lazyPut<AdsProvider>(
            () => AdsProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
      );
    }

    if (!Get.isRegistered<AdsRepository>()) {
      Get.lazyPut<AdsRepository>(
            () => AdsRepositoryImpl(
          adsProvider: Get.find<AdsProvider>(),
        ),
      );
    }

    if (!Get.isRegistered<GetAdsUseCase>()) {
      Get.lazyPut<GetAdsUseCase>(
            () => GetAdsUseCase(
          Get.find<AdsRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<RecordAdResponseUseCase>()) {
      Get.lazyPut<RecordAdResponseUseCase>(
            () => RecordAdResponseUseCase(
          Get.find<AdsRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<HomeController>()) {
      Get.lazyPut<HomeController>(
            () => HomeController(
          pollRepository: Get.find<PollRepository>(),
          getPollFeedUseCase: Get.find<GetPollFeedUseCase>(),
          getProfileUseCase: Get.find<GetProfileUseCase>(),
          getAdsUseCase: Get.find<GetAdsUseCase>(),
          recordAdResponseUseCase: Get.find<RecordAdResponseUseCase>(),
        ),
      );
    }
  }
}
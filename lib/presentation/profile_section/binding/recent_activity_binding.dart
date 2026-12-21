import 'package:get/get.dart';

import '../../../data/providers/recent_activity_provider.dart';
import '../../../data/repositories/recent_activity_repository_impl.dart';
import '../../../domain/repositories/recent_activity_repository.dart';
import '../../../domain/usecases/social/delete_recent_activity_usecase.dart';
import '../../../domain/usecases/social/get_recent_activities_usecase.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/recent_activity_controller.dart';

class RecentActivityBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.lazyPut<SecureStorageService>(
            () => SecureStorageService(),
        fenix: true,
      );
    }

    Get.lazyPut<RecentActivityProvider>(
          () => RecentActivityProvider(
        secureStorageService: Get.find<SecureStorageService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<RecentActivityRepository>(
          () => RecentActivityRepositoryImpl(
        provider: Get.find<RecentActivityProvider>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetRecentActivitiesUseCase>(
          () => GetRecentActivitiesUseCase(
        repository: Get.find<RecentActivityRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<DeleteRecentActivityUseCase>(
          () => DeleteRecentActivityUseCase(
        repository: Get.find<RecentActivityRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<RecentActivityController>(
          () => RecentActivityController(
        getRecentActivitiesUseCase: Get.find<GetRecentActivitiesUseCase>(),
        deleteRecentActivityUseCase: Get.find<DeleteRecentActivityUseCase>(),
      ),
      fenix: true,
    );
  }
}
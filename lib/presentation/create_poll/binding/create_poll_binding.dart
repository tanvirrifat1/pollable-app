import 'package:davebarzz/domain/usecases/create_tag_usecases.dart';
import 'package:get/get.dart';

import '../../../data/providers/create_poll_provider.dart';
import '../../../data/repositories/create_poll_repository_impl.dart';
import '../../../domain/repositories/create_poll_repository.dart';
import '../../../domain/usecases/create_poll_usecase.dart';
import '../../../domain/usecases/get_my_draft_polls_usecase.dart';
import '../../../domain/usecases/get_poll_insights_usecase.dart';
import '../../../domain/usecases/get_poll_topics_usecase.dart';
import '../../../domain/usecases/get_shared_poll_details_usecase.dart';
import '../../../domain/usecases/search_tag_users_usecase.dart';
import '../../../domain/usecases/update_poll_usecase.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/all_draft_polls_controller.dart';
import '../controller/create_poll_controller.dart';

class CreatePollBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.put(SecureStorageService(), permanent: true);
    }

    if (!Get.isRegistered<CreatePollProvider>()) {
      Get.put(
        CreatePollProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<CreatePollRepository>()) {
      Get.put<CreatePollRepository>(
        CreatePollRepositoryImpl(
          provider: Get.find<CreatePollProvider>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<CreatePollUsecase>()) {
      Get.put(
        CreatePollUsecase(Get.find<CreatePollRepository>()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<CreateTagUsecase>()) {
      Get.put(
        CreateTagUsecase(Get.find<CreatePollRepository>()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<GetPollTopicsUsecase>()) {
      Get.put(
        GetPollTopicsUsecase(Get.find<CreatePollRepository>()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<SearchTagUsersUsecase>()) {
      Get.put(
        SearchTagUsersUsecase(Get.find<CreatePollRepository>()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<GetPollInsightsUsecase>()) {
      Get.put(
        GetPollInsightsUsecase(Get.find<CreatePollRepository>()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<GetSharedPollDetailsUsecase>()) {
      Get.put(
        GetSharedPollDetailsUsecase(Get.find()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<GetMyDraftPollsUsecase>()) {
      Get.lazyPut<GetMyDraftPollsUsecase>(
            () => GetMyDraftPollsUsecase(
          Get.find<CreatePollRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<AllDraftPollsController>()) {
      Get.lazyPut<AllDraftPollsController>(
            () => AllDraftPollsController(
          getMyDraftPollsUsecase: Get.find<GetMyDraftPollsUsecase>(),
          createPollRepository: Get.find<CreatePollRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<UpdatePollUsecase>()) {
      Get.put(
        UpdatePollUsecase(Get.find<CreatePollRepository>()),
        permanent: true,
      );
    }

    if (!Get.isRegistered<CreatePollController>()) {
      Get.put(
        CreatePollController(
          Get.find<CreatePollUsecase>(),
          Get.find<UpdatePollUsecase>(),
          Get.find<CreateTagUsecase>(),
          Get.find<GetPollTopicsUsecase>(),
          Get.find<SearchTagUsersUsecase>(),
          Get.find<GetPollInsightsUsecase>(),
        ),
      );
    }
  }
}
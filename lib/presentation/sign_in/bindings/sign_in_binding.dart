import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:get/get.dart';

import '../../../data/providers/auth_provider.dart';
import '../../../data/repositories/auth_repository_impl.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/usecases/login_usecase.dart';
import '../../../services/storage_service.dart';
import '../controller/sign_in_controller.dart';

class SignInBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthProvider>(() => AuthProvider());

    Get.lazyPut<AuthRepository>(
          () => AuthRepositoryImpl(authProvider: Get.find<AuthProvider>()),
    );

    Get.lazyPut<LoginUseCase>(
          () => LoginUseCase(repository: Get.find<AuthRepository>()),
    );

    Get.lazyPut<StorageService>(() => StorageService());

    Get.lazyPut<SignInController>(
          () => SignInController(
        loginUseCase: Get.find<LoginUseCase>(),
        secureStorage: Get.find<SecureStorageService>(),
      ),
    );
  }
}
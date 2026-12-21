import 'package:davebarzz/services/app_snackbar.dart';
import 'package:get/get.dart';

import '../../../domain/usecases/update_account_privacy_usecase.dart';

class AccountPrivacyController extends GetxController {
  final UpdateAccountPrivacyUseCase updateAccountPrivacyUseCase;

  AccountPrivacyController({
    required this.updateAccountPrivacyUseCase,
  });

  final RxBool accountPrivate = false.obs;
  final RxBool isUpdating = false.obs;

  void setInitialValue(bool value) {
    accountPrivate.value = value;
  }

  Future<bool> updatePrivacy(bool value) async {
    if (isUpdating.value) return false;

    final previousValue = accountPrivate.value;
    accountPrivate.value = value;
    isUpdating.value = true;

    try {
      final result = await updateAccountPrivacyUseCase.call(
        isPrivate: value,
      );

      accountPrivate.value = result;

      AppSnackbar.show(
        'Success',
        result
            ? 'Your account is now private'
            : 'Your account is now public',
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } catch (e) {
      accountPrivate.value = previousValue;

      AppSnackbar.show(
        'Error',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } finally {
      isUpdating.value = false;
    }
  }
}
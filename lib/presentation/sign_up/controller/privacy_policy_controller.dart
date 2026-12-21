import 'package:get/get.dart';

import '../../../domain/entities/profile/privacy_policy_entity.dart';
import '../../../domain/usecases/get_privacy_policy_usecase.dart';

class PrivacyPolicyController extends GetxController {
  final GetPrivacyPolicyUsecase getPrivacyPolicyUsecase;

  PrivacyPolicyController(this.getPrivacyPolicyUsecase);

  bool isLoading = false;
  String errorMessage = '';
  PrivacyPolicyEntity? privacyPolicy;

  @override
  void onInit() {
    super.onInit();
    fetchPrivacyPolicy();
  }

  Future<void> fetchPrivacyPolicy() async {
    try {
      isLoading = true;
      errorMessage = '';
      update();

      final result = await getPrivacyPolicyUsecase();
      privacyPolicy = result;
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      update();
    }
  }
}
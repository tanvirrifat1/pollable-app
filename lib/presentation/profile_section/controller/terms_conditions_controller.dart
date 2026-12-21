import 'package:get/get.dart';
import '../../../domain/entities/profile/terms_conditions_entity.dart';
import '../../../domain/usecases/get_terms_conditions_usecase.dart';

class TermsConditionsController extends GetxController {
  final GetTermsConditionsUsecase getTermsConditionsUsecase;

  TermsConditionsController(this.getTermsConditionsUsecase);

  bool isLoading = false;
  String errorMessage = '';
  TermsConditionsEntity? termsConditions;

  @override
  void onInit() {
    super.onInit();
    fetchTermsConditions();
  }

  Future<void> fetchTermsConditions() async {
    try {
      isLoading = true;
      errorMessage = '';
      update();

      final result = await getTermsConditionsUsecase();
      termsConditions = result;
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      update();
    }
  }
}
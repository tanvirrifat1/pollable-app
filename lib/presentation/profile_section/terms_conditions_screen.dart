import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:html_unescape/html_unescape.dart';

import '../../config/context_extension.dart';
import '../../config/utils.dart';
import '../../data/providers/profile_provider.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/usecases/get_terms_conditions_usecase.dart';
import '../../services/secure_storage_service.dart';
import 'controller/terms_conditions_controller.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  TermsConditionsController _initController() {
    if (Get.isRegistered<TermsConditionsController>()) {
      return Get.find<TermsConditionsController>();
    }

    final provider = ProfileProvider(
      secureStorageService: SecureStorageService(),
    );

    final repository = ProfileRepositoryImpl(
      profileProvider: provider,
    );

    final usecase = GetTermsConditionsUsecase(repository);

    return Get.put(
      TermsConditionsController(usecase),
    );
  }

  @override
  Widget build(BuildContext context) {
    final HtmlUnescape htmlUnescape = HtmlUnescape();

    return GetBuilder<TermsConditionsController>(
      init: _initController(),
      builder: (controller) {
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 8.h),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          "Terms & Conditions",
                          style: ContextExtension(context).textTheme.headlineMedium,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        context.screenPop();
                      },
                      icon: const Icon(Icons.arrow_back_ios),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                Divider(color: context.colorScheme.outline),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: controller.isLoading
                        ? const Center(
                      child: CircularProgressIndicator(),
                    )
                        : controller.errorMessage.isNotEmpty
                        ? Center(
                      child: Text(
                        controller.errorMessage,
                        style: ContextExtension(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    )
                        : controller.termsConditions == null
                        ? Center(
                      child: Text(
                        'No terms and conditions found.',
                        style: ContextExtension(context).textTheme.bodyMedium,
                      ),
                    )
                        : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            "Last updated: ${_formatDate(controller.termsConditions!.updatedAt)}",
                            style: ContextExtension(context).textTheme.bodySmall,
                          ),
                          verticalSpace(20),
                          Html(
                            data: htmlUnescape.convert(
                              controller.termsConditions!.content,
                            ),
                            style: {
                              "body": Style(
                                margin: Margins.zero,
                                padding: HtmlPaddings.zero,
                                fontSize: FontSize(
                                  ContextExtension(context).textTheme.bodySmall
                                      ?.fontSize ??
                                      14,
                                ),
                                color: ContextExtension(context)
                                    .textTheme.bodySmall?.color,
                              ),
                              "p": Style(
                                margin: Margins.only(bottom: 12),
                              ),
                              "h3": Style(
                                margin: Margins.only(
                                  top: 12,
                                  bottom: 8,
                                ),
                                fontWeight: FontWeight.w600,
                              ),
                              "ul": Style(
                                margin: Margins.only(bottom: 12),
                                padding: HtmlPaddings.only(
                                  left: 20,
                                ),
                              ),
                              "li": Style(
                                margin: Margins.only(bottom: 6),
                              ),
                              "strong": Style(
                                fontWeight: FontWeight.w700,
                              ),
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
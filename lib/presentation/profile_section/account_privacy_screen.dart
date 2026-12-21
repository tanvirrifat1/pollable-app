import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/profile_section/controller/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class AccountPrivacyScreen extends StatefulWidget {
  const AccountPrivacyScreen({super.key});

  @override
  State<AccountPrivacyScreen> createState() => _AccountPrivacyScreenState();
}

class _AccountPrivacyScreenState extends State<AccountPrivacyScreen> {
  late final ProfileController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ProfileController>();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
          () => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 8.h),
                    child: Align(
                      child: Text(
                        "Account Privacy",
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Private account",
                              style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: controller.isPrivacyUpdating.value || controller.isLoading.value,
                            child: Switch(
                              thumbIcon: WidgetStateProperty.all(
                                const Icon(Icons.circle),
                              ),
                              activeTrackColor: gradientBlue,
                              trackOutlineColor: WidgetStateProperty.all(
                                Colors.transparent,
                              ),
                              value: controller.accountPrivate.value,
                              onChanged: (value) {
                                controller.updateAccountPrivacy(
                                  isPrivate: value,
                                  showSnackbar: false,
                                );

                                context.screenPop();
                              },
                            ),
                          ),
                        ],
                      ),
                      verticalSpace(20),
                      Text(
                        "When your account is private, people can't follow you right away. They send a follow request, and they only become your follower after you accept it. People who already follow you aren't affected. Who can see each poll is still set by that poll's own privacy setting.",
                        style: ContextExtension(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
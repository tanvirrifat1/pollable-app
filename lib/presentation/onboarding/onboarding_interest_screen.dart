import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/onboarding/notification_permission_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'bio_screen.dart';
import 'controller/onboarding_controller.dart';

class OnboardingInterestsScreen extends StatefulWidget {
  final bool isEdit;

  const OnboardingInterestsScreen({
    required this.isEdit,
    super.key
  });

  @override
  State<OnboardingInterestsScreen> createState() =>
      _OnboardingInterestsScreenState();
}

class _OnboardingInterestsScreenState extends State<OnboardingInterestsScreen> {
  late final OnboardingController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OnboardingController>();

    if (controller.topics.isEmpty) {
      controller.fetchTopics();
    }
    if (widget.isEdit) {
      controller.loadMyInterests();
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.isEdit)
                Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      context.screenPush(const BioScreen());
                    },
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (Rect bounds) {
                        return const LinearGradient(
                          colors: [gradientBlue, gradientPurple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds);
                      },
                      child: Text(
                        'Skip',
                        style: ContextExtension(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
              verticalSpace(20),
              Text(
                'Choose Your Interests',
                textAlign: TextAlign.center,
                style: ContextExtension(context).textTheme.headlineMedium,
              ),
              verticalSpace(8),
              Text(
                'Select topics you like to personalize your experience.',
                textAlign: TextAlign.center,
                style: ContextExtension(context).textTheme.bodyMedium,
              ),
              verticalSpace(24),
              Expanded(
                child: Obx(() {
                  if (controller.isTopicsLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (controller.topics.isEmpty) {
                    return const Center(
                      child: Text('No topics found'),
                    );
                  }

                  return SingleChildScrollView(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: controller.topics.map((topic) {
                        final isSelected =
                        controller.selectedTopicIds.contains(topic.id);

                        return GestureDetector(
                          onTap: () => controller.toggleTopic(topic.id),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              gradient: isSelected
                                  ? const LinearGradient(
                                colors: [gradientBlue, gradientPurple],
                              )
                                  : null,
                              color: isSelected
                                  ? null
                                  : context.colorScheme.secondaryContainer,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.transparent
                                    : context.colorScheme.outline,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 20.r,
                                  // Topics without an image would make NetworkImage('') throw.
                                  backgroundImage: topic.image.isNotEmpty
                                      ? NetworkImage(topic.image)
                                      : null,
                                  child: topic.image.isEmpty
                                      ? Text(
                                          topic.title.isNotEmpty
                                              ? topic.title[0].toUpperCase()
                                              : '?',
                                        )
                                      : null,
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: Text(
                                    topic.title,
                                    style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                                      color: isSelected
                                          ? Colors.white
                                          : context.colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }),
              ),
              verticalSpace(16),
              Obx(
                    () => Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      colors: [gradientBlue, gradientPurple],
                    ),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: controller.isSubmitting.value
                        ? null
                        : () async {
                      final message =
                      await controller.submitOnboarding(widget.isEdit);

                      if (message != null && mounted) {
                        showMessage(message);
                      }

                      if (widget.isEdit) {
                        context.screenPop();
                      } else {
                        if (controller.submitSuccess.value && mounted) {
                          context.screenPush(
                            const BioScreen(),
                          );
                        }
                      }
                    },
                    child: controller.isSubmitting.value
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
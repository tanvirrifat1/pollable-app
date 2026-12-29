import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/common_widgets/common_widgets.dart';
import 'package:davebarzz/presentation/create_poll/poll_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../domain/entities/create_poll/poll_topic_entity.dart';
import 'controller/create_poll_controller.dart';

class ChooseTopicsScreen extends StatefulWidget {
  const ChooseTopicsScreen({super.key});

  @override
  State<ChooseTopicsScreen> createState() => _ChooseTopicsScreenState();
}

class _ChooseTopicsScreenState extends State<ChooseTopicsScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final CreatePollController controller;

  static const int _maxSelection = 3;

  @override
  void initState() {
    super.initState();
    controller = Get.find<CreatePollController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.availableTopics.isEmpty && !controller.isTopicsLoading) {
        controller.fetchTopics();
      }
    });
  }

  List<PollTopicEntity> get _filteredTopics {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return controller.availableTopics;
    }

    return controller.availableTopics
        .where((topic) => topic.title.toLowerCase().contains(query))
        .toList();
  }

  void _toggleTopic(PollTopicEntity topic) {
    final alreadySelected =
    controller.selectedTopics.any((e) => e.id == topic.id);

    if (!alreadySelected && controller.selectedTopics.length >= _maxSelection) {
      return;
    }

    controller.toggleTopic(topic);
  }

  void _removeSelectedTopic(PollTopicEntity topic) {
    controller.removeSelectedTopic(topic);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GetBuilder<CreatePollController>(
      builder: (pollController) {
        return Scaffold(
          backgroundColor: isDark ? appDarkBackground : appLightBackground,
          appBar: AppBar(
            backgroundColor: isDark ? appDarkBackground : appLightBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 21.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            title: Text(
              'Create Poll',
              style: ContextExtension(context).textTheme.headlineMedium,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  context.screenPush(const PollSettingsScreen());
                },
                child: shaderMask(
                  child: Text(
                    pollController.selectedTopics.isEmpty ? 'Skip' : 'Next',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              horizontalSpace(6),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Divider(color: context.colorScheme.outline),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Choose Topic(s)',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            color:
                            isDark ? appDarkTextPrimary : appLightTextPrimary,
                            height: 1.15,
                          ),
                        ),
                        verticalSpace(12),
                        Text(
                          'Add up to 3 topics to help others find your poll. We’ll\nshow it to the people who’ll enjoy it most!',
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? appDarkTextSecondary
                                : appLightTextSecondary,
                            height: 1.45,
                          ),
                        ),
                        verticalSpace(22),
                        _SearchField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                        ),
                        verticalSpace(24),
                        Text(
                          '${pollController.selectedTopics.length} Selected (you can select up to 3 topics)',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? appDarkTextSecondary
                                : appLightTextSecondary,
                          ),
                        ),
                        verticalSpace(14),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 10.h,
                          children: pollController.selectedTopics
                              .map(
                                (topic) => _SelectedTopicChip(
                              title: topic.title,
                              onRemove: () => _removeSelectedTopic(topic),
                            ),
                          )
                              .toList(),
                        ),
                        verticalSpace(26),
                        if (pollController.isTopicsLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (pollController.topicsError.isNotEmpty)
                          Center(
                            child: Text(
                              pollController.topicsError,
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 10.w,
                            runSpacing: 10.h,
                            children: _filteredTopics.map((topic) {
                              final isSelected = pollController.selectedTopics
                                  .any((e) => e.id == topic.id);

                              return _TopicChip(
                                title: topic.title,
                                isSelected: isSelected,
                                onTap: () => _toggleTopic(topic),
                              );
                            }).toList(),
                          ),
                      ],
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

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      height: 46.h,
      decoration: BoxDecoration(
        color: isDark ? appDarkCardBG : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(
          color: isDark ? appDarkBorder : const Color(0xFFD7DEE8),
          width: 1.w,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          inputDecorationTheme: InputDecorationTheme(
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 12.h),
            prefixIconConstraints: BoxConstraints(
              minWidth: 48.w,
              minHeight: 24.h,
            ),
            hintStyle: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w400,
              color: isDark ? appDarkTextSecondary : appLightTextSecondary,
            ),
          ),
        ),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w400,
            color: isDark ? appDarkTextPrimary : appLightTextPrimary,
          ),
          decoration: InputDecoration(
            prefixIcon: Padding(
              padding: EdgeInsets.only(left: 14.w, right: 10.w),
              child: Icon(
                Icons.search,
                size: 26.sp,
                color: isDark ? appDarkTextSecondary : appLightGrey600,
              ),
            ),
            hintText: 'Type to search',
          ),
        ),
      ),
    );
  }
}

class _SelectedTopicChip extends StatelessWidget {
  final String title;
  final VoidCallback onRemove;

  const _SelectedTopicChip({
    required this.title,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 11.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [gradientBlue, gradientPurple],
        ),
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          horizontalSpace(10),
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              Icons.close,
              size: 16.sp,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _TopicChip({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 17.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: isSelected ? null : Colors.transparent,
          gradient: isSelected
              ? const LinearGradient(
            colors: [gradientBlue, gradientPurple],
          )
              : null,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isDark
                ? const Color(0xFF94A3B8)
                : const Color(0xFF64748B)),
            width: 1.w,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w400,
            color: isSelected
                ? Colors.white
                : (isDark ? appDarkTextSecondary : appLightTextSecondary),
          ),
        ),
      ),
    );
  }
}
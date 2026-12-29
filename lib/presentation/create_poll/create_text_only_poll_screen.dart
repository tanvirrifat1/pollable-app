import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/common_widgets/common_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'choose_topics_screen.dart';
import 'controller/create_poll_controller.dart';

class CreateTextOnlyPollScreen extends StatefulWidget {
  const CreateTextOnlyPollScreen({super.key});

  @override
  State<CreateTextOnlyPollScreen> createState() =>
      _CreateTextOnlyPollScreenState();
}

class _CreateTextOnlyPollScreenState extends State<CreateTextOnlyPollScreen> {
  late final CreatePollController controller;

  final TextEditingController _questionController = TextEditingController();
  final TextEditingController _expireDaysController =
  TextEditingController(text: '0');

  /// Server option id per text field when editing an existing poll, so
  /// renamed options keep their votes and removed ones are deleted.
  final Map<TextEditingController, int> _optionIds = {};

  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void initState() {
    super.initState();
    controller = Get.find<CreatePollController>();

    if (!controller.isEditMode) {
      controller.resetState();
    }

    _questionController.text = controller.title;
    _expireDaysController.text = controller.expireDays.toString();
    controller.onEditDurationLoaded = (days) {
      if (mounted) _expireDaysController.text = days.toString();
    };

    if (controller.options.length >= 2) {
      for (final c in _optionControllers) {
        c.dispose();
      }
      _optionControllers.clear();

      _optionIds.clear();
      for (final option in controller.options) {
        final optionController = TextEditingController(text: option.title);
        if (option.id != null) _optionIds[optionController] = option.id!;
        _optionControllers.add(optionController);
      }
    }

    _questionController.addListener(() {
      controller.setTitle(_questionController.text);
      if (mounted) setState(() {});
    });

    _expireDaysController.addListener(() {
      controller.setExpiry(
        expiresInDaysValue: controller.expiresInDays,
        expireDaysValue: int.tryParse(_expireDaysController.text.trim()) ?? 0,
      );
    });

    for (final optionController in _optionControllers) {
      optionController.addListener(_syncOptions);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (!controller.isEditMode) {
        controller.setPollType(CreatePollType.textOnly);
      }

      _syncOptions();
    });
  }

  void _syncOptions() {
    controller.setOptions(
      _optionControllers
          .map((e) => CreatePollOptionInput(id: _optionIds[e], title: e.text))
          .toList(),
    );
  }

  void _addOption() {
    setState(() {
      final optionController = TextEditingController();
      optionController.addListener(_syncOptions);
      _optionControllers.add(optionController);
    });
    _syncOptions();
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) return;
    setState(() {
      _optionControllers[index].dispose();
      _optionControllers.removeAt(index);
    });
    _syncOptions();
  }

  void _removeAll() {
    setState(() {
      for (final controller in _optionControllers) {
        controller.dispose();
      }
      _optionControllers
        ..clear()
        ..add(TextEditingController())
        ..add(TextEditingController());

      for (final optionController in _optionControllers) {
        optionController.addListener(_syncOptions);
      }
    });
    _syncOptions();
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  bool _validateBeforeNext() {
    if (_questionController.text.trim().isEmpty) {
      _showValidationError('Please enter a poll title.');
      return false;
    }

    final filledOptions = _optionControllers
        .where((e) => e.text.trim().isNotEmpty)
        .toList();

    if (filledOptions.length < 2) {
      _showValidationError('Please add at least 2 options.');
      return false;
    }

    return true;
  }

  @override
  void dispose() {
    _questionController.dispose();
    controller.onEditDurationLoaded = null;
    _expireDaysController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GetBuilder<CreatePollController>(
      builder: (pollController) {
        final expiresInDays = pollController.expiresInDays;

        return Scaffold(
          backgroundColor: isDark ? appDarkBackground : appLightBackground,
          appBar: AppBar(
            backgroundColor: isDark ? appDarkBackground : appLightBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 20.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            centerTitle: true,
            title: Text(
              'Create Poll',
              style: ContextExtension(context).textTheme.headlineMedium,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _syncOptions();

                  if (!_validateBeforeNext()) return;

                  controller.setTitle(_questionController.text.trim());
                  controller.setExpiry(
                    expiresInDaysValue: pollController.expiresInDays,
                    expireDaysValue:
                    int.tryParse(_expireDaysController.text.trim()) ?? 0,
                  );
                  context.screenPush(const ChooseTopicsScreen());
                },
                child: shaderMask(
                  child: const Text('Next'),
                ),
              ),
              horizontalSpace(6),
            ],
          ),
          body: Column(
            children: [
              Divider(color: context.colorScheme.outline),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 24.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add Title Below',
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w500,
                          color:
                          isDark ? appDarkTextPrimary : appLightTextPrimary,
                        ),
                      ),
                      verticalSpace(14),
                      Container(
                        height: 108.h,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: isDark ? appDarkBorder : appLightBorder,
                          ),
                        ),
                        child: TextField(
                          controller: _questionController,
                          maxLength: 200,
                          maxLines: null,
                          expands: true,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? appDarkTextPrimary
                                : appLightTextPrimary,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Ask a question...',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 14.h,
                            ),
                          ),
                        ),
                      ),
                      verticalSpace(8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${_questionController.text.length}/200 characters',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? appDarkTextSecondary
                                : appLightTextSecondary,
                          ),
                        ),
                      ),
                      verticalSpace(20),
                      ...List.generate(
                        _optionControllers.length,
                            (index) => Padding(
                          padding: EdgeInsets.only(bottom: 18.h),
                          child: _RemovableOptionRow(
                            hint: 'Option ${index + 1}',
                            controller: _optionControllers[index],
                            onRemove: () => _removeOption(index),
                          ),
                        ),
                      ),
                      _AddRemoveOptionRow(
                        onAddOption: _addOption,
                        onRemoveAll: _removeAll,
                      ),
                      verticalSpace(30),
                      _PollDurationRow(
                        value: expiresInDays,
                        expireDaysController: _expireDaysController,
                        onChanged: (value) {
                          pollController.setExpiry(
                            expiresInDaysValue: value,
                            expireDaysValue:
                            int.tryParse(_expireDaysController.text) ?? 0,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RemovableOptionRow extends StatelessWidget {
  final String hint;
  final TextEditingController controller;
  final VoidCallback onRemove;

  const _RemovableOptionRow({
    required this.hint,
    required this.controller,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: const InputDecorationTheme(
                    border: InputBorder.none,
                  ),
                ),
                child: TextField(
                  controller: controller,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w400,
                    color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    hintText: hint,
                    hintStyle: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w400,
                      color: isDark
                          ? appDarkTextSecondary
                          : appLightTextSecondary,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: onRemove,
              child: Icon(
                Icons.close,
                size: 24.sp,
                color: isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
            ),
          ],
        ),
        verticalSpace(10),
        Divider(
          height: 1,
          thickness: 1,
          color: isDark ? appDarkBorder : appLightBorder,
        ),
      ],
    );
  }
}

class _AddRemoveOptionRow extends StatelessWidget {
  final VoidCallback onAddOption;
  final VoidCallback onRemoveAll;

  const _AddRemoveOptionRow({
    required this.onAddOption,
    required this.onRemoveAll,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Row(
      children: [
        GestureDetector(
          onTap: onAddOption,
          child: Row(
            children: [
              Icon(
                Icons.add,
                size: 24.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
              horizontalSpace(10),
              Text(
                'Add option',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onRemoveAll,
          child: Row(
            children: [
              Text(
                'Remove all',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                  color:
                  isDark ? appDarkTextSecondary : appLightTextSecondary,
                ),
              ),
              horizontalSpace(8),
              Icon(
                Icons.close,
                size: 22.sp,
                color: isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PollDurationRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final TextEditingController expireDaysController;

  const _PollDurationRow({
    required this.value,
    required this.onChanged,
    required this.expireDaysController,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(
          height: 1,
          thickness: 1,
          color: isDark ? appDarkBorder : appLightBorder,
        ),
        verticalSpace(14),
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 24.sp,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
            horizontalSpace(10),
            Expanded(
              child: Text(
                'Poll Duration',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
            ),
            Switch(
              thumbIcon: WidgetStateProperty.all(
                const Icon(Icons.circle, color: Colors.white),
              ),
              activeTrackColor: gradientBlue,
              inactiveTrackColor: const Color(0XFF475569),
              trackOutlineColor:
              WidgetStateProperty.all(Colors.transparent),
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
        verticalSpace(4),
        Padding(
          padding: EdgeInsets.only(left: 34.w),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              value ? 'Expires in (days)' : 'Poll will never expire',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w400,
                color:
                isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
            ),
          ),
        ),
        if (value) ...[
          verticalSpace(10),
          Padding(
            padding: EdgeInsets.only(left: 34.w),
            child: SizedBox(
              width: 120.w,
              height: 38.h,
              child: TextField(
                controller: expireDaysController,
                keyboardType: TextInputType.number,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w400,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 8.h,
                  ),
                  hintText: '0',
                  hintStyle: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w400,
                    color: isDark
                        ? appDarkTextSecondary
                        : appLightTextSecondary,
                  ),
                  filled: false,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide: BorderSide(
                      color: isDark ? appDarkBorder : appLightBorder,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide: BorderSide(
                      color: isDark ? appDarkBorder : appLightBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide: BorderSide(
                      color: isDark ? appDarkBorder : appLightBorder,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
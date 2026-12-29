import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../domain/entities/create_poll/tag_user_entity.dart';
import '../../gen/assets.gen.dart';
import 'controller/create_poll_controller.dart';

class TagPeopleScreen extends StatefulWidget {
  const TagPeopleScreen({super.key});

  @override
  State<TagPeopleScreen> createState() => _TagPeopleScreenState();
}

class _TagPeopleScreenState extends State<TagPeopleScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final CreatePollController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<CreatePollController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      controller.searchUsers(query: '');
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _saveAndBack() {
    controller.update();
    Navigator.pop(context, true);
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
              onPressed: _saveAndBack,
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 20.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            title: Text(
              'Tag people',
              style: ContextExtension(context).textTheme.headlineMedium,
            ),
            actions: [
              TextButton(
                onPressed: _saveAndBack,
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [gradientBlue, gradientPurple],
                  ).createShader(bounds),
                  child: Text(
                    'Save',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              horizontalSpace(6),
            ],
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(1.h),
              child: Container(
                height: 1.h,
                color: isDark ? appDarkBorder : appLightBorder,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 0),
              child: Column(
                children: [
                  _SearchBar(
                    controller: _searchController,
                    onChanged: (value) {
                      pollController.searchUsers(query: value);
                    },
                  ),
                  verticalSpace(16),
                  Expanded(
                    child: pollController.isUsersLoading
                        ? const Center(child: CircularProgressIndicator())
                        : pollController.usersError.isNotEmpty
                        ? Center(child: Text(pollController.usersError))
                        : ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: pollController.availableUsers.length,
                      separatorBuilder: (_, __) => verticalSpace(18),
                      itemBuilder: (context, index) {
                        final user =
                        pollController.availableUsers[index];

                        return _TagUserTile(
                          user: user,
                          isSelected:
                          pollController.isUserSelected(user),
                          onTap: () {
                            pollController.toggleUser(user);
                            setState(() {});
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchBar({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      height: 44.h,
      decoration: BoxDecoration(
        color: isDark ? appDarkCardBG : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(
          color: isDark ? appDarkBorder : const Color(0xFFD1D9E6),
          width: 1.w,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          inputDecorationTheme: const InputDecorationTheme(
            border: InputBorder.none,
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
            border: InputBorder.none,
            hintText: 'Type to search',
            hintStyle: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w400,
              color: isDark ? appDarkTextSecondary : appLightTextSecondary,
            ),
            contentPadding: EdgeInsets.symmetric(vertical: 11.h),
            prefixIcon: Padding(
              padding: EdgeInsets.only(left: 14.w, right: 8.w),
              child: Icon(
                Icons.search,
                size: 25.sp,
                color: isDark ? appDarkTextSecondary : appLightGrey600,
              ),
            ),
            prefixIconConstraints: BoxConstraints(
              minWidth: 44.w,
            ),
          ),
        ),
      ),
    );
  }
}

class _TagUserTile extends StatelessWidget {
  final TagUserEntity user;
  final bool isSelected;
  final VoidCallback onTap;

  const _TagUserTile({
    required this.user,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 18.r,
            backgroundImage: (user.image != null && user.image!.isNotEmpty)
                ? NetworkImage(user.image!)
                : AssetImage(Assets.images.dummyProfileImageLogo),
          ),
          horizontalSpace(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color:
                    isDark ? appDarkTextPrimary : appLightTextPrimary,
                  ),
                ),
                verticalSpace(2),
                Text(
                  '@${user.username}',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w400,
                    color: isDark
                        ? appDarkTextSecondary
                        : appLightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          _CheckBoxSquare(
            isSelected: isSelected,
          ),
        ],
      ),
    );
  }
}

class _CheckBoxSquare extends StatelessWidget {
  final bool isSelected;

  const _CheckBoxSquare({
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      width: 18.w,
      height: 18.w,
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF7D66FF) : Colors.transparent,
        borderRadius: BorderRadius.circular(2.r),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF7D66FF)
              : (isDark ? appDarkTextSecondary : appLightTextSecondary),
          width: 1.4.w,
        ),
      ),
      child: isSelected
          ? Icon(
        Icons.check,
        size: 12.sp,
        color: Colors.white,
      )
          : null,
    );
  }
}
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../domain/entities/create_poll/shared_poll_details_entity.dart';
import '../../gen/assets.gen.dart';
import 'binding/shared_poll_binding.dart';
import 'controller/shared_poll_controller.dart';

class SharedPollScreen extends StatelessWidget {
  final int pollId;

  const SharedPollScreen({
    super.key,
    required this.pollId,
  });

  @override
  Widget build(BuildContext context) {
    SharedPollBinding().dependencies();
    final controller = Get.find<SharedPollController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchSharedPoll(pollId: pollId);
    });

    final isDark = ContextExtension(context).isDarkMode;

    return GetBuilder<SharedPollController>(
      builder: (c) {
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
              'Poll',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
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
            child: c.isLoading
                ? const Center(child: CircularProgressIndicator())
                : c.error.isNotEmpty
                ? Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Text(
                  c.error,
                  textAlign: TextAlign.center,
                ),
              ),
            )
                : c.poll == null
                ? const SizedBox.shrink()
                : SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SharedPollHeader(
                    poll: c.poll!,
                    timeAgo: c.timeAgo(c.poll!.createdAt),
                  ),
                  verticalSpace(10),
                  Text(
                    c.extractQuestion(c.poll!.title),
                    style: context.bodyMedium?.copyWith(height: 1.5),
                  ),
                  if (c.extractHashtag().trim().isNotEmpty) ...[
                    verticalSpace(6),
                    Text(
                      c.extractHashtag(),
                      style: context.bodyMedium?.copyWith(
                        color: appTextBlue,
                        fontWeight: FontWeight.w400,
                        height: 1.5,
                      ),
                    ),
                  ],
                  verticalSpace(10),
                  _SharedPollBody(poll: c.poll!),
                  verticalSpace(15),
                  _SharedActionsRow(poll: c.poll!),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SharedPollHeader extends StatelessWidget {
  final SharedPollDetailsEntity poll;
  final String timeAgo;

  const _SharedPollHeader({
    required this.poll,
    required this.timeAgo,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 16.r,
          backgroundImage: (poll.profileImage != null &&
              poll.profileImage!.trim().isNotEmpty)
              ? NetworkImage(poll.profileImage!.trim())
              : AssetImage(Assets.images.dummyProfileImageLogo),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                poll.userName,
                style: context.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(timeAgo, style: context.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _SharedPollBody extends StatelessWidget {
  final SharedPollDetailsEntity poll;

  const _SharedPollBody({
    required this.poll,
  });

  @override
  Widget build(BuildContext context) {
    if (poll.pollType == 'text_only') {
      return _SharedTextPoll(poll: poll);
    }

    if (poll.pollType == 'single_image') {
      return Column(
        children: [
          if ((poll.imageFullUrl ?? '').isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: Image.network(
                poll.imageFullUrl!,
                width: double.infinity,
                height: 200.h,
                fit: BoxFit.cover,
              ),
            ),
          SizedBox(height: 12.h),
          _SharedTextPoll(poll: poll),
        ],
      );
    }

    return _SharedImagePoll(poll: poll);
  }
}

class _SharedTextPoll extends StatelessWidget {
  final SharedPollDetailsEntity poll;

  const _SharedTextPoll({
    required this.poll,
  });

  @override
  Widget build(BuildContext context) {
    final totalVotes = poll.voteCount;

    return Column(
      children: List.generate(poll.options.length, (i) {
        final opt = poll.options[i];
        final percent =
        totalVotes == 0 ? 0.0 : (opt.voteCount / totalVotes);
        final percentText = (percent * 100).round();
        final isSelected = poll.myReaction.votedOptionId == opt.id;

        return Padding(
          padding: EdgeInsets.only(
            bottom: i == poll.options.length - 1 ? 0 : 10.h,
          ),
          child: Container(
            height: 48.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: context.colorScheme.outline),
              color: isSelected
                  ? gradientPurple.withOpacity(0.3)
                  : Colors.white.withOpacity(0.04),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: percent.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? const LinearGradient(
                            colors: [Color(0xFFBE9DF6), Color(0xFFA5C7F1)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          )
                              : null,
                          color: isSelected
                              ? null
                              : context.colorScheme.secondaryContainer,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    child: Center(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              opt.title,
                              style: context.bodyMedium?.copyWith(
                                color: isSelected ? Colors.white : null,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            "${opt.voteCount} votes",
                            style: context.bodySmall,
                          ),
                          SizedBox(width: 10.w),
                          Text(
                            "$percentText%",
                            style: context.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _SharedImagePoll extends StatelessWidget {
  final SharedPollDetailsEntity poll;

  const _SharedImagePoll({
    required this.poll,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 4.w,
        mainAxisSpacing: 4.h,
        childAspectRatio: 0.9,
      ),
      itemCount: poll.options.length,
      itemBuilder: (context, index) {
        final option = poll.options[index];

        return ClipRRect(
          borderRadius: BorderRadius.circular(8.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if ((option.image ?? '').isNotEmpty)
                Image.network(
                  option.image!,
                  fit: BoxFit.cover,
                )
              else
                Container(
                  color: context.colorScheme.secondaryContainer,
                ),
              Positioned(
                left: 12.w,
                right: 12.w,
                bottom: 12.h,
                child: Text(
                  option.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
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

class _SharedActionsRow extends StatelessWidget {
  final SharedPollDetailsEntity poll;

  const _SharedActionsRow({
    required this.poll,
  });

  @override
  Widget build(BuildContext context) {
    final actionColor = ContextExtension(context).isDarkMode
        ? appDarkTextSecondary
        : appLightTextSecondary;

    return Row(
      children: [
        Icon(Icons.favorite_border, size: 24.sp, color: actionColor),
        horizontalSpace(8),
        Text(
          '${poll.reactCount}',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            color: actionColor,
          ),
        ),
        horizontalSpace(48),
        Icon(Icons.mode_comment_outlined, size: 23.sp, color: actionColor),
        horizontalSpace(8),
        Text(
          '${poll.commentCount}',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            color: actionColor,
          ),
        ),
        const Spacer(),
        Icon(Icons.public, size: 22.sp, color: actionColor),
        const Spacer(),
        Icon(Icons.share_outlined, size: 22.sp, color: actionColor),
      ],
    );
  }
}
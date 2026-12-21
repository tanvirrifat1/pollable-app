import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/create_poll/boost_poll_screen.dart';
import 'package:davebarzz/presentation/create_poll/poll_insights_screen.dart';
import 'package:davebarzz/presentation/home/home.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../config/api_constants.dart';
import '../../../gen/assets.gen.dart';
import '../../common_widgets/user_social_action_helper.dart';
import '../../home/binding/other_profile_binding.dart';
import '../../home/other_profile_view.dart';

class CreatePollDynamicCard extends StatefulWidget {
  final PollFeedItem item;
  final bool showInsightAndBoostRow;
  final bool showActions;

  final ValueChanged<int>? onVote;
  final ValueChanged<int>? onOptionTap;
  final VoidCallback? onReactTap;
  final VoidCallback? onReactCountTap;
  final VoidCallback? onCommentTap;
  final VoidCallback? onDemographyTap;
  final VoidCallback? onShareTap;
  final VoidCallback? onBookmarkTap;
  final VoidCallback? onMoreTap;

  const CreatePollDynamicCard({
    super.key,
    required this.item,
    this.showInsightAndBoostRow = false,
    this.showActions = true,
    this.onVote,
    this.onOptionTap,
    this.onReactTap,
    this.onReactCountTap,
    this.onCommentTap,
    this.onDemographyTap,
    this.onShareTap,
    this.onBookmarkTap,
    this.onMoreTap,
  });

  @override
  State<CreatePollDynamicCard> createState() => _CreatePollDynamicCardState();
}

class _CreatePollDynamicCardState extends State<CreatePollDynamicCard> {
  late PollFeedItem item;

  @override
  void didUpdateWidget(covariant CreatePollDynamicCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item) {
      item = widget.item;
    }
  }

  @override
  void initState() {
    super.initState();
    item = widget.item;
  }

  List<String> _splitHashtags(String text) {
    return text
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  void _vote(int index) {
    if (widget.onVote != null) {
      widget.onVote!(index);
      return;
    }

    if (item.isVoted) return;
    if (index < 0 || index >= item.options.length) return;

    setState(() {
      item.isVoted = true;
      for (int i = 0; i < item.options.length; i++) {
        item.options[i].isChosen = i == index;
      }
      item.options[index].votes += 1;
    });
  }

  void _handleOptionTap(int index) {
    if (item.isVoted) {
      widget.onOptionTap?.call(index);
      return;
    }

    _vote(index);
  }

  void _toggleReaction() {
    if (widget.onReactTap != null) {
      widget.onReactTap!();
      return;
    }

    setState(() {
      final wasReacted = item.isReacted;
      item.isReacted = !wasReacted;
      item.likes = wasReacted
          ? (item.likes > 0 ? item.likes - 1 : 0)
          : item.likes + 1;
    });
  }

  void _toggleBookmark() {
    if (widget.onBookmarkTap != null) {
      widget.onBookmarkTap!();
      return;
    }

    setState(() {
      item.isBookmarked = !item.isBookmarked;
    });
  }

  @override
  Widget build(BuildContext context) {
    item = widget.item;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PreviewHeader(
          item: item,
          onMoreTap: widget.onMoreTap,
        ),
        SizedBox(height: 18.h),
        Text(
          item.question,
          style: TextStyle(
            fontSize: 16.sp,
            height: 1.45,
            fontWeight: FontWeight.w400,
            color: context.isDarkMode ? appDarkTextSecondary : appLightTextSecondary,
          ),
        ),
        if (item.hashtag.trim().isNotEmpty) ...[
          SizedBox(height: 10.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 4.h,
            children: _splitHashtags(item.hashtag).map((tag) {
              return Text(
                tag,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF3B82F6),
                ),
              );
            }).toList(),
          ),
        ],
        SizedBox(height: 10.h),
        _PreviewPollBody(
          item: item,
          onVote: _handleOptionTap,
        ),
        SizedBox(height: 15.h),
        if (widget.showInsightAndBoostRow) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () {
                  context.screenPush(
                    PollInsightsScreen(
                      item: item,
                    ),
                  );
                },
                child: Text(
                  'See insights',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4F7BFF),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  context.screenPush(
                    BoostPollScreen(
                      item: item,
                    ),
                  );
                },
                child: Container(
                  height: 44.h,
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [gradientBlue, gradientPurple],
                    ),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    'Boost Poll',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 15.h),
        ],
        if (widget.showActions)
          _PreviewActionsRow(
            item: item,
            onReactTap: _toggleReaction,
            onReactCountTap: widget.onReactCountTap,
            onCommentTap: widget.onCommentTap,
            onDemographyTap: widget.onDemographyTap,
            onBookmarkTap: _toggleBookmark,
            onShareTap: widget.onShareTap,
          ),
      ],
    );
  }
}

class _PreviewHeader extends StatelessWidget {
  final PollFeedItem item;
  final VoidCallback? onMoreTap;

  const _PreviewHeader({
    required this.item,
    this.onMoreTap,
  });

  String _displayName(TaggedPersonItem person) {
    return person.name.trim().isNotEmpty
        ? person.name.trim()
        : person.username.replaceAll('@', '').trim();
  }

  String _displayUsername(TaggedPersonItem person) {
    final username = person.username.trim();

    if (username.isEmpty) return '';

    return username.startsWith('@') ? username : '@$username';
  }

  ImageProvider _taggedPersonAvatar(String imageUrl) {
    final raw = imageUrl.trim();

    if (raw.isEmpty || raw == 'null') {
      return AssetImage(Assets.images.dummyProfileImageLogo);
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return NetworkImage(raw);
    }

    if (raw.startsWith('/')) {
      return NetworkImage('${ApiConstants.baseUrl}$raw');
    }

    return NetworkImage(raw);
  }

  void _openTaggedPeoplePopup(
      BuildContext context,
      List<TaggedPersonItem> people,
      ) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          constraints: BoxConstraints(
            maxHeight: 420.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tagged People',
                        style: context.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(
                        Icons.close,
                        size: 20.r,
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 6.h),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: people.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    color: appDarkBorder.withOpacity(0.3),
                  ),
                  itemBuilder: (context, index) {
                    final person = people[index];

                    return ListTile(
                      onTap: () {
                        Navigator.pop(context);

                        openSmartUserProfile(
                          context,
                          userId: person.id,
                          name: _displayName(person),
                          username: _displayUsername(person),
                          imageUrl: person.profileImageUrl,
                        );
                      },
                      leading: CircleAvatar(
                        radius: 22.r,
                        backgroundImage: _taggedPersonAvatar(
                          person.profileImageUrl,
                        ),
                      ),
                      title: VerifiedNameRow(
                        name: _displayName(person),
                        isPremium: person.isPremium,
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        _displayUsername(person),
                        style: context.bodySmall,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FollowIconButton(
                            userId: person.id,
                            initialFollowing: person.isFollowing,
                          ),
                          SizedBox(width: 8.w),
                          UserActionMoreButton(
                            userId: person.id,
                            name: _displayName(person),
                            username: _displayUsername(person),
                            imageUrl: person.profileImageUrl,
                            initialFollowing: person.isFollowing,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _taggedPeopleSpans(
      BuildContext context,
      TextStyle normalStyle,
      TextStyle boldStyle,
      ) {
    final taggedPeople = item.taggedPeople;

    if (taggedPeople.isEmpty) return [];

    final firstPerson = taggedPeople[0];

    if (taggedPeople.length == 1) {
      return [
        TextSpan(
          text: ' is with ',
          style: normalStyle,
        ),
        TextSpan(
          text: _displayName(firstPerson),
          style: boldStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              _openTaggedPeoplePopup(context, taggedPeople);
            },
        ),
      ];
    }

    final secondPerson = taggedPeople[1];

    if (taggedPeople.length == 2) {
      return [
        TextSpan(
          text: ' is with ',
          style: normalStyle,
        ),
        TextSpan(
          text: _displayName(firstPerson),
          style: boldStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              _openTaggedPeoplePopup(context, taggedPeople);
            },
        ),
        TextSpan(
          text: ' and ',
          style: normalStyle,
        ),
        TextSpan(
          text: _displayName(secondPerson),
          style: boldStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              _openTaggedPeoplePopup(context, taggedPeople);
            },
        ),
      ];
    }

    return [
      TextSpan(
        text: ' is with ',
        style: normalStyle,
      ),
      TextSpan(
        text: _displayName(firstPerson),
        style: boldStyle,
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            _openTaggedPeoplePopup(context, taggedPeople);
          },
      ),
      TextSpan(
        text: ' and ',
        style: normalStyle,
      ),
      TextSpan(
        text: '${taggedPeople.length - 1} others',
        style: boldStyle,
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            _openTaggedPeoplePopup(context, taggedPeople);
          },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    final normalTaggedStyle = TextStyle(
      fontSize: 15.sp,
      fontWeight: FontWeight.w400,
      color: isDark ? appDarkTextSecondary : appLightTextSecondary,
    );

    final boldTaggedStyle = TextStyle(
      fontSize: 15.sp,
      fontWeight: FontWeight.w700,
      color: isDark ? appDarkTextPrimary : appLightTextPrimary,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 18.r,
          backgroundImage: item.profileImageUrl != null &&
              item.profileImageUrl!.trim().isNotEmpty
              ? NetworkImage(item.profileImageUrl!)
              : AssetImage(Assets.images.dummyProfileImageLogo),
        ),
        horizontalSpace(10),
        Expanded(
          child: item.taggedPeople.isNotEmpty
              ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 15.sp,
                    height: 1.35,
                    color: isDark
                        ? appDarkTextPrimary
                        : appLightTextPrimary,
                  ),
                  children: [
                    TextSpan(
                      text: item.userName,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? appDarkTextPrimary
                            : appLightTextPrimary,
                      ),
                    ),
                    ..._taggedPeopleSpans(
                      context,
                      normalTaggedStyle,
                      boldTaggedStyle,
                    ),
                  ],
                ),
              ),
              verticalSpace(2),
              Text(
                item.timeAgo,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w400,
                  color: isDark
                      ? appDarkTextSecondary
                      : appLightTextSecondary,
                ),
              ),
            ],
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.userName,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? appDarkTextPrimary
                      : appLightTextPrimary,
                ),
              ),
              verticalSpace(2),
              Text(
                item.userHandle,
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
        GestureDetector(
          onTap: onMoreTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.only(top: 2.h, left: 8.w, bottom: 8.h),
            child: Icon(
              Icons.more_vert,
              size: 22.sp,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _PreviewPollBody extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;

  const _PreviewPollBody({
    required this.item,
    required this.onVote,
  });

  @override
  Widget build(BuildContext context) {
    switch (item.pollType) {
      case PollType.text:
        return Column(
          children: List.generate(
            item.options.length,
                (index) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: _TextPollOptionCard(
                option: item.options[index],
                isVoted: item.isVoted,
                onTap: () => onVote(index),
              ),
            ),
          ),
        );

      case PollType.imageText:
        return Column(
          children: [
            _SmartImage(
              path: item.headerImageUrl,
              height: 200.h,
            ),
            SizedBox(height: 12.h),
            ...List.generate(
              item.options.length,
                  (index) => Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: _TextPollOptionCard(
                  option: item.options[index],
                  isVoted: item.isVoted,
                  onTap: () => onVote(index),
                ),
              ),
            ),
          ],
        );

      case PollType.image:
        return GridView.builder(
          itemCount: item.options.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 6.w,
            mainAxisSpacing: 6.h,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            return _ImagePollOptionCard(
              option: item.options[index],
              isVoted: item.isVoted,
              onTap: () => onVote(index),
            );
          },
        );
    }
  }
}

class _TextPollOptionCard extends StatelessWidget {
  final PollOption option;
  final bool isVoted;
  final VoidCallback onTap;

  const _TextPollOptionCard({
    required this.option,
    required this.isVoted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = option.isChosen;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFEEF4FF)
              : (context.isDarkMode ? appDarkCardBG : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: selected ? const Color(0xFF4F7BFF) : context.colorScheme.outline,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option.title,
                style: context.bodyMedium,
              ),
            ),
            if (isVoted)
              Text(
                '${option.votes}',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: context.isDarkMode ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ImagePollOptionCard extends StatelessWidget {
  final PollOption option;
  final bool isVoted;
  final VoidCallback onTap;

  const _ImagePollOptionCard({
    required this.option,
    required this.isVoted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = option.isChosen;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: selected ? const Color(0xFF4F7BFF) : context.colorScheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _SmartImage(path: option.imageUrl),
            Positioned(
              left: 10.w,
              right: 10.w,
              bottom: 10.h,
              child: Text(
                option.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            if (isVoted)
              Positioned(
                top: 10.h,
                right: 10.w,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    '${option.votes}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PreviewActionsRow extends StatelessWidget {
  final PollFeedItem item;
  final VoidCallback onReactTap;
  final VoidCallback? onReactCountTap;
  final VoidCallback? onCommentTap;
  final VoidCallback? onDemographyTap;
  final VoidCallback onBookmarkTap;
  final VoidCallback? onShareTap;

  const _PreviewActionsRow({
    required this.item,
    required this.onReactTap,
    this.onReactCountTap,
    this.onCommentTap,
    this.onDemographyTap,
    required this.onBookmarkTap,
    this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    final actionColor =
    context.isDarkMode ? appDarkTextSecondary : appLightTextSecondary;

    return Row(
      children: [
        GestureDetector(
          onTap: onReactTap,
          child: Icon(
            item.isReacted ? Icons.favorite : Icons.favorite_border,
            size: 24.sp,
            color: item.isReacted ? Colors.red : actionColor,
          ),
        ),
        horizontalSpace(8),
        GestureDetector(
          onTap: onReactCountTap,
          behavior: HitTestBehavior.opaque,
          child: Text(
            '${item.likes}',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              color: actionColor,
            ),
          ),
        ),
        horizontalSpace(40),
        GestureDetector(
          onTap: onCommentTap,
          behavior: HitTestBehavior.opaque,
          child: Icon(Icons.mode_comment_outlined, size: 23.sp, color: actionColor),
        ),
        horizontalSpace(8),
        GestureDetector(
          onTap: onCommentTap,
          behavior: HitTestBehavior.opaque,
          child: Text(
            '${item.comments}',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              color: actionColor,
            ),
          ),
        ),
        horizontalSpace(40),
        GestureDetector(
          onTap: onDemographyTap,
          behavior: HitTestBehavior.opaque,
          child: Icon(Icons.bar_chart_rounded, size: 23.sp, color: actionColor),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onBookmarkTap,
          child: Icon(
            item.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            size: 24.sp,
            color: actionColor,
          ),
        ),
        horizontalSpace(18),
        GestureDetector(
          onTap: onShareTap,
          child: Icon(Icons.share_outlined, size: 22.sp, color: actionColor),
        ),
      ],
    );
  }
}

class _SmartImage extends StatelessWidget {
  final String? path;
  final double? height;

  const _SmartImage({
    required this.path,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (path == null || path!.trim().isEmpty) {
      return Container(
        height: height,
        color: context.isDarkMode ? appDarkCardBG : const Color(0xFFF3F4F6),
        child: Center(
          child: Icon(
            Icons.image_outlined,
            color: context.isDarkMode ? appDarkTextSecondary : appLightTextSecondary,
          ),
        ),
      );
    }

    if (path!.startsWith('data:image/')) {
      try {
        final bytes = base64Decode(path!.split(',').last);
        return Image.memory(
          Uint8List.fromList(bytes),
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      } catch (_) {}
    }

    if (path!.startsWith('http')) {
      return Image.network(
        path!,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    }

    final file = File(path!);
    if (file.existsSync()) {
      return Image.file(
        file,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    }

    return Container(
      height: height,
      color: context.isDarkMode ? appDarkCardBG : const Color(0xFFF3F4F6),
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: context.isDarkMode ? appDarkTextSecondary : appLightTextSecondary,
        ),
      ),
    );
  }
}
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/domain/entities/create_poll/draft_poll_entity.dart';
import 'package:davebarzz/presentation/create_poll/controller/all_draft_polls_controller.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../gen/assets.gen.dart';
import '../common_widgets/user_social_action_helper.dart';
import '../home/binding/other_profile_binding.dart';
import '../home/home.dart' as home;
import '../home/other_profile_view.dart';
import 'binding/create_poll_binding.dart';
import 'controller/create_poll_controller.dart';
import 'create_image_per_option_poll_screen.dart';
import 'create_single_image_poll_screen.dart';
import 'create_text_only_poll_screen.dart';

class AllDraftPollsScreen extends StatefulWidget {
  const AllDraftPollsScreen({super.key});

  @override
  State<AllDraftPollsScreen> createState() => _AllDraftPollsScreenState();
}

class _AllDraftPollsScreenState extends State<AllDraftPollsScreen> {
  late final AllDraftPollsController draftsController;

  @override
  void initState() {
    super.initState();

    draftsController = Get.find<AllDraftPollsController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      draftsController.fetchDrafts();
    });
  }

  home.PollType _draftPollTypeToPollType(DraftPollEntity poll) {
    if (poll.pollType == 'text_only') {
      return home.PollType.text;
    }

    if (poll.pollType == 'single_image') {
      return home.PollType.imageText;
    }

    if (poll.pollType == 'multiple_images') {
      return home.PollType.image;
    }

    final hasOptionImage = poll.options.any(
          (e) => (e.image ?? '').trim().isNotEmpty,
    );

    if (hasOptionImage) return home.PollType.image;

    return home.PollType.text;
  }

  String _draftHashtags(List<DraftPollTagEntity> tags) {
    return tags
        .map((e) => e.title.trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.startsWith('#') ? e : '#$e')
        .join(' ');
  }

  List<home.TaggedPersonItem> _draftTaggedPeople(DraftPollEntity draft) {
    return draft.taggedPeople
        .map(
          (person) => home.TaggedPersonItem(
        id: person.id,
        name: person.name,
        username: person.username,
        phone: '',
        profileImageUrl: person.profileImage,
        isFollowing: false,
        isPremium: false,
      ),
    )
        .toList();
  }

  /// Older backends sent bare /media/... paths over the WebSocket.
  String? _absoluteMediaUrl(String? url) {
    if (url == null || url.isEmpty || url.startsWith('http')) return url;
    return '${ApiConstants.mediaBaseUrl}${url.startsWith('/') ? '' : '/'}$url';
  }

  home.PollFeedItem _draftToPollFeedItem(DraftPollEntity draft) {
    final pollType = _draftPollTypeToPollType(draft);

    return home.PollFeedItem(
      id: draft.id,
      pollType: pollType,
      isPollOfDay: false,
      userName: draft.userInfo.name.isNotEmpty
          ? draft.userInfo.name
          : draft.userInfo.username,
      timeAgo: '',
      question: draft.title,
      hashtag: _draftHashtags(draft.tags),
      profileImageUrl: draft.userInfo.profileImage,
      headerImageUrl: _absoluteMediaUrl(
        (draft.imageFullUrl ?? '').isNotEmpty ? draft.imageFullUrl : draft.image,
      ),
      options: draft.options
          .map(
            (option) => home.PollOption(
          id: option.id,
          title: option.title,
          imageUrl: _absoluteMediaUrl(option.image),
          votes: 0,
          isChosen: false,
        ),
      )
          .toList(),
      likes: 0,
      comments: 0,
      isVoted: false,
      isReacted: false,
      isVoteCountNormalized: true,
      isBookmarked: false,
      voteAnonymously: false,
      votePeople: const [],
      reactPeople: const [],
      taggedPeople: _draftTaggedPeople(draft),
      userId: draft.userInfo.id ?? 0,
      userHandle: '@${draft.userInfo.username}',
      isAnonymous: draft.isAnonymous,
      isMyPoll: true,
      privacy: draft.privacy,
      allowComment: draft.allowComment,
      topics: draft.topics
          .map(
            (topic) => home.PollTopicItem(
          id: topic.id,
          title: topic.title,
          image: topic.image ?? '',
        ),
      )
          .toList(),
    );
  }

  void _openEditDraftPoll(
      BuildContext context,
      DraftPollEntity draft,
      ) {
    CreatePollBinding().dependencies();

    final createPollController = Get.find<CreatePollController>();
    createPollController.resetForm();

    final item = _draftToPollFeedItem(draft);
    createPollController.startEditPoll(item: item, isDraft: true);
    // PollFeedItem has no duration; restore the draft's expiry (minutes → days).
    if (draft.duration > 0) {
      createPollController.setExpiry(
        expiresInDaysValue: true,
        expireDaysValue: (draft.duration / (24 * 60)).ceil(),
      );
    }

    Widget screen;

    switch (item.pollType) {
      case home.PollType.text:
        screen = const CreateTextOnlyPollScreen();
        break;
      case home.PollType.imageText:
        screen = const CreateSingleImagePollScreen();
        break;
      case home.PollType.image:
        screen = const CreateImagePerOptionPollScreen();
        break;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _publishDraftPoll(
    BuildContext context,
    AllDraftPollsController controller,
    DraftPollEntity poll,
  ) async {
    final success = await controller.publishDraft(pollId: poll.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          success ? 'Poll published' : 'Failed to publish poll. Please try again.',
        ),
      ),
    );
  }

  Future<void> _deleteDraftPoll(
      BuildContext context,
      AllDraftPollsController controller,
      DraftPollEntity draft,
      ) async {
    final success = await controller.deleteDraftPoll(
      pollId: draft.id,
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Draft poll deleted successfully'
              : 'Failed to delete draft poll',
        ),
      ),
    );

    if (success) {
      await controller.fetchDrafts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GetBuilder<AllDraftPollsController>(
      init: draftsController,
      builder: (controller) {
        return Scaffold(
          backgroundColor: isDark ? appDarkBackground : appLightBackground,
          appBar: AppBar(
            backgroundColor: isDark ? appDarkBackground : appLightBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: IconButton(
              onPressed: context.screenPop,
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 20.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            title: Text(
              'All Draft Polls',
              style: ContextExtension(context).textTheme.headlineMedium,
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
            child: Builder(
              builder: (_) {
                if (controller.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (controller.errorMessage != null &&
                    controller.drafts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      child: Text(
                        controller.errorMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: isDark
                              ? appDarkTextSecondary
                              : appLightTextSecondary,
                        ),
                      ),
                    ),
                  );
                }

                if (controller.drafts.isEmpty) {
                  return Center(
                    child: Text(
                      'No draft polls found',
                      style: TextStyle(
                        fontSize: 16.sp,
                        color: isDark
                            ? appDarkTextSecondary
                            : appLightTextSecondary,
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: controller.fetchDrafts,
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 26.h),
                    itemCount: controller.drafts.length,
                    separatorBuilder: (_, __) => SizedBox(height: 30.h),
                    itemBuilder: (context, index) {
                      final poll = controller.drafts[index];

                      return _DraftPollCard(
                        poll: poll,
                        taggedPeople: _draftTaggedPeople(poll),
                        timeAgo: controller.timeAgo(poll.createdAt),
                        hashtagText: controller.hashtagsFromTags(poll.tags),
                        isDeleting: controller.isDeletingDraft(poll.id),
                        isPublishing: controller.isPublishingDraft(poll.id),
                        onPublish: () {
                          _publishDraftPoll(context, controller, poll);
                        },
                        onEdit: () {
                          _openEditDraftPoll(context, poll);
                        },
                        onDelete: () {
                          _deleteDraftPoll(context, controller, poll);
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _DraftPollCard extends StatelessWidget {
  final DraftPollEntity poll;
  final List<home.TaggedPersonItem> taggedPeople;
  final String timeAgo;
  final String hashtagText;
  final bool isDeleting;
  final bool isPublishing;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPublish;

  const _DraftPollCard({
    required this.poll,
    required this.taggedPeople,
    required this.timeAgo,
    required this.hashtagText,
    required this.isDeleting,
    required this.isPublishing,
    required this.onEdit,
    required this.onDelete,
    required this.onPublish,
  });

  bool get _isTextOnly => poll.pollType == 'text_only';

  /// Header image + text options (backend poll_type 'single_image').
  bool get _isSingleImage => poll.pollType == 'single_image';

  String get _headerImageUrl =>
      (poll.imageFullUrl ?? '').isNotEmpty ? poll.imageFullUrl! : (poll.image ?? '');

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DraftHeader(
          name: poll.userInfo.name.isNotEmpty
              ? poll.userInfo.name
              : poll.userInfo.username,
          profileImage: poll.userInfo.profileImage,
          timeAgo: timeAgo,
          taggedPeople: taggedPeople,
          isDeleting: isDeleting,
          onDelete: onDelete,
        ),
        verticalSpace(18),
        Text(
          poll.title,
          style: TextStyle(
            fontSize: 16.sp,
            height: 1.45,
            fontWeight: FontWeight.w400,
            color: isDark ? appDarkTextSecondary : appLightTextSecondary,
          ),
        ),
        if (hashtagText.isNotEmpty) ...[
          verticalSpace(10),
          Text(
            hashtagText,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF3B82F6),
            ),
          ),
        ],
        verticalSpace(_isTextOnly ? 14 : 12),
        if (_isTextOnly)
          _DraftTextOptions(options: poll.options)
        else if (_isSingleImage) ...[
          if (_headerImageUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: Image.network(
                _headerImageUrl,
                height: 200.h,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => SizedBox(height: 200.h),
              ),
            ),
            if (poll.options.isNotEmpty) verticalSpace(12),
          ],
          _DraftTextOptions(options: poll.options),
        ] else
          _DraftImageGrid(options: poll.options),
        verticalSpace(22),
        Row(
          children: [
            Expanded(
              child: _DraftActionButton(
                title: 'Edit',
                isPrimary: false,
                onTap: onEdit,
              ),
            ),
            horizontalSpace(8),
            Expanded(
              child: _DraftActionButton(
                title: isPublishing ? 'Publishing...' : 'Publish',
                isPrimary: true,
                onTap: isPublishing ? () {} : onPublish,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DraftHeader extends StatelessWidget {
  final String name;
  final String? profileImage;
  final String timeAgo;
  final List<home.TaggedPersonItem> taggedPeople;
  final bool isDeleting;
  final VoidCallback onDelete;

  const _DraftHeader({
    required this.name,
    required this.profileImage,
    required this.timeAgo,
    required this.taggedPeople,
    required this.isDeleting,
    required this.onDelete,
  });

  String _displayName(home.TaggedPersonItem person) {
    return person.name.trim().isNotEmpty
        ? person.name.trim()
        : person.username.replaceAll('@', '').trim();
  }

  String _displayUsername(home.TaggedPersonItem person) {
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
      List<home.TaggedPersonItem> people,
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
    final isDark = ContextExtension(context).isDarkMode;
    final hasImage = (profileImage ?? '').isNotEmpty;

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
          backgroundImage: hasImage
              ? NetworkImage(profileImage!)
              : AssetImage(Assets.images.dummyProfileImageLogo),
        ),
        horizontalSpace(12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                taggedPeople.isEmpty
                    ? Text(
                  name,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? appDarkTextPrimary
                        : appLightTextPrimary,
                  ),
                )
                    : RichText(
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
                        text: name,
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
                  timeAgo,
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
        ),
        GestureDetector(
          onTap: isDeleting ? null : onDelete,
          child: isDeleting
              ? SizedBox(
            width: 22.sp,
            height: 22.sp,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
            ),
          )
              : Icon(
            Icons.delete_outline,
            size: 25.sp,
            color: const Color(0xFFFF3B30),
          ),
        ),
      ],
    );
  }
}

class _DraftImageGrid extends StatelessWidget {
  final List<DraftPollOptionEntity> options;

  const _DraftImageGrid({
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    final visibleOptions = options.take(4).toList();

    return Column(
      children: [
        for (int row = 0; row < ((visibleOptions.length + 1) ~/ 2); row++) ...[
          Row(
            children: [
              for (int col = 0; col < 2; col++) ...[
                if (col > 0) const SizedBox(width: 4),
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final index = row * 2 + col;

                      if (index >= visibleOptions.length) {
                        return SizedBox(height: 164.h);
                      }

                      final option = visibleOptions[index];

                      return _DraftImageCard(
                        imagePath: option.image,
                        title: option.title,
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
          if (row != ((visibleOptions.length + 1) ~/ 2) - 1)
            const SizedBox(height: 4),
        ],
      ],
    );
  }
}

class _DraftImageCard extends StatelessWidget {
  final String? imagePath;
  final String title;

  const _DraftImageCard({
    required this.imagePath,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = (imagePath ?? '').isNotEmpty;

    return Container(
      height: 164.h,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6.r),
        color: Colors.black12,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            Image.network(
              imagePath!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: Colors.black12,
              ),
            )
          else
            Container(
              color: Colors.black12,
            ),
          Positioned(
            left: 12.w,
            right: 12.w,
            bottom: 12.h,
            child: Text(
              title,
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
  }
}

class _DraftTextOptions extends StatelessWidget {
  final List<DraftPollOptionEntity> options;

  const _DraftTextOptions({
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    final visibleOptions = options.take(4).toList();

    return Column(
      children: [
        for (int i = 0; i < visibleOptions.length; i++) ...[
          _TextOptionBox(title: visibleOptions[i].title),
          if (i != visibleOptions.length - 1) verticalSpace(12),
        ],
      ],
    );
  }
}

class _TextOptionBox extends StatelessWidget {
  final String title;

  const _TextOptionBox({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      width: double.infinity,
      height: 44.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: isDark ? appDarkBorder : appLightBorder,
          width: 1.w,
        ),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16.sp,
          fontWeight: FontWeight.w400,
          color: isDark ? appDarkTextPrimary : appLightTextPrimary,
        ),
      ),
    );
  }
}

class _DraftActionButton extends StatelessWidget {
  final String title;
  final bool isPrimary;
  final VoidCallback onTap;

  const _DraftActionButton({
    required this.title,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPrimary
              ? null
              : (isDark ? appDarkCardBG : const Color(0xFFF3F4F6)),
          gradient: isPrimary
              ? const LinearGradient(
            colors: [gradientBlue, gradientPurple],
          )
              : null,
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
            color: isPrimary
                ? Colors.white
                : (isDark ? appDarkTextPrimary : appLightTextPrimary),
          ),
        ),
      ),
    );
  }
}
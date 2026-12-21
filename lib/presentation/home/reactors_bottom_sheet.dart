import 'package:davebarzz/presentation/home/other_profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/context_extension.dart';
import '../../gen/assets.gen.dart';
import '../common_widgets/user_social_action_helper.dart';

class ReactorsBottomSheet extends StatefulWidget {
  final List<ReactorItem> reactors;

  const ReactorsBottomSheet({
    super.key,
    required this.reactors,
  });

  @override
  State<ReactorsBottomSheet> createState() => _ReactorsBottomSheetState();
}

class _ReactorsBottomSheetState extends State<ReactorsBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  late List<ReactorItem> _filteredReactors;

  @override
  void initState() {
    super.initState();
    _filteredReactors = widget.reactors;
    _searchController.addListener(_filterUsers);
  }

  void _filterUsers() {
    final query = _searchController.text.trim().toLowerCase();

    setState(() {
      if (query.isEmpty) {
        _filteredReactors = widget.reactors;
      } else {
        _filteredReactors = widget.reactors.where((reactor) {
          return reactor.name.toLowerCase().contains(query) ||
              reactor.username.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_filterUsers)
      ..dispose();
    super.dispose();
  }

  void _goToOtherProfile(BuildContext context, ReactorItem reactor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtherProfileView(
          userId: reactor.userId,
          userName: reactor.name,
          userHandle: reactor.username,
          profileImageUrl: reactor.imageUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = context.colorScheme.outline.withOpacity(0.20);

    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: context.themeData.scaffoldBackgroundColor,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(20.r),
              ),
            ),
            child: Column(
              children: [
                SizedBox(height: 10.h),
                Container(
                  width: 44.w,
                  height: 5.h,
                  decoration: BoxDecoration(
                    color: context.colorScheme.outline.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                ),
                SizedBox(height: 14.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Reactions',
                          style: context.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 10.h),
                  child: Container(
                    height: 44.h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24.r),
                      border: Border.all(color: borderColor),
                      color: context.colorScheme.surface,
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: context.textTheme.bodyMedium,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Search',
                        hintStyle: context.textTheme.bodyMedium?.copyWith(
                          color: context.colorScheme.onSurface.withOpacity(0.5),
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: context.colorScheme.onSurface.withOpacity(0.65),
                          size: 24.r,
                        ),
                        contentPadding: EdgeInsets.symmetric(vertical: 11.h),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 24.h),
                    itemCount: _filteredReactors.length,
                    separatorBuilder: (_, __) => SizedBox(height: 18.h),
                    itemBuilder: (context, index) {
                      final reactor = _filteredReactors[index];

                      return Row(
                        children: [
                          GestureDetector(
                            onTap: () => _goToOtherProfile(context, reactor),
                            child: CircleAvatar(
                              radius: 20.r,
                              backgroundImage: reactor.imageUrl.isNotEmpty
                                  ? NetworkImage(reactor.imageUrl)
                                  : AssetImage(Assets.images.dummyProfileImageLogo),
                              /*child: reactor.imageUrl.isEmpty
                                  ? Text(
                                reactor.name.isNotEmpty
                                    ? reactor.name[0].toUpperCase()
                                    : '?',
                              )
                                  : null,*/
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _goToOtherProfile(context, reactor),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  VerifiedNameRow(
                                    name: reactor.name.isNotEmpty ? reactor.name : reactor.username,
                                    isPremium: reactor.isPremium,
                                    style: context.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    reactor.username,
                                    style:
                                    context.textTheme.bodySmall?.copyWith(
                                      color: context.colorScheme.onSurface
                                          .withOpacity(0.65),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FollowIconButton(
                                userId: reactor.userId,
                                initialFollowing: reactor.isFollowing,
                              ),
                              SizedBox(width: 8.w),
                              UserActionMoreButton(
                                userId: reactor.userId,
                                name: reactor.name,
                                username: reactor.username,
                                imageUrl: reactor.imageUrl,
                                initialFollowing: reactor.isFollowing,
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class ReactorItem {
  final int userId;
  final String username;
  final String name;
  final String imageUrl;
  final bool isFollowing;
  final bool isPremium;
  final String reaction;
  final String createdAt;

  const ReactorItem({
    required this.userId,
    required this.username,
    required this.name,
    required this.imageUrl,
    required this.isFollowing,
    this.isPremium = false,
    required this.reaction,
    required this.createdAt,
  });
}
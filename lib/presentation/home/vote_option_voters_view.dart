import 'dart:async';

import 'package:davebarzz/presentation/home/other_profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/context_extension.dart';
import '../common_widgets/anonymous_avatar_helper.dart';
import '../common_widgets/user_social_action_helper.dart';
import 'binding/other_profile_binding.dart';

class VoteOptionVotersView extends StatefulWidget {
  final String optionTitle;
  final List<VoterItem> voters;
  final int? pollId;
  final int? optionId;
  final Stream<int>? liveVoteStream;
  final Future<List<VoterItem>> Function({required int pollId})? fetchVoters;

  const VoteOptionVotersView({
    super.key,
    required this.optionTitle,
    required this.voters,
    this.pollId,
    this.optionId,
    this.liveVoteStream,
    this.fetchVoters,
  });

  @override
  State<VoteOptionVotersView> createState() => _VoteOptionVotersViewState();
}

class _VoteOptionVotersViewState extends State<VoteOptionVotersView> {
  final TextEditingController _searchController = TextEditingController();
  late List<VoterItem> _filteredVoters;
  StreamSubscription<int>? _voteSubscription;
  List<VoterItem> _allVoters = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _allVoters = widget.voters;
    _filteredVoters = _allVoters;
    _searchController.addListener(_filterUsers);

    _refreshVoters(); // ✅ screen open holei fresh API call

    _voteSubscription = widget.liveVoteStream?.listen((pollId) async {
      if (widget.pollId == null || widget.optionId == null) return;
      if (pollId != widget.pollId) return;

      await _refreshVoters();
    });
  }

  Future<void> _refreshVoters() async {
    if (widget.pollId == null ||
        widget.optionId == null ||
        widget.fetchVoters == null) {
      return;
    }

    setState(() => _isLoading = true);

    final voters = await widget.fetchVoters!(pollId: widget.pollId!);

    if (!mounted) return;

    setState(() {
      _allVoters = voters
          .where((voter) => voter.optionId == widget.optionId)
          .toList();

      _applyFilter();
      _isLoading = false;
    });
  }

  void _applyFilter() {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) {
      _filteredVoters = _allVoters;
    } else {
      _filteredVoters = _allVoters.where((voter) {
        return voter.name.toLowerCase().contains(query) ||
            voter.username.toLowerCase().contains(query);
      }).toList();
    }
  }

  void _filterUsers() {
    setState(_applyFilter);
  }

  @override
  void dispose() {
    _voteSubscription?.cancel();
    _searchController
      ..removeListener(_filterUsers)
      ..dispose();
    super.dispose();
  }

  void _goToOtherProfile(BuildContext context, VoterItem voter) {
    if (voter.userId == 0) return;

    OtherProfileBinding().dependencies();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtherProfileView(
          userId: voter.userId,
          userName: voter.name,
          userHandle: voter.username,
          profileImageUrl: voter.imageUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = context.colorScheme.outline.withOpacity(0.20);

    return Scaffold(
      backgroundColor: context.themeData.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 10.h),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20.r,
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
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
                ],
              ),
            ),
            Expanded(
              child: _isLoading && _filteredVoters.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.separated(
                padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 24.h),
                itemCount: _filteredVoters.length,
                separatorBuilder: (_, __) => SizedBox(height: 18.h),
                itemBuilder: (context, index) {
                  final voter = _filteredVoters[index];
                  print(voter.userId);
                  print(voter.imageUrl);

                  return Row(
                    children: [
                      GestureDetector(
                        onTap: () => _goToOtherProfile(context, voter),
                        child: CircleAvatar(
                          radius: 20.r,
                          backgroundImage: buildAnonymousOrNetworkAvatar(
                            isAnonymous: voter.userId == 0,
                            userId: voter.userId,
                            fallbackId: voter.optionId,
                            imageUrl: voter.imageUrl,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _goToOtherProfile(context, voter),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: VerifiedNameRow(
                                      name: voter.name.isNotEmpty ? voter.name : voter.username,
                                      isPremium: voter.isPremium,
                                      style: context.textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                voter.username,
                                style: context.textTheme.bodySmall?.copyWith(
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
                            userId: voter.userId,
                            initialFollowing: voter.isFollowing,
                          ),
                          SizedBox(width: 8.w),
                          UserActionMoreButton(
                            userId: voter.userId,
                            name: voter.name,
                            username: voter.username,
                            imageUrl: voter.imageUrl,
                            initialFollowing: voter.isFollowing,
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
      ),
    );
  }
}

class VoterItem {
  final int userId;
  final int optionId;
  final String optionTitle;
  final String name;
  final String username;
  final String imageUrl;
  final bool isFollowing;
  final bool isPremium;
  final String votedAt;

  const VoterItem({
    required this.userId,
    required this.optionId,
    required this.optionTitle,
    required this.name,
    required this.username,
    required this.imageUrl,
    required this.isFollowing,
    this.isPremium = false,
    required this.votedAt,
  });
}
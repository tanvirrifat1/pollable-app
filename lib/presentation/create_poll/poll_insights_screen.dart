import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/create_poll/widgets/create_poll_dynamic_card.dart';
import 'package:davebarzz/presentation/create_poll/widgets/interactive_create_poll_dynamic_card.dart';
import 'package:davebarzz/presentation/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'controller/create_poll_controller.dart';

class PollInsightsScreen extends StatefulWidget {
  final PollFeedItem? item;

  const PollInsightsScreen({
    super.key,
    this.item,
  });

  @override
  State<PollInsightsScreen> createState() => _PollInsightsScreenState();
}

class _PollInsightsScreenState extends State<PollInsightsScreen> {
  CreatePollController? controller;

  bool get _hasCreatePollController => Get.isRegistered<CreatePollController>();

  // Insights for a poll opened from the feed, a profile or search
  // (widget.item): loaded here for that poll's own id.
  bool _isItemLoading = false;
  String? _itemError;
  Map<String, dynamic> _itemSummary = const {};

  static const _privacyLabels = {
    'everyone': 'Everyone',
    'only_following': 'Only Following',
    'link_only': 'Link Only',
    'only_me': 'Only Me',
  };

  int _count(String key) {
    final value = _itemSummary[key];
    if (value is int) return value;
    return int.tryParse('$value') ?? 0;
  }

  Future<void> _loadItemInsights(int pollId) async {
    setState(() {
      _isItemLoading = true;
      _itemError = null;
    });
    final client = HttpClient();
    try {
      final request = await client
          .getUrl(Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/insights/'));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      final data = decoded is Map ? decoded['data'] : null;
      final summary = data is Map ? data['interaction_summary'] : null;
      if (response.statusCode != 200 || summary is! Map) {
        throw const HttpException('bad response');
      }
      if (!mounted) return;
      setState(() => _itemSummary = Map<String, dynamic>.from(summary));
    } catch (_) {
      if (mounted) setState(() => _itemError = 'Could not load insights.');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _isItemLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();

    final item = widget.item;
    if (item != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadItemInsights(item.id));
    } else if (_hasCreatePollController) {
      controller = Get.find<CreatePollController>();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller?.fetchPollInsights();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    // Right after creating a poll there is no item: show the created poll.
    if (widget.item == null && _hasCreatePollController && controller != null) {
      return GetBuilder<CreatePollController>(
        builder: (pollController) {
          final insights = pollController.pollInsights;
          final item = widget.item ?? pollController.buildDynamicPollFeedItem();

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
                item.userName,
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w500,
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
              child: pollController.isInsightsLoading
                  ? const Center(child: CircularProgressIndicator())
                  : pollController.insightsError.isNotEmpty
                  ? Center(child: Text(pollController.insightsError))
                  : SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InteractiveCreatePollDynamicCard(
                      item: item,
                      showInsightAndBoostRow: false,
                      showActions: true,
                      onPollChanged: () {
                        setState(() {});
                      },
                    ),
                    verticalSpace(22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.public,
                          size: 14.sp,
                          color: isDark
                              ? appDarkTextSecondary
                              : appLightTextSecondary,
                        ),
                        horizontalSpace(4),
                        Text(
                          pollController.privacyUiValue,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? appDarkTextSecondary
                                : appLightTextSecondary,
                          ),
                        ),
                        if ((insights?.endDate ?? '').trim().isNotEmpty) ...[
                          horizontalSpace(8),
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 13.sp,
                            color: isDark
                                ? appDarkTextSecondary
                                : appLightTextSecondary,
                          ),
                          horizontalSpace(4),
                          Flexible(
                            child: Text(
                              insights!.endDate!,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w400,
                                color: isDark
                                    ? appDarkTextSecondary
                                    : appLightTextSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    verticalSpace(38),
                    Text(
                      'Poll Insights',
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? appDarkTextPrimary
                            : appLightTextPrimary,
                      ),
                    ),
                    verticalSpace(26),
                    _InsightRow(
                      title: 'Shares',
                      value: '${insights?.interactionSummary.shares ?? 0}',
                    ),
                    verticalSpace(18),
                    _InsightRow(
                      title: 'Reactions',
                      value: '${insights?.interactionSummary.reactions ?? 0}',
                    ),
                    verticalSpace(18),
                    _InsightRow(
                      title: 'Comments',
                      value: '${insights?.interactionSummary.comments ?? 0}',
                    ),
                    verticalSpace(18),
                    _InsightRow(
                      title: 'Saves',
                      value: '${insights?.interactionSummary.bookmarks ?? 0}',
                    ),
                    verticalSpace(18),
                    _InsightRow(
                      title: 'Total Votes',
                      value: '${insights?.interactionSummary.votes ?? 0}',
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    final item = widget.item;
    if (item == null) {
      return Scaffold(
        backgroundColor: isDark ? appDarkBackground : appLightBackground,
        appBar: AppBar(
          backgroundColor: isDark ? appDarkBackground : appLightBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            onPressed: context.screenPop,
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 20.sp,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
          ),
        ),
        body: const Center(
          child: Text('Poll data not found'),
        ),
      );
    }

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
          item.userName,
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w500,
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
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InteractiveCreatePollDynamicCard(
                item: item,
                showInsightAndBoostRow: false,
                showActions: true,
                onPollChanged: () {
                  setState(() {});
                },
              ),
              verticalSpace(22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.public,
                    size: 14.sp,
                    color: isDark ? appDarkTextSecondary : appLightTextSecondary,
                  ),
                  horizontalSpace(4),
                  Text(
                    _privacyLabels[item.privacy] ?? 'Everyone',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w400,
                      color: isDark ? appDarkTextSecondary : appLightTextSecondary,
                    ),
                  ),
                ],
              ),
              verticalSpace(38),
              Text(
                'Poll Insights',
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
              verticalSpace(26),
              if (_isItemLoading && _itemSummary.isEmpty)
                const Center(child: CircularProgressIndicator())
              else if (_itemError != null && _itemSummary.isEmpty)
                Center(
                  child: Column(
                    children: [
                      Text(_itemError!),
                      TextButton(
                        onPressed: () => _loadItemInsights(item.id),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                )
              else ...[
                _InsightRow(title: 'Shares', value: '${_count('shares')}'),
                verticalSpace(18),
                _InsightRow(title: 'Reactions', value: '${_count('reactions')}'),
                verticalSpace(18),
                _InsightRow(title: 'Comments', value: '${_count('comments')}'),
                verticalSpace(18),
                _InsightRow(title: 'Saves', value: '${_count('bookmarks')}'),
                verticalSpace(18),
                _InsightRow(title: 'Total Votes', value: '${_count('votes')}'),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final String title;
  final String value;

  const _InsightRow({
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w400,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w400,
            color: isDark ? appDarkTextPrimary : appLightTextPrimary,
          ),
        ),
      ],
    );
  }
}
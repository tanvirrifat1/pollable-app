import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/api_constants.dart';
import '../../config/colors.dart';
import '../../config/context_extension.dart';
import '../../services/secure_storage_service.dart';

Future<void> showPollDemographicsBottomSheet(
    BuildContext context, {
      required int pollId,
    }) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PollDemographicsSheet(
      pollId: pollId,
    ),
  );
}

Future<void> showUnlockDemographicsDialog(BuildContext context) {
  return showDialog(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (_) => const _UnlockDemographicsDialog(),
  );
}

class _PollDemographicsSheet extends StatefulWidget {
  final int pollId;

  const _PollDemographicsSheet({
    required this.pollId,
  });

  @override
  State<_PollDemographicsSheet> createState() => _PollDemographicsSheetState();
}

class _PollDemographicsSheetState extends State<_PollDemographicsSheet> {
  final SecureStorageService _secureStorageService = SecureStorageService();

  int tabIndex = 0;
  bool _isLoading = true;
  String? _errorMessage;
  PollDemographicsData? _data;
  bool _pollNotFound = false;

  @override
  void initState() {
    super.initState();
    _fetchDemographics();
  }

  Future<String?> _getToken() async {
    try {
      final dynamic token = await _secureStorageService.getAccessToken();
      if (token is String && token.isNotEmpty) {
        return token;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _toPascalCase(String value) {
    final cleaned = value.trim();

    if (cleaned.isEmpty) return cleaned;

    return cleaned
        .split(RegExp(r'[\s\-_]+'))
        .where((word) => word.isNotEmpty)
        .map((word) {
      final lower = word.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
    })
        .join(' ');
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Future<PollDemographicsData?> _getDemographics() async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/${widget.pollId}/demographics/',
      );

      final client = HttpClient();

      try {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode < 200 || response.statusCode >= 300) {
          _pollNotFound = response.statusCode == 404;
          return null;
        }

        if (responseBody.isEmpty) return null;

        final decoded = jsonDecode(responseBody);
        if (decoded is! Map<String, dynamic>) return null;

        final data = decoded['data'] as Map<String, dynamic>? ?? {};

        List<DemographicRowItem> mapRows(
            dynamic raw, {
              bool formatLabel = false,
            }) {
          final list = (raw as List?) ?? [];

          return list
              .whereType<Map<String, dynamic>>()
              .map(
                (e) {
              final rawLabel = (e['label'] ?? '').toString();

              return DemographicRowItem(
                label: formatLabel ? _toPascalCase(rawLabel) : rawLabel,
                count: _toInt(e['count']),
                percentage: _toDouble(e['percentage']),
              );
            },
          )
              .toList();
        }

        return PollDemographicsData(
          pollId: _toInt(data['id']),
          totalVotes: _toInt(data['total_votes']),
          age: mapRows(data['age']),
          gender: mapRows(data['gender']),
          // The server already sends display labels
          // ("Black or African American"); re-casing them breaks them.
          ethnicity: mapRows(data['ethnicity']),
        );
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return null;
    }
  }

  Future<void> _fetchDemographics() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _getDemographics();

    if (!mounted) return;

    setState(() {
      _data = result;
      _isLoading = false;
      if (result == null) {
        _errorMessage = _pollNotFound
            ? 'This poll is no longer available.'
            : 'Failed to load demographics.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sheetRadius = 24.r;

    return Padding(
      padding: EdgeInsets.only(left: 16.w, right: 16.w, bottom: 12.h),
      child: ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(sheetRadius),
          topRight: Radius.circular(sheetRadius),
        ),
        child: Container(
          color: context.isDarkMode
              ? context.colorScheme.secondaryContainer
              : Colors.white,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: 18.w,
                right: 18.w,
                top: 10.h,
                bottom: 16.h,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: context.colorScheme.onSurface.withAlpha(200),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    "Poll Demographics",
                    style: context.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  if (_data != null)
                    Text(
                      "${_data!.totalVotes} total ${_data!.totalVotes == 1 ? 'vote' : 'votes'}",
                      style: context.bodySmall?.copyWith(
                        color: context.colorScheme.onSurface.withOpacity(0.65),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  SizedBox(height: 16.h),
                  _Tabs(
                    currentIndex: tabIndex,
                    onChange: (i) => setState(() => tabIndex = i),
                  ),
                  SizedBox(height: 18.h),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tabIndex == 0
                          ? "Age Distribution"
                          : tabIndex == 1
                          ? "Gender"
                          : "Ethnicity Split",
                      style: context.textTheme.titleSmall?.copyWith(
                        color: context.colorScheme.onSurface.withOpacity(0.92),
                        fontWeight: FontWeight.w600,
                        fontSize: 18.sp,
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Flexible(
                    child: _isLoading
                        ? const Center(
                      child: CircularProgressIndicator(),
                    )
                        : _errorMessage != null
                        ? Center(
                      child: Padding(
                        padding:
                        EdgeInsets.symmetric(horizontal: 24.w),
                        child: Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: context.bodyMedium,
                        ),
                      ),
                    )
                        : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _buildContent(tabIndex),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(int currentTab) {
    final data = _data;
    if (data == null) {
      return const SizedBox.shrink();
    }

    if (currentTab == 0) {
      return _DemographyList(items: data.age);
    }

    if (currentTab == 1) {
      return _DemographyList(items: data.gender);
    }

    return _DemographyList(items: data.ethnicity);
  }
}

class _Tabs extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onChange;

  const _Tabs({
    required this.currentIndex,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TabPill(
            title: "Age",
            selected: currentIndex == 0,
            onTap: () => onChange(0),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _TabPill(
            title: "Gender",
            selected: currentIndex == 1,
            onTap: () => onChange(1),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _TabPill(
            title: "Ethnicity",
            selected: currentIndex == 2,
            onTap: () => onChange(2),
          ),
        ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6.r),
            gradient: selected
                ? const LinearGradient(
              colors: [gradientBlue, gradientPurple],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            )
                : null,
            color: selected ? null : context.colorScheme.secondaryContainer,
          ),
          child: Text(
            title,
            style: context.textTheme.bodyMedium?.copyWith(
              color: selected
                  ? Colors.white
                  : context.colorScheme.onSurface.withOpacity(0.9),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _DemographyList extends StatelessWidget {
  final List<DemographicRowItem> items;

  const _DemographyList({
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items
          .map(
            (e) => Padding(
          padding: EdgeInsets.only(bottom: 14.h),
          child: _DemographyRow(item: e),
        ),
      )
          .toList(),
    );
  }
}

class _DemographyRow extends StatelessWidget {
  final DemographicRowItem item;

  const _DemographyRow({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (item.percentage / 100).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                item.label,
                style: context.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              "${item.count} ${item.count == 1 ? 'vote' : 'votes'}",
              style: context.bodySmall?.copyWith(
                color: context.colorScheme.onSurface.withOpacity(0.65),
              ),
            ),
            SizedBox(width: 10.w),
            Text(
              "${item.percentage.toStringAsFixed(2)}%",
              style: context.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(999.r),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10.h,
            backgroundColor: context.colorScheme.secondaryContainer,
            valueColor: const AlwaysStoppedAnimation<Color>(gradientPurple),
          ),
        ),
      ],
    );
  }
}

class PollDemographicsData {
  final int pollId;
  final int totalVotes;
  final List<DemographicRowItem> age;
  final List<DemographicRowItem> gender;
  final List<DemographicRowItem> ethnicity;

  const PollDemographicsData({
    required this.pollId,
    required this.totalVotes,
    required this.age,
    required this.gender,
    required this.ethnicity,
  });
}

class DemographicRowItem {
  final String label;
  final int count;
  final double percentage;

  const DemographicRowItem({
    required this.label,
    required this.count,
    required this.percentage,
  });
}

class _UnlockDemographicsDialog extends StatelessWidget {
  const _UnlockDemographicsDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.colorScheme.secondaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(20.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 38.r,
              color: context.colorScheme.onSurface,
            ),
            SizedBox(height: 12.h),
            Text(
              'Poll demographics are locked for this poll.',
              textAlign: TextAlign.center,
              style: context.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Okay'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
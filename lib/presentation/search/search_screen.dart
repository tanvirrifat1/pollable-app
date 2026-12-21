import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';
import 'package:davebarzz/presentation/common_widgets/user_social_action_helper.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/colors.dart';
import '../../config/context_extension.dart';
import '../../config/utils.dart';
import 'search_result_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  final List<String> _hints = const [
    'Trending',
    'Following',
    'Latest',
  ];

  // People matching the typed text (GET /accounts/users/?search=).
  final SecureStorageService _storage = SecureStorageService();
  Timer? _peopleDebounce;
  List<_PersonResult> _people = const [];
  bool _isPeopleLoading = false;
  String _peopleQuery = '';

  @override
  void dispose() {
    _peopleDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _peopleDebounce?.cancel();
    final query = value.trim();
    if (query.length < 2) {
      setState(() {
        _people = const [];
        _peopleQuery = '';
        _isPeopleLoading = false;
      });
      return;
    }
    _peopleDebounce = Timer(const Duration(milliseconds: 350), () => _searchPeople(query));
  }

  Future<void> _searchPeople(String query) async {
    setState(() => _isPeopleLoading = true);
    final token = await _storage.getAccessToken();
    final client = HttpClient();
    var results = <_PersonResult>[];
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}/accounts/users/')
          .replace(queryParameters: {'search': query, 'page_size': '10'});
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null && token.toString().isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      final users = (jsonDecode(body)['data'] as Map?)?['users'];
      if (response.statusCode == 200 && users is List) {
        results = users.whereType<Map>().map(_PersonResult.fromJson).toList();
      }
    } catch (_) {
      // Leave the list empty; poll search still works.
    } finally {
      client.close(force: true);
    }
    // Ignore answers for text the user has already changed.
    if (!mounted || _searchController.text.trim() != query) return;
    setState(() {
      _people = results;
      _peopleQuery = query;
      _isPeopleLoading = false;
    });
  }

  Future<void> _goToResultScreen(String title, {String? searchText}) async {
    if (title.trim().isEmpty) return;

    context.screenPush(
      SearchResultScreen(
        title: title,
        initialSearchText: searchText ?? title,
      ),
    );
  }

  void _onSearchSubmitted(String value) {
    final text = value.trim();
    if (text.isEmpty) return;
    _goToResultScreen(text, searchText: text);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20.w,
            right: 20.w,
            top: 10.h,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              verticalSpace(8),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.screenPop(),
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      size: 20.sp,
                      color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                    ),
                  ),
                  horizontalSpace(14),
                  Expanded(
                    child: Container(
                      height: 44.h,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0F203B)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(24.r),
                        border: Border.all(
                          color: isDark ? appDarkBorder : appLightBorder,
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w400,
                          color: isDark
                              ? appDarkTextPrimary
                              : appLightTextPrimary,
                        ),
                        textInputAction: TextInputAction.search,
                        onChanged: _onSearchChanged,
                        onSubmitted: _onSearchSubmitted,
                        decoration: InputDecoration(
                          contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          prefixIcon: Padding(
                            padding: EdgeInsets.only(left: 12.w, right: 6.w),
                            child: Icon(
                              Icons.search,
                              size: 24.sp,
                              color: isDark
                                  ? appDarkTextSecondary
                                  : appLightTextSecondary,
                            ),
                          ),
                          prefixIconConstraints: BoxConstraints(
                            minWidth: 42.w,
                          ),
                          hintText: 'Search',
                          hintStyle: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? appDarkTextSecondary
                                : appLightTextSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              verticalSpace(24),
              Wrap(
                spacing: 14.w,
                runSpacing: 14.h,
                children: _hints.map((hint) {
                  return _SearchHintTile(
                    title: hint,
                    isDark: isDark,
                    onTap: () => _goToResultScreen(hint, searchText: hint),
                  );
                }).toList(),
              ),
              if (_isPeopleLoading || _peopleQuery.isNotEmpty) ...[
                verticalSpace(24),
                Text(
                  'People',
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                  ),
                ),
                verticalSpace(8),
                Expanded(
                  child: _isPeopleLoading && _people.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : _people.isEmpty
                          ? Text(
                              'No people found for "$_peopleQuery"',
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: isDark ? appDarkTextSecondary : appLightTextSecondary,
                              ),
                            )
                          : ListView.builder(
                              padding: EdgeInsets.only(bottom: 120.h),
                              itemCount: _people.length,
                              itemBuilder: (context, index) {
                                final person = _people[index];
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    radius: 22.r,
                                    backgroundColor: isDark ? appDarkBorder : appLightBorder,
                                    backgroundImage: person.imageUrl.isNotEmpty
                                        ? NetworkImage(person.imageUrl)
                                        : null,
                                    child: person.imageUrl.isEmpty
                                        ? Icon(Icons.person, color: isDark ? appDarkTextSecondary : appLightTextSecondary)
                                        : null,
                                  ),
                                  title: Text(
                                    person.name.isNotEmpty ? person.name : person.username,
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                                    ),
                                  ),
                                  // Some accounts use their email as username; don't show it here.
                                  subtitle: person.username.isNotEmpty && !person.username.contains('@')
                                      ? Text(
                                          '@${person.username}',
                                          style: TextStyle(
                                            fontSize: 13.sp,
                                            color: isDark ? appDarkTextSecondary : appLightTextSecondary,
                                          ),
                                        )
                                      : null,
                                  onTap: () => openSmartUserProfile(
                                    context,
                                    userId: person.id,
                                    name: person.name,
                                    username: person.username,
                                    imageUrl: person.imageUrl,
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchHintTile extends StatelessWidget {
  final String title;
  final bool isDark;
  final VoidCallback onTap;

  const _SearchHintTile({
    required this.title,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 160.w,
        height: 40.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F203B) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search,
              size: 20.sp,
              color: isDark ? appDarkTextSecondary : appLightTextSecondary,
            ),
            horizontalSpace(10),
            Text(
              title,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w400,
                color: isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonResult {
  final int id;
  final String name;
  final String username;
  final String imageUrl;

  const _PersonResult({
    required this.id,
    required this.name,
    required this.username,
    required this.imageUrl,
  });

  factory _PersonResult.fromJson(Map json) {
    var image = (json['image'] ?? '').toString().trim();
    if (image == 'null') image = '';
    if (image.startsWith('/')) image = '${ApiConstants.host}$image';
    return _PersonResult(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      imageUrl: image,
    );
  }
}

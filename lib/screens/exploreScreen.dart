import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:NotodoList/services/ad_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/consts/theme_colors.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:NotodoList/utils/user_utils.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late Future<List<Map<String, dynamic>>> _sharedListFuture;
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  String _sortBy = 'latest'; // 'latest' 또는 'popular'
  String _timeFilter = 'today'; // 'today', 'week', 'month', 'year', 'all'
  String _category = 'latest'; // 'latest', 'popular', 'my_shared'
  String _currentTheme = ThemeColors.brown; // 테마 상태 추가
  final Map<String, bool> _recommendedItems = {}; // 추천 상태를 추적
  final ScrollController _scrollController = ScrollController(); // 스크롤 컨트롤러 추가
  final Map<String, int> _recommendCounts = {}; // 각 항목의 추천 수를 캐시
  bool _showTimeFilterDropdown = false; // 시간 필터 드롭다운 표시 여부
  bool _showCategoryDropdown = false; // 카테고리 드롭다운 표시 여부

  // 시간 필터 옵션들
  final List<Map<String, String>> _timeFilterOptions = [
    {'value': 'today', 'label': '오늘'},
    {'value': 'week', 'label': '1주일'},
    {'value': 'month', 'label': '한달'},
    {'value': 'year', 'label': '1년'},
    {'value': 'all', 'label': '전체'},
  ];

  // 카테고리 옵션들
  final List<Map<String, String>> _categoryOptions = [
    {'value': 'latest', 'label': '최신순'},
    {'value': 'popular', 'label': '인기순'},
    {'value': 'my_shared', 'label': '내가 공유한 것'},
  ];

  // 시간 필터에 따른 날짜 범위 계산
  Map<String, String> _getDateRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    switch (_timeFilter) {
      case 'today':
        final startDate = "${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}";
        return {'start': startDate, 'end': startDate};
      case 'week':
        final weekAgo = today.subtract(Duration(days: 7));
        final startDate = "${weekAgo.year}${weekAgo.month.toString().padLeft(2, '0')}${weekAgo.day.toString().padLeft(2, '0')}";
        final endDate = "${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}";
        return {'start': startDate, 'end': endDate};
      case 'month':
        final monthAgo = today.subtract(Duration(days: 30));
        final startDate = "${monthAgo.year}${monthAgo.month.toString().padLeft(2, '0')}${monthAgo.day.toString().padLeft(2, '0')}";
        final endDate = "${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}";
        return {'start': startDate, 'end': endDate};
      case 'year':
        final yearAgo = today.subtract(Duration(days: 365));
        final startDate = "${yearAgo.year}${yearAgo.month.toString().padLeft(2, '0')}${yearAgo.day.toString().padLeft(2, '0')}";
        final endDate = "${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}";
        return {'start': startDate, 'end': endDate};
      case 'all':
        return {'start': '', 'end': ''}; // 전체 기간
      default:
        return {'start': '', 'end': ''};
    }
  }

  // 시간 필터 라벨 가져오기
  String _getTimeFilterLabel() {
    final locale = Localizations.localeOf(context);
    final languageCode = locale.languageCode.toLowerCase();
    
    switch (_timeFilter) {
      case 'today':
        if (languageCode == 'ko') return '오늘';
        if (languageCode == 'ja') return '今日';
        return 'Today';
      case 'week':
        if (languageCode == 'ko') return '1주일';
        if (languageCode == 'ja') return '1週間';
        return '1 Week';
      case 'month':
        if (languageCode == 'ko') return '한달';
        if (languageCode == 'ja') return '1ヶ月';
        return '1 Month';
      case 'year':
        if (languageCode == 'ko') return '1년';
        if (languageCode == 'ja') return '1年';
        return '1 Year';
      case 'all':
        if (languageCode == 'ko') return '전체';
        if (languageCode == 'ja') return '全体';
        return 'All';
      default:
        if (languageCode == 'ko') return '오늘';
        if (languageCode == 'ja') return '今日';
        return 'Today';
    }
  }

  // 카테고리 라벨 가져오기
  String _getCategoryLabel() {
    final locale = Localizations.localeOf(context);
    final languageCode = locale.languageCode.toLowerCase();
    
    switch (_category) {
      case 'latest':
        if (languageCode == 'ko') return '최신순';
        if (languageCode == 'ja') return '最新順';
        return 'Latest';
      case 'popular':
        if (languageCode == 'ko') return '인기순';
        if (languageCode == 'ja') return '人気順';
        return 'Popular';
      case 'my_shared':
        if (languageCode == 'ko') return '내가 공유한 것';
        if (languageCode == 'ja') return '私が共有したもの';
        return 'My Shared';
      default:
        if (languageCode == 'ko') return '최신순';
        if (languageCode == 'ja') return '最新順';
        return 'Latest';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRecommendedItems(); // 저장된 추천 상태 불러오기
    _sharedListFuture = _fetchSharedOneThings();
    _loadBannerAd();
    _loadCurrentTheme(); // 테마 불러오기
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _scrollController.dispose(); // 스크롤 컨트롤러 해제
    super.dispose();
  }

  // SharedPreferences에서 추천 상태 불러오기
  Future<void> _loadRecommendedItems() async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      final userId = currentUser.id;
      final recommendedItemsJson = prefs.getStringList('recommended_items_$userId') ?? [];
      
      setState(() {
        for (final itemId in recommendedItemsJson) {
          _recommendedItems[itemId] = true;
        }
      });
    }
  }

  // SharedPreferences에 추천 상태 저장하기
  Future<void> _saveRecommendedItems() async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      final userId = currentUser.id;
      final recommendedItemsList = _recommendedItems.entries
          .where((entry) => entry.value)
          .map((entry) => entry.key)
          .toList();
      await prefs.setStringList('recommended_items_$userId', recommendedItemsList);
    }
  }

  // 현재 테마 불러오기
  Future<void> _loadCurrentTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      final userId = currentUser.id;
      final theme = prefs.getString('theme_$userId') ?? ThemeColors.brown;
      setState(() {
        _currentTheme = theme;
      });
    }
  }

  void _loadBannerAd() {
    _bannerAd = AdService.createBannerAd(
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isBannerAdLoaded = true;
          });
          debugPrint('Explore screen banner ad loaded successfully');
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Explore screen banner ad failed to load: $error');
          ad.dispose();
        },
      ),
    );
    _bannerAd?.load();
  }

  Future<List<Map<String, dynamic>>> _fetchSharedOneThings() async {
    final supabase = Supabase.instance.client;
    final currentUser = supabase.auth.currentUser;
    
    // 카테고리에 따른 정렬 및 필터링 설정
    String orderBy = 'date';
    bool ascending = false; // 최신순이 기본
    
    if (_category == 'popular') {
      orderBy = 'recommend';
      ascending = false; // 인기순도 내림차순
    } else if (_category == 'latest') {
      orderBy = 'date';
      ascending = false; // 최신순
    } else if (_category == 'my_shared') {
      orderBy = 'date';
      ascending = false; // 내가 공유한 것도 최신순
    }
    
    // 시간 필터에 따른 날짜 범위 가져오기
    final dateRange = _getDateRange();
    final startDate = dateRange['start']!;
    final endDate = dateRange['end']!;
    
    print('DEBUG: Fetching shared items with category=$_category, orderBy=$orderBy, ascending=$ascending');
    print('DEBUG: Time filter: $_timeFilter, Date range: $startDate to $endDate');
    
    var query = supabase
        .from('Todo')
        .select('id, what, why, category, date, author, created_at, recommend')
        .eq('isDone', true)
        .eq('shared', true); // 공유된 목표만
    
    // 카테고리별 필터링
    if (_category == 'my_shared') {
      if (currentUser != null) {
        query = query.eq('author', currentUser.id);
      } else {
        // 로그인하지 않은 경우 빈 리스트 반환
        return [];
      }
    }
    
    // 시간 필터 적용 (전체 기간이 아닌 경우에만)
    if (_timeFilter != 'all') {
      if (_timeFilter == 'today') {
        query = query.eq('date', startDate);
      } else {
        query = query.gte('date', startDate).lte('date', endDate);
      }
    }
    
    final res = await query
        .order(orderBy, ascending: ascending)
        .limit(50);
    
    print('DEBUG: Fetched ${res.length} items');
    
    // 추천 수를 캐시에 저장
    final list = List<Map<String, dynamic>>.from(res);
    for (final item in list) {
      final itemId = item['id']?.toString() ?? '';
      final recommendCount = item['recommend'] ?? 0;
      _recommendCounts[itemId] = recommendCount;
      print('DEBUG: Item $itemId has recommend count: $recommendCount');
    }
    
    return list;
  }

  Future<void> _updateRecommend(String itemId, int? currentRecommend) async {
    if (itemId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.cannotRecommend),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    final supabase = Supabase.instance.client;
    final isCurrentlyRecommended = _recommendedItems[itemId] ?? false;
    
    // NULL 값 처리 - 더 안전한 방식으로 처리
    final safeCurrentRecommend = currentRecommend ?? 0;
    final newRecommend = isCurrentlyRecommended ? safeCurrentRecommend - 1 : safeCurrentRecommend + 1;
    
    print('DEBUG: itemId = $itemId');
    print('DEBUG: currentRecommend = $currentRecommend');
    print('DEBUG: safeCurrentRecommend = $safeCurrentRecommend');
    print('DEBUG: isCurrentlyRecommended = $isCurrentlyRecommended');
    print('DEBUG: newRecommend = $newRecommend');
    
    // 현재 사용자 정보 확인
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.loginRequired),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    print('DEBUG: Current user = ${currentUser.id}');
    
    try {
      // 먼저 현재 데이터를 확인
      final currentData = await supabase
          .from('Todo')
          .select('id, recommend, author, shared, isDone')
          .eq('id', itemId)
          .single();
      
      print('DEBUG: Current DB data = $currentData');
      print('DEBUG: Item author = ${currentData['author']}');
      print('DEBUG: Current user = ${currentUser.id}');
      print('DEBUG: Is own item = ${currentData['author'] == currentUser.id}');
      print('DEBUG: Is shared = ${currentData['shared']}');
      print('DEBUG: Is done = ${currentData['isDone']}');
      
      // 공유되지 않았거나 완료되지 않은 항목은 추천할 수 없음
      if (currentData['shared'] != true || currentData['isDone'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.onlySharedCompletedGoals),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      
      // 업데이트 실행 - 더 명확한 에러 처리
      final updateData = {'recommend': newRecommend};
      print('DEBUG: Update data = $updateData');
      
      final result = await supabase
          .from('Todo')
          .update(updateData)
          .eq('id', itemId)
          .eq('shared', true) // 공유된 항목만 업데이트 가능하도록 추가 조건
          .eq('isDone', true) // 완료된 항목만 업데이트 가능하도록 추가 조건
          .select();
      
      print('DEBUG: Update result = $result');
      
      if (result.isEmpty) {
        throw Exception('업데이트할 항목을 찾을 수 없습니다.');
      }
      
      // 로컬 상태 업데이트
      setState(() {
        _recommendedItems[itemId] = !isCurrentlyRecommended;
        _recommendCounts[itemId] = newRecommend; // 캐시된 추천 수도 업데이트
      });
      
      // SharedPreferences에 상태 저장
      await _saveRecommendedItems();
      
      // 카테고리가 인기순인 경우에만 목록을 새로고침 (추천 수 변경이 순서에 영향을 주므로)
      if (_category == 'popular') {
        setState(() {
          _sharedListFuture = _fetchSharedOneThings();
        });
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isCurrentlyRecommended ? AppLocalizations.of(context)!.recommendCanceled : AppLocalizations.of(context)!.recommended),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      print('DEBUG: Error occurred = $e');
      String errorMessage = AppLocalizations.of(context)!.recommendFailed;
      
      if (e.toString().contains('permission')) {
        errorMessage = AppLocalizations.of(context)!.permissionDenied;
      } else if (e.toString().contains('not found')) {
        errorMessage = AppLocalizations.of(context)!.itemNotFound;
      } else if (e.toString().contains('network')) {
        errorMessage = AppLocalizations.of(context)!.networkError;
      } else {
        errorMessage = '${AppLocalizations.of(context)!.recommendFailed}: $e';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _changeSortOrder(String sortBy) {
    setState(() {
      _sortBy = sortBy;
      // 정렬 변경 시에도 로컬 추천 상태는 유지 (SharedPreferences에서 불러온 상태)
      _sharedListFuture = _fetchSharedOneThings();
    });
  }

  void _changeTimeFilter(String timeFilter) {
    setState(() {
      _timeFilter = timeFilter;
      _showTimeFilterDropdown = false; // 드롭다운 닫기
      _sharedListFuture = _fetchSharedOneThings();
    });
  }

  void _changeCategory(String category) {
    setState(() {
      _category = category;
      _showCategoryDropdown = false; // 드롭다운 닫기
      _sharedListFuture = _fetchSharedOneThings();
    });
  }

  Future<String> _shortUser(String? uid) async {
    if (uid == null) return AppLocalizations.of(context)!.anonymous;
    
    // 닉네임이 설정되어 있는지 확인
    return await _getUserNickname(uid);
  }

  // 사용자 닉네임 가져오기
  Future<String> _getUserNickname(String uid) async {
    try {
      // 먼저 SharedPreferences에서 닉네임 확인
      final prefs = await SharedPreferences.getInstance();
      final nickname = prefs.getString('nickname_$uid');
      
      if (nickname != null && nickname.isNotEmpty) {
        return nickname;
      }
      
      // 닉네임이 없으면 uid의 앞 4자리 + *** 표시
      if (uid.length >= 4) {
        return '${uid.substring(0, 4)}***';
      } else {
        return '${uid}***';
      }
    } catch (e) {
      // 에러 발생 시 uid의 앞 4자리 + *** 표시
      if (uid.length >= 4) {
        return '${uid.substring(0, 4)}***';
      } else {
        return '${uid}***';
      }
    }
  }

  // 카테고리 값에 따른 라벨 가져오기
  String _getCategoryLabelForValue(String value) {
    final locale = Localizations.localeOf(context);
    final languageCode = locale.languageCode.toLowerCase();

    switch (value) {
      case 'latest':
        if (languageCode == 'ko') return '최신순';
        if (languageCode == 'ja') return '最新順';
        return 'Latest';
      case 'popular':
        if (languageCode == 'ko') return '인기순';
        if (languageCode == 'ja') return '人気順';
        return 'Popular';
      case 'my_shared':
        if (languageCode == 'ko') return '내가 공유한 것';
        if (languageCode == 'ja') return '私が共有したもの';
        return 'My Shared';
      default:
        return 'Latest'; // 기본값
    }
  }

  // 시간 필터 값에 따른 라벨 가져오기
  String _getTimeFilterLabelForValue(String value) {
    final locale = Localizations.localeOf(context);
    final languageCode = locale.languageCode.toLowerCase();

    switch (value) {
      case 'today':
        if (languageCode == 'ko') return '오늘';
        if (languageCode == 'ja') return '今日';
        return 'Today';
      case 'week':
        if (languageCode == 'ko') return '1주일';
        if (languageCode == 'ja') return '1週間';
        return '1 Week';
      case 'month':
        if (languageCode == 'ko') return '한달';
        if (languageCode == 'ja') return '1ヶ月';
        return '1 Month';
      case 'year':
        if (languageCode == 'ko') return '1년';
        if (languageCode == 'ja') return '1年';
        return '1 Year';
      case 'all':
        if (languageCode == 'ko') return '전체';
        if (languageCode == 'ja') return '全体';
        return 'All';
      default:
        return 'Today'; // 기본값
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColors.getAppBarColor(_currentTheme), // AppBar와 동일한 색상
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.todayMotivation),
        centerTitle: true,
        backgroundColor: ThemeColors.getAppBarColor(_currentTheme), // AppBar도 동일한 색상
        elevation: 0, // 그림자 제거
      ),
      body: GestureDetector(
        onTap: () {
          if (_showTimeFilterDropdown) {
            setState(() {
              _showTimeFilterDropdown = false;
            });
          }
          if (_showCategoryDropdown) {
            setState(() {
              _showCategoryDropdown = false;
            });
          }
        },
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: ThemeColors.getBackgroundColor(_currentTheme), // 메인 화면과 동일한 배경색
              padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 18),
              child: Text(
                AppLocalizations.of(context)!.exploreDescription,
                style: TextStyle(fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16), fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ),
            // 카테고리 및 시간 필터 옵션
            Container(
              width: double.infinity,
              color: ThemeColors.getBackgroundColor(_currentTheme),
              padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  // 카테고리 드롭다운
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _showCategoryDropdown = !_showCategoryDropdown;
                        _showTimeFilterDropdown = false; // 다른 드롭다운 닫기
                      });
                    },
                    child: Container(
                      padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 20)),
                        border: Border.all(color: Colors.brown.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _getCategoryLabel(),
                            style: TextStyle(
                              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                              fontWeight: FontWeight.w500,
                              color: Colors.brown.shade700,
                            ),
                          ),
                          SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 4)),
                          Transform.rotate(
                            angle: _showCategoryDropdown ? 1.5708 : 0, // 90도 회전 (π/2)
                            child: Icon(
                              Icons.keyboard_arrow_right,
                              size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                              color: Colors.brown.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  // 시간 필터 드롭다운
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _showTimeFilterDropdown = !_showTimeFilterDropdown;
                        _showCategoryDropdown = false; // 다른 드롭다운 닫기
                      });
                    },
                    child: Container(
                      padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 20)),
                        border: Border.all(color: Colors.brown.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _getTimeFilterLabel(),
                            style: TextStyle(
                              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                              fontWeight: FontWeight.w500,
                              color: Colors.brown.shade700,
                            ),
                          ),
                          SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 4)),
                          Transform.rotate(
                            angle: _showTimeFilterDropdown ? 1.5708 : 0, // 90도 회전 (π/2)
                            child: Icon(
                              Icons.keyboard_arrow_right,
                              size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                              color: Colors.brown.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 카테고리 드롭다운 메뉴
            if (_showCategoryDropdown)
              Container(
                width: double.infinity,
                color: ThemeColors.getBackgroundColor(_currentTheme),
                padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 4),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // 최신순
                      InkWell(
                        onTap: () => _changeCategory('latest'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _category == 'latest' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getCategoryLabelForValue('latest'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _category == 'latest' ? FontWeight.w600 : FontWeight.w500,
                                  color: _category == 'latest' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_category == 'latest') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // 인기순
                      InkWell(
                        onTap: () => _changeCategory('popular'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _category == 'popular' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getCategoryLabelForValue('popular'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _category == 'popular' ? FontWeight.w600 : FontWeight.w500,
                                  color: _category == 'popular' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_category == 'popular') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // 내가 공유한 것
                      InkWell(
                        onTap: () => _changeCategory('my_shared'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _category == 'my_shared' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getCategoryLabelForValue('my_shared'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _category == 'my_shared' ? FontWeight.w600 : FontWeight.w500,
                                  color: _category == 'my_shared' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_category == 'my_shared') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // 시간 필터 드롭다운 메뉴
            if (_showTimeFilterDropdown)
              Container(
                width: double.infinity,
                color: ThemeColors.getBackgroundColor(_currentTheme),
                padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 4),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // 오늘
                      InkWell(
                        onTap: () => _changeTimeFilter('today'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _timeFilter == 'today' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getTimeFilterLabelForValue('today'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _timeFilter == 'today' ? FontWeight.w600 : FontWeight.w500,
                                  color: _timeFilter == 'today' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_timeFilter == 'today') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // 1주일
                      InkWell(
                        onTap: () => _changeTimeFilter('week'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _timeFilter == 'week' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getTimeFilterLabelForValue('week'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _timeFilter == 'week' ? FontWeight.w600 : FontWeight.w500,
                                  color: _timeFilter == 'week' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_timeFilter == 'week') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // 한달
                      InkWell(
                        onTap: () => _changeTimeFilter('month'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _timeFilter == 'month' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getTimeFilterLabelForValue('month'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _timeFilter == 'month' ? FontWeight.w600 : FontWeight.w500,
                                  color: _timeFilter == 'month' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_timeFilter == 'month') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // 1년
                      InkWell(
                        onTap: () => _changeTimeFilter('year'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _timeFilter == 'year' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getTimeFilterLabelForValue('year'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _timeFilter == 'year' ? FontWeight.w600 : FontWeight.w500,
                                  color: _timeFilter == 'year' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_timeFilter == 'year') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // 전체
                      InkWell(
                        onTap: () => _changeTimeFilter('all'),
                        child: Container(
                          width: double.infinity,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _timeFilter == 'all' ? Colors.brown.shade100 : Colors.transparent,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _getTimeFilterLabelForValue('all'),
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                                  fontWeight: _timeFilter == 'all' ? FontWeight.w600 : FontWeight.w500,
                                  color: _timeFilter == 'all' ? Colors.brown.shade800 : Colors.brown.shade700,
                                ),
                              ),
                              if (_timeFilter == 'all') ...[
                                const Spacer(),
                                Icon(
                                  Icons.check,
                                  size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                  color: Colors.brown.shade600,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _sharedListFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(child: Text(AppLocalizations.of(context)!.noSharedGoals));
                  }
                  final list = snapshot.data!;
                  return Container(
                    color: ThemeColors.getBackgroundColor(_currentTheme), // ListView 배경색도 동일하게
                    child: ListView.separated(
                      controller: _scrollController, // 스크롤 컨트롤러 추가
                      padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 12, vertical: 16),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 12)),
                      itemBuilder: (context, idx) {
                        final item = list[idx];
                        final isTodo = item['category'] == 'todo';
                        final date = item['date']?.toString() ?? '';
                        final what = item['what']?.toString() ?? '';
                        final why = item['why']?.toString() ?? '';
                        final authorUid = item['author']?.toString();
                        final itemId = item['id']?.toString() ?? '';
                        final recommendCount = _recommendCounts[itemId] ?? (item['recommend'] ?? 0);
                        final isRecommended = _recommendedItems[itemId] ?? false;
                        
                        // 현재 사용자 ID 가져오기
                        final currentUser = Supabase.instance.client.auth.currentUser;
                        final currentUserId = currentUser?.id;
                        final isOwnItem = UserUtils.isOwnItem(authorUid, currentUserId);
                        
                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 14))),
                          child: Padding(
                            padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isTodo ? Colors.blue[100] : Colors.red[100],
                                        borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 6)),
                                      ),
                                      child: Text(
                                        isTodo ? AppLocalizations.of(context)!.todayTodo : AppLocalizations.of(context)!.todayNotTodo,
                                        style: TextStyle(
                                          color: isTodo ? Colors.blue[800] : Colors.red[800],
                                          fontWeight: FontWeight.bold,
                                          fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 8)),
                                    FutureBuilder<String>(
                                      future: _shortUser(authorUid),
                                      builder: (context, authorSnapshot) {
                                        return Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              authorSnapshot.data ?? '사용자',
                                              style: TextStyle(fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12), color: Colors.grey),
                                            ),
                                            if (isOwnItem) ...[
                                              SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 4)),
                                              Container(
                                                padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 4, vertical: 1),
                                                decoration: BoxDecoration(
                                                  color: Colors.amber.shade600,
                                                  borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 4)),
                                                ),
                                                child: Text(
                                                  '나',
                                                  style: TextStyle(
                                                    fontSize: ResponsiveUtils.getResponsiveFontSize(context, 10),
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        );
                                      },
                                    ),
                                    const Spacer(),
                                    Text(
                                      date,
                                      style: TextStyle(fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12), color: Colors.grey),
                                    ),
                                  ],
                                ),
                                SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 8)),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          // 드래그 중 다른 곳 클릭 시 드래그 취소
                                          FocusScope.of(context).unfocus();
                                        },
                                        child: SelectableText(
                                          why.isNotEmpty 
                                              ? '$what\n\n${AppLocalizations.of(context)!.motive} $why'
                                              : what,
                                          style: TextStyle(
                                            fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16), 
                                            fontWeight: FontWeight.bold,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 12)),
                                    // 추천 버튼과 카운트를 우측에 배치
                                    Column(
                                      children: [
                                        IconButton(
                                          onPressed: () {
                                            print('DEBUG: Recommend button pressed for item: $itemId');
                                            print('DEBUG: Current recommend count: $recommendCount');
                                            print('DEBUG: Is currently recommended: $isRecommended');
                                            _updateRecommend(itemId, recommendCount);
                                          },
                                          icon: Icon(
                                            isRecommended ? Icons.favorite : Icons.favorite_border,
                                            color: isRecommended ? Colors.red : Colors.grey,
                                            size: ResponsiveUtils.getResponsiveIconSize(context, 20),
                                          ),
                                          tooltip: isRecommended ? AppLocalizations.of(context)!.cancelRecommend : AppLocalizations.of(context)!.recommend,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                        Text(
                                          '${recommendCount}',
                                          style: TextStyle(
                                            fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
                                            fontWeight: FontWeight.w500,
                                            color: isRecommended ? Colors.red : Colors.grey,
                                          ),
                                        ),
                                        Text(
                                          AppLocalizations.of(context)!.empathy,
                                          style: TextStyle(
                                            fontSize: ResponsiveUtils.getResponsiveFontSize(context, 10),
                                            color: isRecommended ? Colors.red : Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            // Google AdSense 배너 광고 - 시스템 UI safe area 고려
            Container(
              width: double.infinity,
              color: ThemeColors.getBackgroundColor(_currentTheme),
              child: SafeArea(
                top: false,
                child: _isBannerAdLoaded && _bannerAd != null
                    ? Container(
                        width: _bannerAd!.size.width.toDouble(),
                        height: _bannerAd!.size.height.toDouble(),
                        child: AdWidget(ad: _bannerAd!),
                      )
                    : Container(
                        height: 50,
                        child: Center(
                          child: Text(
                            AppLocalizations.of(context)!.adLoading,
                            style: TextStyle(color: Colors.grey),
                          ),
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
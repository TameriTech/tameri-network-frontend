import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/search_service.dart';
import '../../../../core/storage/secure_storage.dart';
import 'recent_search_detail_screen.dart';
import 'search_route_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';

class SearchInputScreen extends StatefulWidget {
  const SearchInputScreen({super.key});

  @override
  State<SearchInputScreen> createState() => _SearchInputScreenState();
}

class _SearchInputScreenState extends State<SearchInputScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SearchService _searchService = SearchService();
  Timer? _debounce;
  
  String? _profileId;
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    _profileId = await SecureStorage.getProfileId();
    if (_profileId != null) {
      final history = await _searchService.getSearchHistory(profileId: _profileId!);
      if (mounted) {
        setState(() {
          _history = history;
        });
      }
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    if (query.trim().length < 2) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final results = await _searchService.search(
        query: query,
        filter: 'orphanage', // Defaulting to orphanages for map search
      );
      
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    });
  }

  void _onSearchSubmitted(String query) async {
    if (query.trim().length < 2) return;
    
    if (_profileId != null) {
      await _searchService.addSearchHistory(profileId: _profileId!, query: query);
      _loadInitialData(); // Reload history
    }
  }

  void _navigateToProfile(Map<String, dynamic> orphanage) {
    final profileId = orphanage['entity_id']?.toString() ?? orphanage['id']?.toString() ?? orphanage['document_id']?.toString();
    if (profileId == null) return;
    
    // Add to history
    if (_profileId != null) {
      _searchService.addSearchHistory(
        profileId: _profileId!, 
        query: orphanage['title'] ?? orphanage['name'] ?? 'Orphanage'
      );
    }
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProfileScreen(
          isOwner: false,
          isOrphanage: true,
          profileId: profileId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showResults = _searchController.text.trim().length >= 2;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: const Color(0xFFE8ECF4)),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: const Icon(Icons.arrow_back, color: Color(0xFF757575), size: 20),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              onSubmitted: _onSearchSubmitted,
                              autofocus: true,
                              decoration: const InputDecoration(
                                hintText: 'Search an orphanage',
                                hintStyle: TextStyle(color: Color(0xFFBDBDBD), fontSize: 14),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                _onSearchChanged('');
                              },
                              child: const Icon(Icons.close, color: Color(0xFF757575), size: 20),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (showResults)
              _buildSearchResults()
            else
              _buildRecentSearch(),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Expanded(
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primaryBlue),
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return const Expanded(
        child: Center(
          child: Text(
            'No results found',
            style: TextStyle(color: Color(0xFF757575), fontSize: 16),
          ),
        ),
      );
    }

    return Expanded(
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _searchResults.length,
        itemBuilder: (context, index) {
          final result = _searchResults[index];
          final title = result['title'] ?? result['name'] ?? result['first_name'] ?? 'Unknown';
          
          return GestureDetector(
            onTap: () => _navigateToProfile(result),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.home_work_rounded, color: AppColors.primaryBlue, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (result['city'] != null || result['country'] != null)
                          Text(
                            [result['city'], result['country']].where((e) => e != null).join(', '),
                            style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFFBDBDBD)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentSearch() {
    if (_history.isEmpty) {
      return const Expanded(
        child: Center(
          child: Text(
            'Search for orphanages by name or location',
            style: TextStyle(color: Color(0xFFBDBDBD), fontSize: 14),
          ),
        ),
      );
    }

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent searches',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                if (_history.isNotEmpty)
                  GestureDetector(
                    onTap: () async {
                      if (_profileId != null) {
                        await _searchService.clearSearchHistory(profileId: _profileId!);
                        _loadInitialData();
                      }
                    },
                    child: const Text(
                      'Clear',
                      style: TextStyle(color: Colors.red, fontSize: 14),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _history.length > 5 ? 5 : _history.length,
              itemBuilder: (context, index) {
                final item = _history[index];
                return _buildHistoryItem(item);
              },
            ),
          ),
          if (_history.length > 5)
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const RecentSearchDetailScreen()),
                  );
                },
                child: const Text(
                  'See all',
                  style: TextStyle(
                    color: AppColors.accentOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> item) {
    final query = item['query'] ?? '';
    
    return GestureDetector(
      onTap: () {
        _searchController.text = query;
        _onSearchChanged(query);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFFF7F8F9),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(Icons.history, color: Color(0xFFBDBDBD), size: 16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                query,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
              ),
            ),
            const Icon(Icons.north_west, color: Color(0xFFBDBDBD), size: 16),
          ],
        ),
      ),
    );
  }
}

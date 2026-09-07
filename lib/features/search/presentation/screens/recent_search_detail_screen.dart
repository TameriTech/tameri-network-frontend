import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/search_service.dart';
import '../../../../core/storage/secure_storage.dart';
import 'search_input_screen.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';

class RecentSearchDetailScreen extends StatefulWidget {
  const RecentSearchDetailScreen({super.key});

  @override
  State<RecentSearchDetailScreen> createState() => _RecentSearchDetailScreenState();
}

class _RecentSearchDetailScreenState extends State<RecentSearchDetailScreen> {
  final SearchService _searchService = SearchService();
  bool _isLoading = true;
  String? _profileId;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    _profileId = await SecureStorage.getProfileId();
    if (_profileId != null) {
      final history = await _searchService.getSearchHistory(profileId: _profileId!);
      if (mounted) {
        setState(() {
          _history = history;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _clearHistory() async {
    if (_profileId != null) {
      await _searchService.clearSearchHistory(profileId: _profileId!);
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8F9),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Color(0xFF757575), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Recent search',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: const [
          UniversalAppBarActions(),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
          : _history.isEmpty
              ? const Center(
                  child: Text(
                    'No recent searches',
                    style: TextStyle(color: Color(0xFFBDBDBD), fontSize: 16),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: _clearHistory,
                            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _history.length,
                        itemBuilder: (context, index) {
                          return _buildHistoryItem(_history[index]);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> item) {
    final query = item['query'] ?? 'Unknown';
    final dateStr = item['created_at'] as String?;
    String formattedDate = '';
    
    if (dateStr != null) {
      final date = DateTime.tryParse(dateStr);
      if (date != null) {
        formattedDate = '${date.day}/${date.month}/${date.year}';
      }
    }

    return GestureDetector(
      onTap: () {
        // Pop and pass the query, or pop until search map and open search again
        Navigator.of(context).pop();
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    query,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  if (formattedDate.isNotEmpty)
                    Text(
                      formattedDate,
                      style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 12),
                    ),
                ],
              ),
            ),
            const Icon(Icons.north_west, color: Color(0xFFBDBDBD), size: 16),
          ],
        ),
      ),
    );
  }
}

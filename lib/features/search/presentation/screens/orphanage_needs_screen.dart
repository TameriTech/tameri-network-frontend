import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/search_service.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';

class OrphanageNeedsScreen extends StatefulWidget {
  final String? profileId;
  const OrphanageNeedsScreen({super.key, this.profileId});

  @override
  State<OrphanageNeedsScreen> createState() => _OrphanageNeedsScreenState();
}

class _OrphanageNeedsScreenState extends State<OrphanageNeedsScreen> {
  final SearchService _searchService = SearchService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _needs = [];

  @override
  void initState() {
    super.initState();
    _loadNeeds();
  }

  Future<void> _loadNeeds() async {
    if (widget.profileId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    
    final needs = await _searchService.getOrphanageNeeds(widget.profileId!);
    if (mounted) {
      setState(() {
        _needs = needs;
        _isLoading = false;
      });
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
          'Orphanage needs',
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
          : _needs.isEmpty
              ? _buildEmptyState()
              : _buildNeedsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.volunteer_activism_outlined, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            widget.profileId == null 
                ? 'No orphanage selected' 
                : 'No registered needs at this time',
            style: const TextStyle(color: Color(0xFF757575), fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildNeedsList() {
    // Group needs by date (simplistic grouping by formatting date string)
    final groupedNeeds = <String, List<Map<String, dynamic>>>{};
    
    for (var need in _needs) {
      final dateStr = need['created_at'] as String?;
      String groupKey = 'Recently added';
      
      if (dateStr != null) {
        final date = DateTime.tryParse(dateStr);
        if (date != null) {
          final now = DateTime.now();
          if (date.year == now.year && date.month == now.month && date.day == now.day) {
            groupKey = 'Today';
          } else {
            groupKey = '${date.day}/${date.month}/${date.year}';
          }
        }
      }
      
      if (!groupedNeeds.containsKey(groupKey)) {
        groupedNeeds[groupKey] = [];
      }
      groupedNeeds[groupKey]!.add(need);
    }

    final children = <Widget>[];
    
    groupedNeeds.forEach((date, needsList) {
      children.add(_buildDateSection(date));
      for (var need in needsList) {
        final title = need['item_name'] ?? need['category'] ?? 'Need';
        final isDone = need['status']?.toString().toLowerCase() == 'done' || 
                       need['status']?.toString().toLowerCase() == 'fulfilled';
        children.add(_buildNeedItem(title, isDone));
      }
      children.add(const SizedBox(height: 16));
    });

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: children,
    );
  }

  Widget _buildDateSection(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        children: [
          const Expanded(child: Divider(color: Color(0xFFE8ECF4))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Text(
              date,
              style: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 12),
            ),
          ),
          const Expanded(child: Divider(color: Color(0xFFE8ECF4))),
        ],
      ),
    );
  }

  Widget _buildNeedItem(String title, bool isDone) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Image.asset('assets/images/wallet.png', width: 24, height: 24, color: const Color(0xFF757575)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          if (isDone)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE1F5E1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Done',
                style: TextStyle(color: Color(0xFF4CAF50), fontSize: 12, fontWeight: FontWeight.bold),
              ),
            )
          else
            Image.asset('assets/images/add-circle.png', width: 24, height: 24, color: AppColors.accentOrange.withOpacity(0.5)),
        ],
      ),
    );
  }
}

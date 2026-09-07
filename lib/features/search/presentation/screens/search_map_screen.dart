import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/search_service.dart';
import '../widgets/tameri_map_widget.dart';
import '../widgets/orphanage_details_sheet.dart';
import 'search_input_screen.dart';
import 'search_route_screen.dart';
import '../../../messages/presentation/screens/messages_screen.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../donation/presentation/widgets/donation_type_bottom_sheet.dart';
import '../../../../core/network/api_constants.dart';

class SearchMapScreen extends StatefulWidget {
  const SearchMapScreen({super.key});

  @override
  State<SearchMapScreen> createState() => _SearchMapScreenState();
}

class _SearchMapScreenState extends State<SearchMapScreen> {
  final List<String> filters = ['All', 'Country', 'City', 'Needs'];
  String selectedFilter = 'All';
  
  bool _showOrphanageSheet = false;
  Map<String, dynamic> _selectedOrphanageData = {};
  double _calculatedDistance = 0.0;
  OrphanageSheetState _sheetState = OrphanageSheetState.collapsed;

  final SearchService _searchService = SearchService();
  bool _isLoading = true;
  double _userLat = 0.0;
  double _userLng = 0.0;
  List<Map<String, dynamic>> _orphanages = [];

  // Filter input values
  String? _filterCountry;
  String? _filterCity;
  String? _filterNeeds;
  
  @override
  void initState() {
    super.initState();
    _initMap();
  }

  Future<void> _initMap() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _handleLocationDenied('Location services are disabled. Using default location.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
        _handleLocationDenied('Location permission denied. Using default location.');
        return;
      }
      
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _userLat = position.latitude;
        _userLng = position.longitude;
      });
      _fetchNearby();
    } catch (e) {
      print('Error getting location: $e');
      _handleLocationDenied('Failed to get location. Using default location.');
    }
  }

  void _handleLocationDenied(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Settings',
            textColor: Colors.white,
            onPressed: () => Geolocator.openLocationSettings(),
          ),
        ),
      );
      setState(() {
        _userLat = 4.0511; // Default to Douala
        _userLng = 9.7679;
      });
      _fetchNearby();
    }
  }

  Future<void> _fetchNearby() async {
    setState(() { _isLoading = true; });
    final results = await _searchService.getNearbyOrphanages(
      lat: _userLat, 
      lng: _userLng,
      country: _filterCountry,
      city: _filterCity,
      needs: _filterNeeds,
    );
    setState(() {
      _orphanages = results;
      _isLoading = false;
    });
  }

  void _onFilterTap(String filter) {
    if (filter == 'All') {
      setState(() {
        selectedFilter = filter;
        _filterCountry = null;
        _filterCity = null;
        _filterNeeds = null;
      });
      _fetchNearby();
      return;
    }

    // Show input dialog for the selected filter
    _showFilterInputDialog(filter);
  }

  void _showFilterInputDialog(String filterType) {
    final controller = TextEditingController();
    String hint;
    switch (filterType) {
      case 'Country':
        hint = 'Enter country name (e.g. Cameroon)';
        controller.text = _filterCountry ?? '';
        break;
      case 'City':
        hint = 'Enter city name (e.g. Yaoundé)';
        controller.text = _filterCity ?? '';
        break;
      case 'Needs':
        hint = 'Enter need type (e.g. food, clothing)';
        controller.text = _filterNeeds ?? '';
        break;
      default:
        hint = 'Enter filter value';
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              filterType == 'Country' ? Icons.flag_rounded :
              filterType == 'City' ? Icons.location_city_rounded :
              Icons.volunteer_activism_rounded,
              color: AppColors.primaryBlue, size: 22,
            ),
            const SizedBox(width: 8),
            Text('Filter by $filterType', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 14),
            filled: true,
            fillColor: const Color(0xFFF7F8F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              // Clear this specific filter
              setState(() {
                switch (filterType) {
                  case 'Country': _filterCountry = null; break;
                  case 'City': _filterCity = null; break;
                  case 'Needs': _filterNeeds = null; break;
                }
                selectedFilter = 'All';
              });
              _fetchNearby();
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              final value = controller.text.trim();
              if (value.isEmpty) return;
              setState(() {
                selectedFilter = filterType;
                switch (filterType) {
                  case 'Country': _filterCountry = value; break;
                  case 'City': _filterCity = value; break;
                  case 'Needs': _filterNeeds = value; break;
                }
              });
              _fetchNearby();
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _navigateToProfile(Map<String, dynamic> orphanage) {
    final profileId = orphanage['id']?.toString();
    if (profileId == null) return;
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
    if (_isLoading && _userLat == 0.0) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    
    return Stack(
      children: [
        // Map Background
        Positioned.fill(
          child: TameriMapWidget(
            centerLat: _userLat,
            centerLng: _userLng,
            markers: _orphanages.map((o) {
              return TameriMapMarker(
                id: o['id'].toString(),
                latitude: (o['latitude'] as num?)?.toDouble() ?? 0.0,
                longitude: (o['longitude'] as num?)?.toDouble() ?? 0.0,
                title: o['orphanage_name'] ?? o['name'] ?? 'Orphanage',
              );
            }).toList(),
            onMarkerTapped: (id) {
              final orphanage = _orphanages.firstWhere((o) => o['id'].toString() == id);
              setState(() {
                _selectedOrphanageData = orphanage;
                _calculatedDistance = (orphanage['calculated_distance'] as num?)?.toDouble() ?? 0.0;
                _showOrphanageSheet = true;
                _sheetState = OrphanageSheetState.collapsed;
              });
            },
          ),
        ),
        
        // Top Bar with Search and Notifications
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 16,
          right: 16,
          child: Row(
            children: [
              _buildCircleButton(
                'assets/images/search.png',
                onTap: () {
                  Navigator.of(context).push(
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) => const SearchInputScreen(),
                      transitionsBuilder: (context, animation, secondaryAnimation, child) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                    ),
                  );
                },
              ),
              const Spacer(),
              const UniversalAppBarActions(),
            ],
          ),
        ),

        // Filters
        Positioned(
          top: MediaQuery.of(context).padding.top + 70,
          left: 0,
          right: 0,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: filters.map((filter) => _buildFilterChip(filter)).toList(),
            ),
          ),
        ),

        // Orphanage count badge
        if (!_isLoading && _orphanages.isNotEmpty)
          Positioned(
            top: MediaQuery.of(context).padding.top + 116,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Text(
                '${_orphanages.length} orphanage${_orphanages.length == 1 ? '' : 's'} nearby',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
              ),
            ),
          ),

        // Floating Action Button — re-center to user location
        Positioned(
          right: 16,
          bottom: _showOrphanageSheet ? 140 : 16,
          child: GestureDetector(
            onTap: () {
              // Refresh nearby orphanages
              _fetchNearby();
            },
            child: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.accentOrange,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                  child: _isLoading 
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, color: Colors.white, size: 26),
                ),
            ),
          ),
        ),
        
        // Bottom Sheet / Info Card Overlay
        if (_showOrphanageSheet && _selectedOrphanageData.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: OrphanageDetailsSheet(
              state: _sheetState,
              orphanageName: _selectedOrphanageData['orphanage_name'] ?? _selectedOrphanageData['name'] ?? 'Orphanage',
              distanceText: _calculatedDistance < 1.0 
                  ? '${(_calculatedDistance * 1000).toStringAsFixed(0)} m'
                  : '${_calculatedDistance.toStringAsFixed(1)} km',
              avatarUrl: _selectedOrphanageData['avatar_url'] as String?,
              bio: _selectedOrphanageData['bio'] as String?,
              motto: _selectedOrphanageData['motto'] as String?,
              city: _selectedOrphanageData['city'] as String?,
              country: _selectedOrphanageData['country'] as String?,
              streetAddress: _selectedOrphanageData['street_address'] as String?,
              establishmentDate: _selectedOrphanageData['establishment_date'] as String?,
              numberOfChildren: (_selectedOrphanageData['number_of_children'] as num?)?.toInt(),
              followersCount: (_selectedOrphanageData['followers_count'] as num?)?.toInt(),
              donationsReceivedCount: (_selectedOrphanageData['donations_received_count'] as num?)?.toInt(),
              verificationStatus: _selectedOrphanageData['verification_status'] as String?,
              profileId: _selectedOrphanageData['id']?.toString(),
              onToggle: () {
                setState(() {
                  _showOrphanageSheet = false;
                });
              },
              onAdd: () {
                if (_selectedOrphanageData.isEmpty) return;
                
                // Navigate to Route Screen
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => SearchRouteScreen(
                    userLat: _userLat,
                    userLng: _userLng,
                    targetLat: (_selectedOrphanageData['latitude'] as num?)?.toDouble() ?? 0.0,
                    targetLng: (_selectedOrphanageData['longitude'] as num?)?.toDouble() ?? 0.0,
                    orphanageName: _selectedOrphanageData['orphanage_name'] ?? _selectedOrphanageData['name'] ?? 'Orphanage',
                    orphanageData: _selectedOrphanageData,
                  )),
                );
              },
              onViewProfile: () {
                _navigateToProfile(_selectedOrphanageData);
              },
              onDonate: () {
                _showDonationSheet(_selectedOrphanageData);
              },
            ),
          ),
      ],
    );
  }

  void _showDonationSheet(Map<String, dynamic> orphanageData) {
    String name = orphanageData['orphanage_name'] ?? orphanageData['name'] ?? 'Orphanage';
    String image = orphanageData['avatar_url'] ?? '';
    if (image.isNotEmpty && !image.startsWith('http')) {
      image = '${ApiConstants.mediaBaseUrl}/$image';
    } else if (image.isEmpty) {
      image = 'assets/images/logo.png';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DonationTypeBottomSheet(
        orphanageName: name,
        orphanageImage: image,
        receiverProfileId: orphanageData['id']?.toString() ?? '',
      ),
    );
  }

  Widget _buildCircleButton(String assetPath, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Image.asset(assetPath, width: 20, height: 20, color: const Color(0xFF757575)),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = selectedFilter == label;
    final hasActiveValue = (label == 'Country' && _filterCountry != null) ||
                           (label == 'City' && _filterCity != null) ||
                           (label == 'Needs' && _filterNeeds != null);
    
    String displayLabel = label;
    if (hasActiveValue) {
      switch (label) {
        case 'Country': displayLabel = '🏳 $_filterCountry'; break;
        case 'City': displayLabel = '📍 $_filterCity'; break;
        case 'Needs': displayLabel = '🎁 $_filterNeeds'; break;
      }
    }

    return GestureDetector(
      onTap: () => _onFilterTap(label),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: (isSelected || hasActiveValue) ? AppColors.primaryBlue : AppColors.primaryBlue.withOpacity(0.2),
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          displayLabel,
          style: TextStyle(
            color: (isSelected || hasActiveValue) ? Colors.white : AppColors.primaryBlue.withOpacity(0.6),
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

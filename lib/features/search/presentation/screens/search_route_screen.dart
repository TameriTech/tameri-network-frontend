import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/search_service.dart';
import '../widgets/tameri_map_widget.dart';
import '../widgets/orphanage_details_sheet.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../donation/presentation/widgets/donation_type_bottom_sheet.dart';

class SearchRouteScreen extends StatefulWidget {
  final double userLat;
  final double userLng;
  final double targetLat;
  final double targetLng;
  final String orphanageName;
  final Map<String, dynamic> orphanageData;

  const SearchRouteScreen({
    super.key,
    required this.userLat,
    required this.userLng,
    required this.targetLat,
    required this.targetLng,
    required this.orphanageName,
    this.orphanageData = const {},
  });

  @override
  State<SearchRouteScreen> createState() => _SearchRouteScreenState();
}

class _SearchRouteScreenState extends State<SearchRouteScreen> {
  OrphanageSheetState sheetState = OrphanageSheetState.collapsed;
  final SearchService _searchService = SearchService();
  
  List<LatLng> _routePoints = [];
  double _distanceKm = 0.0;
  double _durationMins = 0.0;
  bool _isLoadingRoute = true;

  @override
  void initState() {
    super.initState();
    _fetchRoute();
  }

  Future<void> _fetchRoute() async {
    final routeData = await _searchService.getRoute(
      LatLng(widget.userLat, widget.userLng),
      LatLng(widget.targetLat, widget.targetLng),
    );
    
    if (mounted) {
      setState(() {
        if (routeData.isNotEmpty) {
          _routePoints = routeData['points'] as List<LatLng>;
          _distanceKm = routeData['distance'] as double;
          _durationMins = routeData['duration'] as double;
        }
        _isLoadingRoute = false;
      });
    }
  }

  void _startExternalNavigation() async {
    final url = 'https://www.google.com/maps/dir/?api=1&origin=${widget.userLat},${widget.userLng}&destination=${widget.targetLat},${widget.targetLng}&travelmode=driving';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not launch Maps.')));
    }
  }

  void _navigateToProfile() {
    final profileId = widget.orphanageData['id']?.toString() ?? widget.orphanageData['document_id']?.toString();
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

  void _showDonationSheet() {
    final name = widget.orphanageName;
    final avatar = widget.orphanageData['avatar_url'] ?? '';
    final receiverId = widget.orphanageData['id']?.toString() ?? widget.orphanageData['document_id']?.toString() ?? '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DonationTypeBottomSheet(
        orphanageName: name,
        orphanageImage: avatar,
        receiverProfileId: receiverId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map Background with Route
          Positioned.fill(
            child: _isLoadingRoute
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
              : TameriMapWidget(
                  centerLat: widget.userLat,
                  centerLng: widget.userLng,
                  showRoute: true,
                  routeLine: _routePoints,
                  markers: [
                    TameriMapMarker(
                      id: 'target',
                      latitude: widget.targetLat,
                      longitude: widget.targetLng,
                      title: widget.orphanageName,
                    )
                  ],
                ),
          ),
          
          // Top Inputs
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  _buildRouteInput('Current location', isStart: true),
                  const SizedBox(height: 12),
                  _buildRouteInput(widget.orphanageName, isStart: false),
                ],
              ),
            ),
          ),

          // Route Vertical Line
          Positioned(
            top: MediaQuery.of(context).padding.top + 28,
            left: 32,
            child: Column(
              children: [
                Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle)),
                Container(width: 2, height: 40, color: AppColors.primaryBlue.withOpacity(0.3)),
                Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle)),
              ],
            ),
          ),

          // Switch button icon
          Positioned(
            top: MediaQuery.of(context).padding.top + 45,
            right: 28,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.accentOrange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.swap_vert, color: AppColors.accentOrange, size: 20),
            ),
          ),

          // Floating Action Buttons - Fixed position so they are hidden behind the expanding sheet
          Positioned(
            right: 16,
            bottom: 140,
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: _buildRoundButton(Icons.close, Colors.red),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _startExternalNavigation,
                  child: _buildRoundButton(Icons.near_me, AppColors.accentOrange),
                ),
              ],
            ),
          ),

          // Bottom Sheet / Info Card
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: OrphanageDetailsSheet(
              state: sheetState,
              orphanageName: widget.orphanageName,
              distanceText: _distanceKm < 1.0 
                  ? '${(_distanceKm * 1000).toStringAsFixed(0)} m (${_durationMins < 1.0 ? '< 1' : _durationMins.toStringAsFixed(0)} mins)'
                  : '${_distanceKm.toStringAsFixed(1)} km (${_durationMins.toStringAsFixed(0)} mins)',
              avatarUrl: widget.orphanageData['avatar_url'] as String?,
              bio: widget.orphanageData['bio'] as String?,
              motto: widget.orphanageData['motto'] as String?,
              city: widget.orphanageData['city'] as String?,
              country: widget.orphanageData['country'] as String?,
              streetAddress: widget.orphanageData['street_address'] as String?,
              establishmentDate: widget.orphanageData['establishment_date'] as String?,
              numberOfChildren: (widget.orphanageData['number_of_children'] as num?)?.toInt(),
              followersCount: (widget.orphanageData['followers_count'] as num?)?.toInt(),
              donationsReceivedCount: (widget.orphanageData['donations_received_count'] as num?)?.toInt(),
              verificationStatus: widget.orphanageData['verification_status'] as String?,
              profileId: widget.orphanageData['id']?.toString(),
              onToggle: () {
                setState(() {
                  if (sheetState == OrphanageSheetState.expanded) {
                    sheetState = OrphanageSheetState.minimized;
                  } else {
                    sheetState = OrphanageSheetState.collapsed;
                  }
                });
              },
              onAdd: () {
                setState(() {
                  sheetState = OrphanageSheetState.minimized;
                });
              },
              onViewProfile: _navigateToProfile,
              onDonate: _showDonationSheet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteInput(String text, {required bool isStart}) {
    return Container(
      margin: const EdgeInsets.only(left: 40, right: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFE8ECF4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Colors.black),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoundButton(IconData icon, Color color) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }
}

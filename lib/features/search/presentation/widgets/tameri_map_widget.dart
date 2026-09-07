import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../../../core/constants/app_colors.dart';

class TameriMapMarker {
  final String id;
  final double latitude;
  final double longitude;
  final String title;

  TameriMapMarker({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.title,
  });
}

class TameriMapWidget extends StatefulWidget {
  final double centerLat;
  final double centerLng;
  final List<TameriMapMarker> markers;
  final List<LatLng>? routeLine;
  final Function(String id)? onMarkerTapped;
  final bool showRoute;

  const TameriMapWidget({
    super.key,
    required this.centerLat,
    required this.centerLng,
    required this.markers,
    this.routeLine,
    this.onMarkerTapped,
    this.showRoute = false,
  });

  @override
  State<TameriMapWidget> createState() => _TameriMapWidgetState();
}

class _TameriMapWidgetState extends State<TameriMapWidget> {
  final MapController _mapController = MapController();

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 1);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 1);
  }

  void _recenter() {
    _mapController.move(LatLng(widget.centerLat, widget.centerLng), 13.0);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: LatLng(widget.centerLat, widget.centerLng),
            initialZoom: 13.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.tameri.network',
            ),
            if (widget.showRoute && widget.routeLine != null && widget.routeLine!.isNotEmpty)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: widget.routeLine!,
                    strokeWidth: 4.0,
                    color: Colors.blue,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                // User Location Marker
                Marker(
                  point: LatLng(widget.centerLat, widget.centerLng),
                  width: 40,
                  height: 40,
                  child: const Icon(Icons.my_location, color: Colors.blue, size: 30),
                ),
                // Orphanage Markers
                ...widget.markers.map(
                  (m) => Marker(
                    point: LatLng(m.latitude, m.longitude),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => widget.onMarkerTapped?.call(m.id),
                      child: Image.asset('assets/images/logo.png'), 
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        
        // Map Controls
        Positioned(
          right: 16,
          top: MediaQuery.of(context).padding.top + 180,
          child: Column(
            children: [
              _buildControlButton(Icons.add, _zoomIn),
              const SizedBox(height: 8),
              _buildControlButton(Icons.remove, _zoomOut),
              const SizedBox(height: 16),
              _buildControlButton(Icons.my_location, _recenter, color: AppColors.primaryBlue, iconColor: Colors.white),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onTap, {Color color = Colors.white, Color iconColor = const Color(0xFF757575)}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Icon(icon, color: iconColor, size: 24),
        ),
      ),
    );
  }
}

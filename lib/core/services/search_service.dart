import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:dio/dio.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../utils/app_logger.dart';

class SearchService {
  final ApiClient _apiClient = ApiClient();

  /// Fetches orphanages from our backend based on user location
  Future<List<Map<String, dynamic>>> getNearbyOrphanages({
    required double lat,
    required double lng,
    double radius = 50.0,
    String? country,
    String? city,
    String? needs,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'lat': lat,
        'lng': lng,
        'radius': radius,
      };
      
      if (country != null && country.isNotEmpty) queryParams['country'] = country;
      if (city != null && city.isNotEmpty) queryParams['city'] = city;
      if (needs != null && needs.isNotEmpty) queryParams['needs'] = needs;

      final response = await _apiClient.dio.get(
        '/profiles/orphanages/nearby',
        queryParameters: queryParams,
      );

      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      AppLog.e('fetching nearby orphanages', e);
      return [];
    }
  }

  /// Fetches a polyline route from OSRM (Open Source Routing Machine) API
  Future<Map<String, dynamic>> getRoute(LatLng start, LatLng end) async {
    try {
      // OSRM expects coordinates in lng,lat format
      final url = 'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?geometries=geojson&overview=full';
      
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry']['coordinates'] as List;
          
          final points = geometry.map((coord) => LatLng(coord[1] as double, coord[0] as double)).toList();
          final distance = route['distance'] as num; // in meters
          final duration = route['duration'] as num; // in seconds
          
          return {
            'points': points,
            'distance': distance / 1000.0, // convert to km
            'duration': duration / 60.0, // convert to minutes
          };
        }
      }
      return {};
    } catch (e) {
      AppLog.e('fetching route from OSRM', e);
      return {};
    }
  }

  /// Full-text search across profiles and posts
  Future<List<Map<String, dynamic>>> search({
    required String query,
    String? filter,
    double? lat,
    double? lng,
    double? radiusKm,
  }) async {
    try {
      if (query.trim().length < 2) return [];

      final queryParams = <String, dynamic>{
        'q': query.trim(),
      };
      
      if (filter != null) queryParams['filter'] = filter;
      if (lat != null && lng != null && radiusKm != null) {
        queryParams['lat'] = lat;
        queryParams['lng'] = lng;
        queryParams['radius_km'] = radiusKm;
      }

      final response = await _apiClient.dio.get(
        ApiConstants.search,
        queryParameters: queryParams,
      );

      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      AppLog.e('performing search', e);
      return [];
    }
  }

  /// Get search history
  Future<List<Map<String, dynamic>>> getSearchHistory({required String profileId}) async {
    try {
      final response = await _apiClient.dio.get(
        ApiConstants.searchHistory,
        options: Options(headers: {'x-profile-id': profileId}),
      );
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      AppLog.e('getting search history', e);
      return [];
    }
  }

  /// Add search history
  Future<void> addSearchHistory({required String profileId, required String query}) async {
    try {
      await _apiClient.dio.post(
        ApiConstants.searchHistory,
        data: {'query': query.trim()},
        options: Options(headers: {'x-profile-id': profileId}),
      );
    } catch (e) {
      AppLog.e('adding search history', e);
    }
  }

  /// Clear search history
  Future<void> clearSearchHistory({required String profileId}) async {
    try {
      await _apiClient.dio.delete(
        ApiConstants.searchHistory,
        options: Options(headers: {'x-profile-id': profileId}),
      );
    } catch (e) {
      AppLog.e('clearing search history', e);
    }
  }

  /// Get orphanage needs
  Future<List<Map<String, dynamic>>> getOrphanageNeeds(String profileId) async {
    try {
      final response = await _apiClient.dio.get(
        ApiConstants.getProfileNeeds(profileId),
      );
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      AppLog.e('getting orphanage needs', e);
      return [];
    }
  }
}

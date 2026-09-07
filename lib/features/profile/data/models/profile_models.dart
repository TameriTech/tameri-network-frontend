import '../../../../core/network/api_constants.dart';

class ProfileResponse {
  final String id;
  final String profileType; // 'visitor' or 'orphanage'

  // Name fields
  final String name;
  final String firstName;
  final String lastName;
  final String? middleName;

  // Contact
  final String? email;
  final String? phoneNumber;

  // Media
  final String? avatarUrl;
  final String? coverUrl;

  // Common profile fields
  final String? bio;
  final String? motto;
  final int completionPercentage;
  final String? verificationStatus;

  // Visitor-specific
  final String? preferredCauses;
  final String? donationFrequency;

  // Orphanage-specific
  final String? orphanageName;
  final String? registrationNumber;
  final String? country;
  final String? city;
  final String? streetAddress;
  final String? website;
  final String? missionStatement;
  final String? fundingNeeds;
  final String? legalStatus;
  final String? contactEmail;
  final String? establishmentDate;
  final double? latitude;
  final double? longitude;
  final int? numberOfChildren;
  final int? numberOfStaff;

  // Banking
  final String? bankName;
  final String? bankAccountName;
  final String? bankAccountNumber;
  final String? bankRoutingCode;

  // Stats
  int followersCount;
  final int followingCount;
  final int postsCount;
  final int donationsReceivedCount;
  final int donationsGivenCount;
  final int totalLikesReceived;

  // Status
  final bool isActive;
  final bool isDisabled;
  
  // Relationships
  bool isFollowing;

  ProfileResponse({
    required this.id,
    required this.profileType,
    required this.name,
    required this.firstName,
    required this.lastName,
    this.middleName,
    this.email,
    this.phoneNumber,
    this.avatarUrl,
    this.coverUrl,
    this.bio,
    this.motto,
    this.completionPercentage = 0,
    this.verificationStatus,
    this.preferredCauses,
    this.donationFrequency,
    this.orphanageName,
    this.registrationNumber,
    this.country,
    this.city,
    this.streetAddress,
    this.website,
    this.missionStatement,
    this.fundingNeeds,
    this.legalStatus,
    this.contactEmail,
    this.establishmentDate,
    this.latitude,
    this.longitude,
    this.numberOfChildren,
    this.numberOfStaff,
    this.bankName,
    this.bankAccountName,
    this.bankAccountNumber,
    this.bankRoutingCode,
    this.followersCount = 0,
    this.followingCount = 0,
    this.postsCount = 0,
    this.donationsReceivedCount = 0,
    this.donationsGivenCount = 0,
    this.totalLikesReceived = 0,
    this.isActive = true,
    this.isDisabled = false,
    this.isFollowing = false,
  });

  factory ProfileResponse.fromJson(Map<String, dynamic> json) {
    return ProfileResponse(
      id: json['id']?.toString() ?? '',
      profileType: json['profile_type'] ?? 'visitor',
      name: json['name'] ?? '',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      middleName: json['middle_name'],
      email: json['email'],
      phoneNumber: json['phone_number'],
      avatarUrl: json['avatar_url'],
      coverUrl: json['cover_url'],
      bio: json['bio'],
      motto: json['motto'],
      completionPercentage: json['completion_percentage'] ?? 0,
      verificationStatus: json['verification_status'],
      preferredCauses: json['preferred_causes'],
      donationFrequency: json['donation_frequency'],
      orphanageName: json['orphanage_name'],
      registrationNumber: json['registration_number'],
      country: json['country'],
      city: json['city'],
      streetAddress: json['street_address'],
      website: json['website'],
      missionStatement: json['mission_statement'],
      fundingNeeds: json['funding_needs'],
      legalStatus: json['legal_status'],
      contactEmail: json['contact_email'],
      establishmentDate: json['establishment_date'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      numberOfChildren: json['number_of_children'],
      numberOfStaff: json['number_of_staff'],
      bankName: json['bank_name'],
      bankAccountName: json['bank_account_name'],
      bankAccountNumber: json['bank_account_number'],
      bankRoutingCode: json['bank_routing_code'],
      followersCount: json['followers_count'] ?? 0,
      followingCount: json['following_count'] ?? 0,
      postsCount: json['posts_count'] ?? 0,
      donationsReceivedCount: json['donations_received_count'] ?? 0,
      donationsGivenCount: json['donations_given_count'] ?? 0,
      totalLikesReceived: json['total_likes_received'] ?? 0,
      isFollowing: json['is_following'] == true,
      isActive: json['is_active'] ?? true,
      isDisabled: json['is_disabled'] ?? false,
    );
  }

  /// The display name — shows orphanage name for orphanages, full name for visitors
  String get displayName {
    if (profileType == 'orphanage' && orphanageName != null && orphanageName!.isNotEmpty) {
      return orphanageName!;
    }
    return name.isNotEmpty ? name : '$firstName $lastName'.trim();
  }

  /// Location string — combines city and country
  String? get location {
    final parts = <String>[];
    if (streetAddress != null && streetAddress!.isNotEmpty) parts.add(streetAddress!);
    if (city != null && city!.isNotEmpty) parts.add(city!);
    if (country != null && country!.isNotEmpty) parts.add(country!);
    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

  String? get fullAvatarUrl {
    if (avatarUrl == null || avatarUrl!.isEmpty) return null;
    // If it's already a full URL (e.g., presigned or external), use it directly.
    if (avatarUrl!.startsWith('http')) return avatarUrl;
    // Otherwise construct the direct MinIO media URL.
    // The avatarUrl is inherently unique since it uses a UUID in the object name!
    return '${ApiConstants.mediaBaseUrl}/$avatarUrl';
  }

  String? get fullCoverUrl {
    if (coverUrl == null || coverUrl!.isEmpty) return null;
    if (coverUrl!.startsWith('http')) return coverUrl;
    return '${ApiConstants.mediaBaseUrl}/$coverUrl';
  }
}

class UserSettingsResponse {
  final bool disableAllNotifications;
  final bool notifyNewDonations;
  final bool notifyEventsActivities;
  final bool notifyOrphanageUpdates;
  final bool notifyRealTime;
  final bool notifyDaily;
  final bool notifyWeekly;
  final bool notifyViaSms;
  final bool notifyViaEmail;
  final bool privateAccount;
  final bool allowPostViewVisibility;
  final bool locationAccess;
  final bool darkMode;
  final String language;

  UserSettingsResponse({
    this.disableAllNotifications = false,
    this.notifyNewDonations = true,
    this.notifyEventsActivities = true,
    this.notifyOrphanageUpdates = true,
    this.notifyRealTime = true,
    this.notifyDaily = true,
    this.notifyWeekly = true,
    this.notifyViaSms = false,
    this.notifyViaEmail = true,
    this.privateAccount = false,
    this.allowPostViewVisibility = true,
    this.locationAccess = false,
    this.darkMode = false,
    this.language = 'English',
  });

  factory UserSettingsResponse.fromJson(Map<String, dynamic> json) {
    return UserSettingsResponse(
      disableAllNotifications: json['disable_all_notifications'] ?? false,
      notifyNewDonations: json['notify_new_donations'] ?? true,
      notifyEventsActivities: json['notify_events_activities'] ?? true,
      notifyOrphanageUpdates: json['notify_orphanage_updates'] ?? true,
      notifyRealTime: json['notify_real_time'] ?? true,
      notifyDaily: json['notify_daily'] ?? true,
      notifyWeekly: json['notify_weekly'] ?? true,
      notifyViaSms: json['notify_via_sms'] ?? false,
      notifyViaEmail: json['notify_via_email'] ?? true,
      privateAccount: json['private_account'] ?? false,
      allowPostViewVisibility: json['allow_post_view_visibility'] ?? true,
      locationAccess: json['location_access'] ?? false,
      darkMode: json['dark_mode'] ?? false,
      language: json['language'] ?? 'English',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'disable_all_notifications': disableAllNotifications,
      'notify_new_donations': notifyNewDonations,
      'notify_events_activities': notifyEventsActivities,
      'notify_orphanage_updates': notifyOrphanageUpdates,
      'notify_real_time': notifyRealTime,
      'notify_daily': notifyDaily,
      'notify_weekly': notifyWeekly,
      'notify_via_sms': notifyViaSms,
      'notify_via_email': notifyViaEmail,
      'private_account': privateAccount,
      'allow_post_view_visibility': allowPostViewVisibility,
      'location_access': locationAccess,
      'dark_mode': darkMode,
      'language': language,
    };
  }
}

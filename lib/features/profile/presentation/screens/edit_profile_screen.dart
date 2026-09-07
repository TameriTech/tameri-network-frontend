import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/inputs/country_picker.dart';
import '../../../../shared/widgets/loading/loading_overlay.dart';
import '../../../../core/utils/error_parser.dart';
import '../../data/repositories/profile_api.dart';
import '../../data/models/profile_models.dart';
import 'package:cached_network_image/cached_network_image.dart';

class EditProfileScreen extends StatefulWidget {
  final ProfileResponse profile;

  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final ProfileApi _profileApi = ProfileApi();
  bool _isSaving = false;
  bool _isUploadingAvatar = false;
  bool _isUploadingCover = false;
  bool _isLocating = false;
  CountryData? _selectedCountry;

  String? _avatarUrl;
  String? _coverUrl;
  int _completionPercentage = 0;
  File? _localAvatarFile;
  File? _localCoverFile;
  final ImagePicker _imagePicker = ImagePicker();

  late final bool _isOrphanage;

  // ── Basic ─────────────────────────────────────────────────────────────────
  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _middleNameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _mottoCtrl;

  // ── Visitor-specific ──────────────────────────────────────────────────────
  late final TextEditingController _preferredCausesCtrl;
  String? _donationFrequency;

  // ── Orphanage-specific ────────────────────────────────────────────────────
  late final TextEditingController _orphanageNameCtrl;
  late final TextEditingController _regNumberCtrl;
  late final TextEditingController _missionCtrl;
  late final TextEditingController _fundingNeedsCtrl;
  late final TextEditingController _websiteCtrl;
  String? _legalStatus;
  late final TextEditingController _childrenCtrl;
  late final TextEditingController _staffCtrl;
  late final TextEditingController _contactEmailCtrl;
  late final TextEditingController _estDateCtrl;

  // ── Location ──────────────────────────────────────────────────────────────
  late final TextEditingController _countryCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _streetCtrl;
  late final TextEditingController _latCtrl;
  late final TextEditingController _lngCtrl;

  // ── Banking (orphanage) ───────────────────────────────────────────────────
  late final TextEditingController _bankNameCtrl;
  late final TextEditingController _bankAccountNameCtrl;
  late final TextEditingController _bankAccountNumCtrl;
  late final TextEditingController _bankRoutingCtrl;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _isOrphanage = p.profileType == 'orphanage';

    _avatarUrl = p.fullAvatarUrl;
    _coverUrl = p.fullCoverUrl;
    _completionPercentage = p.completionPercentage;

    _firstNameCtrl = TextEditingController(text: p.firstName);
    _lastNameCtrl = TextEditingController(text: p.lastName);
    _middleNameCtrl = TextEditingController(text: p.middleName ?? '');
    _bioCtrl = TextEditingController(text: p.bio ?? '');
    _mottoCtrl = TextEditingController(text: p.motto ?? '');

    _preferredCausesCtrl = TextEditingController(text: p.preferredCauses ?? '');
    _donationFrequency = p.donationFrequency;

    _orphanageNameCtrl = TextEditingController(text: p.orphanageName ?? '');
    _regNumberCtrl = TextEditingController(text: p.registrationNumber ?? '');
    _missionCtrl = TextEditingController(text: p.missionStatement ?? '');
    _fundingNeedsCtrl = TextEditingController(text: p.fundingNeeds ?? '');
    _websiteCtrl = TextEditingController(text: p.website ?? '');
    _legalStatus = p.legalStatus;
    if (_legalStatus != null && _legalStatus!.isNotEmpty && !['Registered Non-Profit', 'Government Organization', 'Community-Based Organization', 'Faith-Based Organization', 'Other'].contains(_legalStatus)) {
      _legalStatus = 'Other';
    }
    _childrenCtrl = TextEditingController(text: p.numberOfChildren?.toString() ?? '');
    _staffCtrl = TextEditingController(text: p.numberOfStaff?.toString() ?? '');
    _contactEmailCtrl = TextEditingController(text: p.contactEmail ?? '');
    _estDateCtrl = TextEditingController(text: p.establishmentDate ?? '');

    _countryCtrl = TextEditingController(text: p.country ?? '');
    _cityCtrl = TextEditingController(text: p.city ?? '');
    _streetCtrl = TextEditingController(text: p.streetAddress ?? '');
    _latCtrl = TextEditingController(text: p.latitude?.toString() ?? '');
    _lngCtrl = TextEditingController(text: p.longitude?.toString() ?? '');
    // Pre-select country
    if (p.country != null && p.country!.isNotEmpty) {
      _selectedCountry = kAllCountries.where((c) => c.name == p.country).firstOrNull;
    }

    _bankNameCtrl = TextEditingController(text: p.bankName ?? '');
    _bankAccountNameCtrl = TextEditingController(text: p.bankAccountName ?? '');
    _bankAccountNumCtrl = TextEditingController(text: p.bankAccountNumber ?? '');
    _bankRoutingCtrl = TextEditingController(text: p.bankRoutingCode ?? '');
  }

  @override
  void dispose() {
    for (final c in [
      _firstNameCtrl, _lastNameCtrl, _middleNameCtrl, _bioCtrl, _mottoCtrl,
      _preferredCausesCtrl,
      _orphanageNameCtrl, _regNumberCtrl, _missionCtrl, _fundingNeedsCtrl,
      _websiteCtrl, _childrenCtrl, _staffCtrl,
      _contactEmailCtrl, _estDateCtrl,
      _countryCtrl, _cityCtrl, _streetCtrl, _latCtrl, _lngCtrl,
      _bankNameCtrl, _bankAccountNameCtrl, _bankAccountNumCtrl, _bankRoutingCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final Map<String, dynamic> data = {};

      // Common
      if (_firstNameCtrl.text.trim().isNotEmpty) data['first_name'] = _firstNameCtrl.text.trim();
      if (_lastNameCtrl.text.trim().isNotEmpty) data['last_name'] = _lastNameCtrl.text.trim();
      if (_middleNameCtrl.text.trim().isNotEmpty) data['middle_name'] = _middleNameCtrl.text.trim();
      if (_bioCtrl.text.trim().isNotEmpty) data['bio'] = _bioCtrl.text.trim();
      if (_mottoCtrl.text.trim().isNotEmpty) data['motto'] = _mottoCtrl.text.trim();

      // Location
      if (_selectedCountry != null) data['country'] = _selectedCountry!.name;
      if (_cityCtrl.text.trim().isNotEmpty) data['city'] = _cityCtrl.text.trim();
      if (_streetCtrl.text.trim().isNotEmpty) data['street_address'] = _streetCtrl.text.trim();
      if (_latCtrl.text.trim().isNotEmpty) data['latitude'] = double.tryParse(_latCtrl.text.trim());
      if (_lngCtrl.text.trim().isNotEmpty) data['longitude'] = double.tryParse(_lngCtrl.text.trim());

      if (_isOrphanage) {
        if (_orphanageNameCtrl.text.trim().isNotEmpty) data['orphanage_name'] = _orphanageNameCtrl.text.trim();
        if (_regNumberCtrl.text.trim().isNotEmpty) data['registration_number'] = _regNumberCtrl.text.trim();
        if (_missionCtrl.text.trim().isNotEmpty) data['mission_statement'] = _missionCtrl.text.trim();
        if (_fundingNeedsCtrl.text.trim().isNotEmpty) data['funding_needs'] = _fundingNeedsCtrl.text.trim();
        if (_websiteCtrl.text.trim().isNotEmpty) data['website'] = _websiteCtrl.text.trim();
        if (_legalStatus != null && _legalStatus!.trim().isNotEmpty) data['legal_status'] = _legalStatus!.trim();
        if (_childrenCtrl.text.trim().isNotEmpty) data['number_of_children'] = int.tryParse(_childrenCtrl.text.trim());
        if (_staffCtrl.text.trim().isNotEmpty) data['number_of_staff'] = int.tryParse(_staffCtrl.text.trim());
        if (_contactEmailCtrl.text.trim().isNotEmpty) data['contact_email'] = _contactEmailCtrl.text.trim();
        if (_estDateCtrl.text.trim().isNotEmpty) data['establishment_date'] = _estDateCtrl.text.trim();
        if (_bankNameCtrl.text.trim().isNotEmpty) data['bank_name'] = _bankNameCtrl.text.trim();
        if (_bankAccountNameCtrl.text.trim().isNotEmpty) data['bank_account_name'] = _bankAccountNameCtrl.text.trim();
        if (_bankAccountNumCtrl.text.trim().isNotEmpty) data['bank_account_number'] = _bankAccountNumCtrl.text.trim();
        if (_bankRoutingCtrl.text.trim().isNotEmpty) data['bank_routing_code'] = _bankRoutingCtrl.text.trim();
      } else {
        if (_preferredCausesCtrl.text.trim().isNotEmpty) data['preferred_causes'] = _preferredCausesCtrl.text.trim();
        if (_donationFrequency != null) data['donation_frequency'] = _donationFrequency;
      }

      final updatedProfile = await _profileApi.updateMyProfile(widget.profile.id, data);

      if (mounted) {
        setState(() {
          _isSaving = false;
          _completionPercentage = updatedProfile.completionPercentage;
          _avatarUrl = updatedProfile.fullAvatarUrl;
          _coverUrl = updatedProfile.fullCoverUrl;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text('Profile updated successfully!', style: GoogleFonts.inter(color: Colors.white)),
            ]),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
        Navigator.pop(context, true); // Return true to trigger reload
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        _showError(parseError(e));
      }
    }
  }

  Future<void> _detectLocation() async {
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Location services are disabled. Enable them in your device settings.');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw Exception('Location permission was denied.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied. Enable them in your device Settings app.');
      }

      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium);
      if (mounted) {
        setState(() {
          _latCtrl.text = pos.latitude.toStringAsFixed(6);
          _lngCtrl.text = pos.longitude.toStringAsFixed(6);
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('GPS location captured!', style: GoogleFonts.inter()),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ));
      }
    } catch (e) {
      if (mounted) _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_outline, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: GoogleFonts.inter())),
      ]),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  bool _wasModified = false;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _wasModified);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 1,
          shadowColor: Colors.black.withOpacity(0.06),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textBlack, size: 20),
            onPressed: () => Navigator.pop(context, _wasModified),
          ),
        title: Text('Edit Profile',
            style: GoogleFonts.inter(color: AppColors.textBlack, fontSize: 17, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: Text('Save', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Header
                _buildImageHeader(),

                // Completion banner
                _buildCompletionBanner(),
                const SizedBox(height: 24),

                // Sections
                _buildSection('Basic Information', Icons.person_rounded, _buildBasicFields()),
                _buildSection('Location', Icons.location_on_rounded, _buildLocationFields()),

                if (_isOrphanage) ...[
                  _buildSection('Orphanage Details', Icons.home_work_rounded, _buildOrphanageFields()),
                  _buildStarsInfo(),
                ] else
                  _buildSection('Donor Preferences', Icons.favorite_rounded, _buildVisitorFields()),

                const SizedBox(height: 40),
              ],
            ),
          ),
          if (_isSaving)
            const TameriLoadingOverlay(message: 'Saving changes...', icon: Icons.save_rounded),
        ],
      ),
    ));
  }

  Widget _buildImageHeader() {
    return SizedBox(
      height: 220, // 160 for cover + 60 for avatar overlap
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Cover Image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            image: _localCoverFile != null
                ? DecorationImage(image: FileImage(_localCoverFile!), fit: BoxFit.cover)
                : _coverUrl != null
                    ? DecorationImage(image: CachedNetworkImageProvider(_coverUrl!), fit: BoxFit.cover)
                    : const DecorationImage(
                        image: AssetImage('assets/images/orphanages.png'),
                        fit: BoxFit.cover,
                      ),
          ),
          child: _isUploadingCover 
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.black.withOpacity(0.25),
                ),
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: GestureDetector(
                      onTap: () => _pickAndUploadImage(true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.photo_camera, color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              _coverUrl == null ? 'Add Cover' : 'Change Cover',
                              style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ), // closes Row
                      ), // closes Container
                    ), // closes GestureDetector
                  ), // closes Padding
                ), // closes Align
              ), // closes Container (ternary)
            ), // closes Container
          ), // closes Positioned
        // Avatar Image
        Positioned(
          top: 114, // 160 - 46 (half of radius 46)
          left: 20,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                ),
                child: CircleAvatar(
                  radius: 46,
                  backgroundImage: _localAvatarFile != null
                      ? FileImage(_localAvatarFile!) as ImageProvider
                      : (_avatarUrl != null
                          ? CachedNetworkImageProvider(_avatarUrl!) as ImageProvider
                          : const AssetImage('assets/images/logo.png')),
                  child: _isUploadingAvatar 
                      ? const CircularProgressIndicator(color: Colors.white) 
                      : null,
                ),
              ),
              if (!_isUploadingAvatar)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: () => _pickAndUploadImage(false),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ));
  }

  Future<void> _pickAndUploadImage(bool isCover) async {
    if (_isUploadingCover || _isUploadingAvatar) return; // Prevent concurrent uploads
    
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Photo Gallery'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final picked = await _imagePicker.pickImage(source: source);
      if (picked == null) return;
      
      final file = File(picked.path);
      setState(() {
        if (isCover) {
          _isUploadingCover = true;
          _localCoverFile = file;
        } else {
          _isUploadingAvatar = true;
          _localAvatarFile = file;
        }
      });
      
      ProfileResponse updatedProfile;
      
      if (isCover) {
        updatedProfile = await _profileApi.uploadCover(widget.profile.id, file);
        setState(() {
          _coverUrl = updatedProfile.fullCoverUrl;
          _completionPercentage = updatedProfile.completionPercentage;
          _wasModified = true;
        });
      } else {
        updatedProfile = await _profileApi.uploadAvatar(widget.profile.id, file);
        setState(() {
          _avatarUrl = updatedProfile.fullAvatarUrl;
          _completionPercentage = updatedProfile.completionPercentage;
          _wasModified = true;
        });
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${isCover ? "Cover" : "Profile"} picture updated successfully!'),
            backgroundColor: Colors.green,
          )
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red)
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingCover = false;
          _isUploadingAvatar = false;
        });
      }
    }
  }

  Widget _buildCompletionBanner() {
    final pct = _completionPercentage;
    if (pct >= 100) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryBlue.withOpacity(0.08), AppColors.primaryBlue.withOpacity(0.03)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_rounded, color: AppColors.primaryBlue, size: 18),
              const SizedBox(width: 8),
              Text('Profile is $pct% complete',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.primaryBlue, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct / 100,
              backgroundColor: AppColors.primaryBlue.withOpacity(0.12),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 8),
          Text('Fill in all fields below to reach 100% and unlock more features.',
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLightGrey)),
        ],
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, List<Widget> fields) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primaryBlue),
          ),
          const SizedBox(width: 10),
          Text(title, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textBlack)),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: fields,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  List<Widget> _buildBasicFields() {
    return [
      if (!_isOrphanage) ...[
        _inlineRow('First Name', _firstNameCtrl, 'First name', 'Last Name', _lastNameCtrl, 'Last name', maxLengthA: 30, maxLengthB: 30),
        _divider(),
        _editField('Middle Name', _middleNameCtrl, hint: 'Optional', maxLength: 30),
        _divider(),
      ] else ...[
        _editField('Full name of director / Founder *', _firstNameCtrl, hint: 'Full name of director / Founder', maxLength: 30),
        _divider(),
        _editField('Orphanage Name *', _orphanageNameCtrl, hint: 'Official registered name', maxLength: 30),
        _divider(),
      ],
      _editField('Motto (Short Tagline) *', _mottoCtrl, hint: 'e.g. Hope • Love • Faith', maxLines: 1),
      _divider(),
      _editField('Bio *', _bioCtrl, hint: 'Tell your story in a few words...', maxLines: 3, maxLength: 130),
    ];
  }

  List<Widget> _buildLocationFields() {
    return [
      _locationButton(),
      if (_latCtrl.text.isNotEmpty) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.green.shade300)),
          child: Row(children: [
            Icon(Icons.check_circle_rounded, color: Colors.green.shade700, size: 16),
            const SizedBox(width: 8),
            Text('GPS captured: ${_latCtrl.text.substring(0, _latCtrl.text.length > 8 ? 8 : _latCtrl.text.length)}, ${_lngCtrl.text.substring(0, _lngCtrl.text.length > 8 ? 8 : _lngCtrl.text.length)}',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.green.shade700, fontWeight: FontWeight.w600)),
          ]),
        ),
      ],
      _divider(),
      // Country picker
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Country *', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textLightGrey)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () async {
            final picked = await showCountryPicker(context);
            if (picked != null) setState(() => _selectedCountry = picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: _selectedCountry != null ? AppColors.primaryBlue.withOpacity(0.4) : const Color(0xFFEEEEEE)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              if (_selectedCountry != null) ...[
                Text(_selectedCountry!.flag, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(child: Text(_selectedCountry!.name, style: GoogleFonts.inter(fontSize: 14, color: AppColors.textBlack, fontWeight: FontWeight.w500))),
              ] else
                Expanded(child: Text('Select country', style: GoogleFonts.inter(fontSize: 14, color: AppColors.textLightGrey))),
              const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textLightGrey, size: 20),
            ]),
          ),
        ),
      ]),
      _divider(),
      _editField('City / Town *', _cityCtrl, hint: 'e.g. Yaoundé'),
      _divider(),
      _editField('Street / Neighbourhood', _streetCtrl, hint: 'e.g. Emana, Rue du Marché'),
    ];
  }

  List<Widget> _buildVisitorFields() {
    return [
      _editField('Preferred Causes *', _preferredCausesCtrl, hint: 'e.g. Education, Health, Nutrition'),
      _divider(),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Donation Frequency *',
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textLightGrey)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _donationFrequency,
            hint: Text('Select frequency', style: GoogleFonts.inter(color: AppColors.textLightGrey, fontSize: 14)),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            items: ['one-time', 'monthly', 'yearly'].map((v) => DropdownMenuItem(
              value: v,
              child: Text(v, style: GoogleFonts.inter(fontSize: 14)),
            )).toList(),
            onChanged: (v) => setState(() => _donationFrequency = v),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildOrphanageFields() {
    return [
      _editField('Registration / NGO Number *', _regNumberCtrl, hint: 'Official legal registration number'),
      _divider(),
      _editField('Mission Statement *', _missionCtrl, hint: 'Your orphanage\'s core mission and vision...', maxLines: 4),
      _divider(),
      _editField('Funding Needs', _fundingNeedsCtrl, hint: 'Describe what resources you urgently need...', maxLines: 3),
      _divider(),
      _editField('Website', _websiteCtrl, hint: 'https://www.yourorphanage.org', keyboard: TextInputType.url),
      _divider(),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Legal / NGO Status *',
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textLightGrey)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _legalStatus,
            hint: Text('Select status', style: GoogleFonts.inter(color: AppColors.textLightGrey, fontSize: 14)),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            items: ['Registered Non-Profit', 'Government Organization', 'Community-Based Organization', 'Faith-Based Organization', 'Other'].map((v) => DropdownMenuItem(
              value: v,
              child: Text(v, style: GoogleFonts.inter(fontSize: 14)),
            )).toList(),
            onChanged: (v) => setState(() => _legalStatus = v),
          ),
        ],
      ),
      _divider(),
      _inlineRow('Children in Care *', _childrenCtrl, 'Total count', 'Staff Members', _staffCtrl, 'Total count',
          keyboardA: TextInputType.number, keyboardB: TextInputType.number),
      _divider(),
      _editField('Founder Email *', _contactEmailCtrl, hint: 'Email of Founder / Director / Orphanage', keyboard: TextInputType.emailAddress),
      _divider(),
      _datePickerField('Year Established *', _estDateCtrl, hint: 'Select year established'),
    ];
  }

  Widget _buildStarsInfo() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accentOrange.withOpacity(0.4)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('⭐', style: TextStyle(fontSize: 26)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Donations use Tameri Stars',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFFB06000))),
          const SizedBox(height: 4),
          Text('Donors send Stars to your orphanage. Tameri converts those Stars into real funds and transfers them to you. No bank details needed here.',
              style: GoogleFonts.inter(fontSize: 12, color: Color(0xFFB06000))),
        ])),
      ]),
    );
  }



  Widget _locationButton() {
    return GestureDetector(
      onTap: _isLocating ? null : _detectLocation,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.primaryBlue, Color(0xFF1E9BB5)]),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _isLocating
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.my_location_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              _isLocating ? 'Detecting...' : 'Detect My Location (GPS)',
              style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editField(String label, TextEditingController ctrl, {
    String hint = '',
    int maxLines = 1,
    int? maxLength,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textLightGrey)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboard,
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textBlack),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(color: AppColors.textLightGrey, fontSize: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFEEEEEE))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFEEEEEE))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5)),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: maxLines > 1 ? 12 : 12),
            isDense: true,
          ),
        ),
      ],
    );
  }

  Widget _datePickerField(String label, TextEditingController ctrl, {String hint = ''}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textLightGrey)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: AppColors.primaryBlue,
                      onPrimary: Colors.white,
                      onSurface: AppColors.textBlack,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (date != null) {
              setState(() {
                ctrl.text = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
              });
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFEEEEEE)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ctrl.text.isEmpty ? hint : ctrl.text,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: ctrl.text.isEmpty ? AppColors.textLightGrey : AppColors.textBlack,
                  ),
                ),
                const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.textLightGrey),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _inlineRow(
    String labelA, TextEditingController ctrlA, String hintA,
    String labelB, TextEditingController ctrlB, String hintB, {
    TextInputType keyboardA = TextInputType.text,
    TextInputType keyboardB = TextInputType.text,
    int? maxLengthA,
    int? maxLengthB,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _editField(labelA, ctrlA, hint: hintA, keyboard: keyboardA, maxLength: maxLengthA)),
        const SizedBox(width: 12),
        Expanded(child: _editField(labelB, ctrlB, hint: hintB, keyboard: keyboardB, maxLength: maxLengthB)),
      ],
    );
  }

  Widget _divider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 12),
    child: Divider(height: 1, color: Color(0xFFF0F0F0)),
  );
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/loading/loading_overlay.dart';
import '../../../../shared/widgets/inputs/country_picker.dart';
import '../../../../core/utils/error_parser.dart';
import '../../data/repositories/profile_api.dart';
import '../../data/models/profile_models.dart';
import '../../../home/presentation/screens/home_screen.dart';
import 'profile_screen.dart';

class OrphanageSetupScreen extends StatefulWidget {
  const OrphanageSetupScreen({super.key});
  @override
  State<OrphanageSetupScreen> createState() => _OrphanageSetupScreenState();
}

class _OrphanageSetupScreenState extends State<OrphanageSetupScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _cardController;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;

  int _currentStep = 0;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isLocating = false;
  ProfileResponse? _profile;
  final ProfileApi _profileApi = ProfileApi();

  // Step 1
  final _missionCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  String? _legalStatus;
  final _fundingNeedsCtrl = TextEditingController();

  // Step 2 — Location
  CountryData? _selectedCountry;
  final _cityCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  double? _latitude;
  double? _longitude;

  // Step 3 — Capacity (no bank fields — payments use Stars)
  final _childrenCtrl = TextEditingController();
  final _staffCtrl = TextEditingController();
  final _contactEmailCtrl = TextEditingController();
  final _estDateCtrl = TextEditingController();

  static const _steps = [
    _StepCfg('Mission & Identity', 'Tell the world who you are and what drives you.', Icons.volunteer_activism_rounded, Color(0xFF0676A8)),
    _StepCfg('Location', 'Help donors find and connect with your orphanage.', Icons.location_on_rounded, Color(0xFF1E9BB5)),
    _StepCfg('Capacity & Operations', 'Share key facts about the children you care for.', Icons.groups_rounded, Color(0xFFFF8A00)),
  ];

  @override
  void initState() {
    super.initState();
    _cardController = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
    _cardFade = CurvedAnimation(parent: _cardController, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _cardController, curve: Curves.easeOut));
    _cardController.forward();
    
    // Add listeners for real-time completion %
    for (final c in [_missionCtrl, _cityCtrl, _childrenCtrl, _contactEmailCtrl, _estDateCtrl]) {
      c.addListener(() { if (mounted) setState(() {}); });
    }
    
    _loadProfile();
  }

  @override
  void dispose() {
    _cardController.dispose();
    _pageController.dispose();
    for (final c in [_missionCtrl, _websiteCtrl, _fundingNeedsCtrl,
      _cityCtrl, _streetCtrl, _childrenCtrl, _staffCtrl, _contactEmailCtrl, _estDateCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final p = await _profileApi.getMyProfile();
      if (mounted) {
        setState(() {
          _profile = p;
          _isLoading = false;
          _missionCtrl.text = p.missionStatement ?? '';
          _websiteCtrl.text = p.website ?? '';
          _legalStatus = p.legalStatus;
          if (_legalStatus != null && _legalStatus!.isNotEmpty && !['Registered Non-Profit', 'Government Organization', 'Community-Based Organization', 'Faith-Based Organization', 'Other'].contains(_legalStatus)) {
            _legalStatus = 'Other';
          }
          _cityCtrl.text = p.city ?? '';
          _childrenCtrl.text = p.numberOfChildren?.toString() ?? '';
          _staffCtrl.text = p.numberOfStaff?.toString() ?? '';
          // Pre-select country if exists
          if (p.country != null) {
            _selectedCountry = kAllCountries.where((c) => c.name == p.country).firstOrNull;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goToStep(int step) {
    if (step < 0 || step >= _steps.length) return;
    _cardController.reset();
    setState(() => _currentStep = step);
    _pageController.animateToPage(step, duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    _cardController.forward();
  }

  Future<void> _detectLocation() async {
    setState(() => _isLocating = true);
    try {
      bool svc = await Geolocator.isLocationServiceEnabled();
      if (!svc) throw Exception('Location services are disabled. Enable them in Settings.');
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) throw Exception('Location permission denied.');
      }
      if (perm == LocationPermission.deniedForever) throw Exception('Location permanently denied. Enable in device Settings.');
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium);
      if (mounted) {
        setState(() { _latitude = pos.latitude; _longitude = pos.longitude; });
        _showSnack('📍 Location captured successfully!', Colors.green.shade700);
      }
    } catch (e) {
      if (mounted) _showSnack(e.toString().replaceAll('Exception: ', ''), Colors.red.shade700);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _saveAndNext() async {
    if (_profile == null) { _goToStep(_currentStep + 1); return; }
    setState(() => _isSaving = true);
    try {
      final data = <String, dynamic>{};
      switch (_currentStep) {
        case 0:
          if (_missionCtrl.text.trim().isNotEmpty) data['mission_statement'] = _missionCtrl.text.trim();
          if (_fundingNeedsCtrl.text.trim().isNotEmpty) data['funding_needs'] = _fundingNeedsCtrl.text.trim();
          if (_websiteCtrl.text.trim().isNotEmpty) data['website'] = _websiteCtrl.text.trim();
          if (_legalStatus != null && _legalStatus!.trim().isNotEmpty) data['legal_status'] = _legalStatus!.trim();
          break;
        case 1:
          if (_selectedCountry != null) data['country'] = _selectedCountry!.name;
          if (_cityCtrl.text.trim().isNotEmpty) data['city'] = _cityCtrl.text.trim();
          if (_streetCtrl.text.trim().isNotEmpty) data['street_address'] = _streetCtrl.text.trim();
          if (_latitude != null) data['latitude'] = _latitude;
          if (_longitude != null) data['longitude'] = _longitude;
          break;
        case 2:
          if (_childrenCtrl.text.trim().isNotEmpty) data['number_of_children'] = int.tryParse(_childrenCtrl.text.trim());
          if (_staffCtrl.text.trim().isNotEmpty) data['number_of_staff'] = int.tryParse(_staffCtrl.text.trim());
          if (_contactEmailCtrl.text.trim().isNotEmpty) data['contact_email'] = _contactEmailCtrl.text.trim();
          if (_estDateCtrl.text.trim().isNotEmpty) data['establishment_date'] = _estDateCtrl.text.trim();
          break;
      }
      if (data.isNotEmpty) {
        final updated = await _profileApi.updateMyProfile(_profile!.id, data);
        if (mounted) setState(() => _profile = updated);
      }
      if (mounted) {
        setState(() => _isSaving = false);
        if (_currentStep < _steps.length - 1) _goToStep(_currentStep + 1);
        else _navigateToProfile();
      }
    } catch (e) {
      if (mounted) { setState(() => _isSaving = false); _showSnack(parseError(e), Colors.red.shade700); }
    }
  }

  void _navigateToProfile() {
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen(initialIndex: 4)), (r) => false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter(color: Colors.white)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
          : Stack(children: [
              Positioned(top: -60, right: -60, child: Container(width: 220, height: 220,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryBlue.withOpacity(0.05)))),
              SafeArea(child: Column(children: [
                _buildHeader(),
                _buildStepIndicator(),
                const SizedBox(height: 12),
                Expanded(child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(_steps.length, _buildPage),
                )),
                _buildActions(),
                const SizedBox(height: 20),
              ])),
              if (_isSaving) const TameriLoadingOverlay(message: 'Saving...', icon: Icons.save_rounded),
            ]),
    );
  }

  int get _localCompletionPct {
    if (_profile == null) return 0;
    int completed = 0;
    
    if (_profile?.avatarUrl != null) completed++;
    if (_profile?.bio != null && _profile!.bio!.isNotEmpty) completed++;
    if (_profile?.orphanageName != null && _profile!.orphanageName!.isNotEmpty) completed++;
    if (_profile?.registrationNumber != null && _profile!.registrationNumber!.isNotEmpty) completed++;
    
    if (_estDateCtrl.text.isNotEmpty) completed++;
    if (_childrenCtrl.text.isNotEmpty) completed++;
    if (_selectedCountry != null) completed++;
    if (_cityCtrl.text.isNotEmpty) completed++;
    if (_missionCtrl.text.isNotEmpty) completed++;
    if (_legalStatus != null && _legalStatus!.isNotEmpty) completed++;
    if (_contactEmailCtrl.text.isNotEmpty) completed++;
    
    return ((completed / 11) * 100).toInt();
  }

  Widget _buildHeader() {
    final pct = _localCompletionPct;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Complete Profile', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: AppColors.textBlack)),
          Text('Step ${_currentStep + 1} of ${_steps.length}', style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLightGrey)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.primaryBlue, Color(0xFF1E9BB5)]), borderRadius: BorderRadius.circular(20)),
          child: Text('$pct% Done', style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(children: [
        Row(children: List.generate(_steps.length, (i) => Expanded(
          child: GestureDetector(
            onTap: () => i <= _currentStep ? _goToStep(i) : null,
            child: AnimatedContainer(duration: const Duration(milliseconds: 400),
              height: 5, margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(4),
                color: i <= _currentStep ? AppColors.primaryBlue : const Color(0xFFDDE3EC))),
          ),
        ))),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_steps.length, (i) {
            final done = i < _currentStep; final cur = i == _currentStep;
            return GestureDetector(
              onTap: () => i <= _currentStep ? _goToStep(i) : null,
              child: Column(children: [
                AnimatedContainer(duration: const Duration(milliseconds: 300),
                  width: cur ? 46 : 38, height: cur ? 46 : 38,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: done ? AppColors.primaryBlue : cur ? AppColors.primaryBlue.withOpacity(0.12) : const Color(0xFFEEF0F4),
                    border: cur ? Border.all(color: AppColors.primaryBlue, width: 2) : null),
                  child: done ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
                      : Icon(_steps[i].icon, size: cur ? 22 : 18, color: cur ? AppColors.primaryBlue : AppColors.textLightGrey)),
                const SizedBox(height: 4),
                Text(_steps[i].title.split(' ').first,
                    style: GoogleFonts.inter(fontSize: 10, fontWeight: cur ? FontWeight.w700 : FontWeight.w500,
                        color: cur ? AppColors.primaryBlue : AppColors.textLightGrey)),
              ]),
            );
          })),
      ]),
    );
  }

  Widget _buildPage(int index) {
    return FadeTransition(
      opacity: index == _currentStep ? _cardFade : const AlwaysStoppedAnimation(1.0),
      child: SlideTransition(
        position: index == _currentStep ? _cardSlide : const AlwaysStoppedAnimation(Offset.zero),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _buildBanner(index),
            const SizedBox(height: 20),
            ..._fields(index),
          ]),
        ),
      ),
    );
  }

  Widget _buildBanner(int i) {
    final s = _steps[i];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [s.color, s.color.withOpacity(0.75)]),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: s.color.withOpacity(0.25), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Row(children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
            child: Icon(s.icon, color: Colors.white, size: 26)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.title, style: GoogleFonts.inter(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(s.subtitle, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.85), fontSize: 12)),
        ])),
      ]),
    );
  }

  List<Widget> _fields(int step) {
    switch (step) {
      case 0: return [
        _textArea('Mission Statement', _missionCtrl, 'Describe your orphanage\'s vision and mission...', Icons.format_quote_rounded, maxLines: 4),
        const SizedBox(height: 16),
        _textArea('Funding Needs', _fundingNeedsCtrl, 'What resources does your orphanage urgently need?', Icons.attach_money_rounded, maxLines: 3),
        const SizedBox(height: 16),
        _inputField('Website', _websiteCtrl, 'https://www.yourorphanage.org', Icons.language_rounded, keyboard: TextInputType.url),
        const SizedBox(height: 16),
        _dropdownField('Legal / NGO Status', _legalStatus, 'Select status', Icons.verified_rounded,
          ['Registered Non-Profit', 'Government Organization', 'Community-Based Organization', 'Faith-Based Organization', 'Other'],
          (v) => setState(() => _legalStatus = v)),
      ];
      case 1: return [
        _locationButton(),
        if (_latitude != null) ...[
          const SizedBox(height: 12),
          _locationTag(),
        ],
        const SizedBox(height: 16),
        _countryField(),
        const SizedBox(height: 16),
        _inputField('City / Town', _cityCtrl, 'e.g. Yaoundé', Icons.location_city_rounded),
        const SizedBox(height: 16),
        _inputField('Street / Neighbourhood', _streetCtrl, 'e.g. Emana, Rue du Marché', Icons.signpost_rounded),
      ];
      case 2: return [
        _starsInfoBanner(),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _inputField('Children in Care', _childrenCtrl, 'Total count', Icons.child_care_rounded, keyboard: TextInputType.number)),
          const SizedBox(width: 12),
          Expanded(child: _inputField('Staff Members', _staffCtrl, 'Total count', Icons.people_rounded, keyboard: TextInputType.number)),
        ]),
        const SizedBox(height: 16),
        _inputField('Founder Email', _contactEmailCtrl, 'Email of Founder / Director / Orphanage', Icons.email_rounded, keyboard: TextInputType.emailAddress),
        const SizedBox(height: 16),
        _datePickerField('Year Established', _estDateCtrl, 'Select date', Icons.calendar_month_rounded),
      ];
      default: return [];
    }
  }

  Widget _starsInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accentOrange.withOpacity(0.4)),
      ),
      child: Row(children: [
        const Text('⭐', style: TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Donations use Tameri Stars', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: const Color(0xFFB06000))),
          const SizedBox(height: 3),
          Text('Donors send Stars to your orphanage. Tameri converts Stars to cash and sends the funds directly to you. No bank info needed here.',
              style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFFB06000))),
        ])),
      ]),
    );
  }

  Widget _locationButton() {
    return GestureDetector(
      onTap: _isLocating ? null : _detectLocation,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.primaryBlue, Color(0xFF1E9BB5)]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.primaryBlue.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _isLocating
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Text(_isLocating ? 'Detecting location...' : 'Use GPS to Auto-Fill Location',
              style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
      ),
    );
  }

  Widget _locationTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.green.shade300)),
      child: Row(children: [
        Icon(Icons.check_circle_rounded, color: Colors.green.shade700, size: 18),
        const SizedBox(width: 8),
        Text('GPS captured: ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.green.shade700, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _countryField() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.flag_rounded, size: 15, color: AppColors.primaryBlue),
        const SizedBox(width: 6),
        Text('Country', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textBlack)),
      ]),
      const SizedBox(height: 6),
      GestureDetector(
        onTap: () async {
          final picked = await showCountryPicker(context);
          if (picked != null) setState(() => _selectedCountry = picked);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _selectedCountry != null ? AppColors.primaryBlue.withOpacity(0.4) : const Color(0xFFE8EDF2)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Row(children: [
            if (_selectedCountry != null) ...[
              Text(_selectedCountry!.flag, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(child: Text(_selectedCountry!.name,
                  style: GoogleFonts.inter(fontSize: 14, color: AppColors.textBlack, fontWeight: FontWeight.w500))),
            ] else
              Expanded(child: Text('Select your country', style: GoogleFonts.inter(fontSize: 14, color: AppColors.textLightGrey))),
            const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textLightGrey),
          ]),
        ),
      ),
    ]);
  }

  Widget _inputField(String label, TextEditingController ctrl, String hint, IconData icon,
      {TextInputType keyboard = TextInputType.text}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 15, color: AppColors.primaryBlue),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textBlack)),
      ]),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EDF2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: TextField(controller: ctrl, keyboardType: keyboard,
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textBlack),
          decoration: InputDecoration(hintText: hint,
            hintStyle: GoogleFonts.inter(color: AppColors.textLightGrey, fontSize: 13),
            border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
        ),
      ),
    ]);
  }

  Widget _textArea(String label, TextEditingController ctrl, String hint, IconData icon, {int maxLines = 3}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 15, color: AppColors.primaryBlue),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textBlack)),
      ]),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EDF2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: TextField(controller: ctrl, maxLines: maxLines,
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textBlack),
          decoration: InputDecoration(hintText: hint,
            hintStyle: GoogleFonts.inter(color: AppColors.textLightGrey, fontSize: 13),
            border: InputBorder.none, contentPadding: const EdgeInsets.all(14)),
        ),
      ),
    ]);
  }

  Widget _datePickerField(String label, TextEditingController ctrl, String hint, IconData icon) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 15, color: AppColors.primaryBlue),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textBlack)),
      ]),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDF2)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  ctrl.text.isEmpty ? hint : ctrl.text,
                  style: GoogleFonts.inter(
                    fontSize: 14, 
                    color: ctrl.text.isEmpty ? AppColors.textLightGrey : AppColors.textBlack
                  ),
                ),
              ),
              const Icon(Icons.arrow_drop_down, color: AppColors.textLightGrey),
            ],
          ),
        ),
      ),
    ]);
  }

  Widget _buildActions() {
    final isLast = _currentStep == _steps.length - 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(children: [
        if (_currentStep > 0) ...[
          OutlinedButton(
            onPressed: () => _goToStep(_currentStep - 1),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              side: const BorderSide(color: Color(0xFFDDE3EC)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: Row(children: [
              const Icon(Icons.arrow_back_rounded, size: 18, color: AppColors.textLightGrey),
              const SizedBox(width: 4),
              Text('Back', style: GoogleFonts.inter(color: AppColors.textLightGrey, fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(width: 10),
        ],
        if (!isLast) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: _navigateToProfile,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: Color(0xFFDDE3EC)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              child: Text('Skip', style: GoogleFonts.inter(color: AppColors.textLightGrey, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: _saveAndNext,
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(isLast ? 'Finish Setup' : 'Save & Next',
                  style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(width: 6),
              Icon(isLast ? Icons.check_circle_rounded : Icons.arrow_forward_rounded, color: Colors.white, size: 18),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _dropdownField(String label, String? value, String hint, IconData icon, List<String> items, ValueChanged<String?> onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 15, color: AppColors.primaryBlue),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textBlack)),
      ]),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EDF2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(hintText: hint,
            hintStyle: GoogleFonts.inter(color: AppColors.textLightGrey, fontSize: 13),
            border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textLightGrey),
          items: items.map((v) => DropdownMenuItem(value: v, child: Text(v, style: GoogleFonts.inter(fontSize: 14)))).toList(),
          onChanged: onChanged,
        ),
      ),
    ]);
  }
}

class _StepCfg {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  const _StepCfg(this.title, this.subtitle, this.icon, this.color);
}

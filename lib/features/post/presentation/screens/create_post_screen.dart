import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/post_service.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';

class CreatePostScreen extends StatefulWidget {
  final String? initialAction;
  final bool isOrphanage;
  
  const CreatePostScreen({super.key, this.initialAction, this.isOrphanage = false});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _targetAmountController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  
  bool _isPosting = false;
  bool _isFundraising = false;
  final List<String> _selectedImagePaths = [];
  final ImagePicker _picker = ImagePicker();
  final PostService _postService = PostService();

  // User profile data
  String _userName = '';
  String? _userAvatarUrl;
  String? _profileId;
  bool _isProfileLoaded = false;

  bool _isVideoFile(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.webm');
  }

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialAction == 'photo') {
        _pickImage(ImageSource.gallery);
      } else if (widget.initialAction == 'video') {
        _pickVideo();
      } else if (widget.initialAction == 'camera') {
        _pickImage(ImageSource.camera);
      }
    });
  }

  Future<void> _loadUserProfile() async {
    try {
      _profileId = await SecureStorage.getProfileId();
      final response = await ApiClient().dio.get(ApiConstants.getProfileMe);
      if (mounted) {
        setState(() {
          _userName = response.data['name'] ?? 'User';
          final avatarUrl = response.data['avatar_url'];
          if (avatarUrl != null && avatarUrl.toString().isNotEmpty) {
            _userAvatarUrl = avatarUrl.toString().startsWith('http')
                ? avatarUrl
                : '${ApiConstants.mediaBaseUrl}/$avatarUrl';
          }
          _isProfileLoaded = true;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (mounted) setState(() => _isProfileLoaded = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _subjectController.dispose();
    _targetAmountController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _handlePost() async {
    if (_controller.text.trim().isEmpty && _selectedImagePaths.isEmpty) return;
    if (_profileId == null) return;

    setState(() => _isPosting = true);
    
    try {
      List<File>? mediaFiles;
      if (_selectedImagePaths.isNotEmpty) {
        mediaFiles = _selectedImagePaths
            .where((p) => !p.startsWith('assets/'))
            .map((p) => File(p))
            .toList();
        if (mediaFiles.isEmpty) mediaFiles = null;
      }

      await _postService.createPost(
        content: _controller.text.trim(),
        profileId: _profileId!,
        postType: widget.isOrphanage ? 'orphanage' : 'visitor',
        subject: widget.isOrphanage ? _subjectController.text.trim().isNotEmpty ? _subjectController.text.trim() : null : null,
        isFundraisingPost: _isFundraising,
        targetAmount: _isFundraising && _targetAmountController.text.isNotEmpty ? double.tryParse(_targetAmountController.text) : null,
        currency: _isFundraising ? 'USD' : null,
        location: _locationController.text.trim().isNotEmpty ? _locationController.text.trim() : null,
        imageFiles: mediaFiles,
      );

      if (mounted) {
        setState(() => _isPosting = false);
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPosting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create post: ${e.toString().replaceAll('DioException', '').replaceAll('[unknown]:', '').trim()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _selectedImagePaths.add(image.path);
        });
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  Future<void> _pickVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 60),
      );
      if (video != null) {
        setState(() {
          _selectedImagePaths.add(video.path);
        });
      }
    } catch (e) {
      debugPrint("Error picking video: $e");
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImagePaths.removeAt(index);
    });
  }

  void _showSuccessDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Success',
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: animation,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE1F5E1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, color: Color(0xFF4CAF50), size: 60),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Post Shared Successfully!',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your experience has been shared with the community.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    minimumSize: const Size(200, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    elevation: 0,
                  ),
                  child: const Text('Back to Home', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMediaPreview(String path, int index) {
    final isVideo = _isVideoFile(path);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: isVideo
                  ? _buildVideoThumbnail(path)
                  : _buildImagePreview(path),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: GestureDetector(
              onTap: () => _removeImage(index),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoThumbnail(String path) {
    final extension = path.split('.').last.toUpperCase();
    return Container(
      width: double.infinity,
      height: 220,
      color: const Color(0xFF1A1A1A),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.videocam_rounded, color: Colors.white10, size: 80),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.8), width: 2.5),
            ),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
          ),
          Positioned(
            bottom: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam, color: Colors.white, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    extension,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(String path) {
    if (path.startsWith('assets/')) {
      return Image.asset(path, width: double.infinity, height: 220, fit: BoxFit.cover);
    }
    if (kIsWeb) {
      return Image.network(path, width: double.infinity, height: 220, fit: BoxFit.cover);
    }
    return Image.file(
      File(path),
      width: double.infinity,
      height: 220,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        width: double.infinity,
        height: 220,
        color: Colors.grey.shade200,
        child: const Center(
          child: Icon(Icons.broken_image, color: Colors.grey, size: 40),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Create Post',
          style: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: TextButton(
              onPressed: (_controller.text.trim().isEmpty && _selectedImagePaths.isEmpty) || _isPosting ? null : _handlePost,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                disabledBackgroundColor: AppColors.primaryBlue.withOpacity(0.5),
              ),
              child: _isPosting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Post', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2), width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 26,
                          backgroundImage: _userAvatarUrl != null
                              ? CachedNetworkImageProvider(_userAvatarUrl!)
                              : const AssetImage('assets/images/logo.png') as ImageProvider,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _userName.isNotEmpty ? _userName : 'Loading...',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F8F9),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: const Color(0xFFE8ECF4)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.public, size: 14, color: Color(0xFF757575)),
                                SizedBox(width: 6),
                                Text(
                                  'Public',
                                  style: TextStyle(color: Color(0xFF757575), fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFF757575)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (widget.isOrphanage) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _subjectController,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        hintText: 'Subject (e.g. New Event, Celebration)',
                        hintStyle: TextStyle(color: Color(0xFFBDBDBD)),
                        border: InputBorder.none,
                      ),
                    ),
                    const Divider(),
                  ],
                  TextField(
                    controller: _controller,
                    maxLines: null,
                    style: const TextStyle(fontSize: 19, height: 1.5, color: Colors.black87),
                    onChanged: (val) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Share your experience or idea...',
                      hintStyle: TextStyle(color: Color(0xFFBDBDBD), fontSize: 19),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 20, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _locationController,
                          decoration: const InputDecoration(
                            hintText: 'Add a location (Optional)',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  if (widget.isOrphanage) ...[
                    const Divider(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.volunteer_activism, color: AppColors.primaryBlue),
                            SizedBox(width: 8),
                            Text('Fundraising Post', style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Switch(
                          value: _isFundraising,
                          activeColor: AppColors.primaryBlue,
                          onChanged: (val) => setState(() => _isFundraising = val),
                        ),
                      ],
                    ),
                    if (_isFundraising) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F8F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE8ECF4)),
                        ),
                        child: Row(
                          children: [
                            const Text('\$', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _targetAmountController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  hintText: 'Target Amount',
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            const Text('USD', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ],
                  if (_selectedImagePaths.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    ..._selectedImagePaths.asMap().entries.map((entry) {
                      return _buildMediaPreview(entry.value, entry.key);
                    }),
                  ],
                ],
              ),
            ),
          ),
          _buildActionPanel(),
        ],
      ),
    );
  }

  Widget _buildActionPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE8ECF4),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(
              children: [
                const Text(
                  'Add to your post',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                ),
                const Spacer(),
                _buildCircularAction('assets/images/image.png', Colors.blue, onTap: () => _pickImage(ImageSource.gallery)),
                const SizedBox(width: 12),
                _buildCircularAction('assets/images/video.png', Colors.red, onTap: _pickVideo),
                const SizedBox(width: 12),
                _buildCircularAction('assets/images/location.png', Colors.green, onTap: () {}),
                const SizedBox(width: 12),
                _buildCircularAction('assets/images/more.png', Colors.grey, onTap: () {}),
              ],
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
        ],
      ),
    );
  }

  Widget _buildCircularAction(String assetPath, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Image.asset(assetPath, color: color, width: 24, height: 24),
      ),
    );
  }
}

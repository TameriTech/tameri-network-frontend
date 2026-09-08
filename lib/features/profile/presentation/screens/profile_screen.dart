import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../home/presentation/widgets/post_card.dart';
import '../widgets/bottom_sheets/profile_more_options_sheet.dart';
import '../../../home/presentation/widgets/bottom_sheets/post_options_bottom_sheet.dart';
import '../widgets/bottom_sheets/switch_account_sheet.dart';
import '../../../donation/presentation/widgets/donation_type_bottom_sheet.dart';
import '../../../messages/presentation/screens/messages_screen.dart';
import '../../../messages/presentation/screens/chat_screen.dart';
import '../../../../core/widgets/universal_app_bar_actions.dart';
import 'edit_profile_screen.dart';
import 'orphanage_verification_screen.dart';
import '../../data/repositories/profile_api.dart';
import '../../data/models/profile_models.dart';
import '../../../../shared/widgets/loading/loading_overlay.dart';
import '../../../../core/utils/error_parser.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/services/post_service.dart';
import 'dart:async';
import '../../../../core/services/websocket_service.dart';

class ProfileScreen extends StatefulWidget {
  final bool isOwner;
  final bool isOrphanage;
  final String? profileId;

  const ProfileScreen({
    super.key,
    this.isOwner = true,
    this.isOrphanage = false,
    this.profileId,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedTabIndex = 0;
  late bool _isOwner;
  late bool _isOrphanage;
  bool _isLoading = true;
  bool _isLoadingPosts = false;
  ProfileResponse? _profile;
  final ProfileApi _profileApi = ProfileApi();
  final PostService _postService = PostService();
  List<Map<String, dynamic>> _posts = [];
  String? _currentUserId;

  final ScrollController _scrollController = ScrollController();
  int _currentPage = 0;
  static const int _pageSize = 20;
  bool _isLoadingMore = false;
  bool _hasMorePosts = true;
  StreamSubscription? _verificationSub;
  StreamSubscription? _postSub;

  @override
  void initState() {
    super.initState();
    _isOwner = widget.isOwner;
    _isOrphanage = widget.isOrphanage;
    _loadProfile();
    _scrollController.addListener(_onScroll);
    
    _verificationSub = WebSocketService().verificationStream.listen((event) {
      if (mounted) {
        if (event['type'] == 'verification_status' && _isOwner) {
          _loadProfile();
        }
      }
    });

    _postSub = WebSocketService().postStream.listen((event) {
      if (mounted) {
        final postId = event['post_id'];
        final type = event['type'];
        if (postId != null) {
          final index = _posts.indexWhere((p) => p['id'].toString() == postId.toString());
          if (index != -1) {
            setState(() {
              if (type == 'post_liked' && event['likes_count'] != null) {
                _posts[index]['likes_count'] = event['likes_count'];
              } else if (type == 'post_commented' && event['comments_count'] != null) {
                _posts[index]['comments_count'] = event['comments_count'];
              }
            });
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _verificationSub?.cancel();
    _postSub?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMorePosts && _selectedTabIndex == 0) {
        _loadMorePosts();
      }
    }
  }

  Future<void> _loadProfile() async {
    try {
      _currentUserId = await SecureStorage.getProfileId();
      
      final profile = widget.profileId != null && widget.profileId != _currentUserId
          ? await _profileApi.getProfileById(widget.profileId!)
          : await _profileApi.getMyProfile();
          
      if (mounted) {
        setState(() {
          _profile = profile;
          _isOrphanage = profile.profileType == 'orphanage';
          _isLoading = false;
        });

        if (widget.isOwner || (widget.profileId == null) || (widget.profileId == _currentUserId)) {
          final name = profile.profileType == 'orphanage' 
              ? (profile.orphanageName ?? '${profile.firstName} ${profile.lastName}')
              : '${profile.firstName} ${profile.lastName}';
          final avatarUrl = profile.fullAvatarUrl ?? '';
          SecureStorage.updateAccountProfile(profile.id, name, avatarUrl);
        }
        
        _loadPosts();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(parseError(e))),
            ]),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }



  String get _currentFilterType {
    switch (_selectedTabIndex) {
      case 0: return 'posts';
      case 1: return 'likes';
      case 2: return 'saved';
      case 3: return 'reposts';
      default: return 'posts';
    }
  }

  void _onTabChanged(int index) {
    if (_selectedTabIndex == index) return;
    setState(() {
      _selectedTabIndex = index;
      _posts = [];
      _isLoadingPosts = true;
    });
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    if (_profile == null) return;
    if (_posts.isEmpty) setState(() => _isLoadingPosts = true);
    try {
      final posts = await _postService.getPostsByProfile(_profile!.id, skip: 0, limit: _pageSize, filterType: _currentFilterType);
      if (mounted) {
        setState(() {
          _posts = posts;
          _currentPage = 0;
          _hasMorePosts = posts.length >= _pageSize;
          _isLoadingPosts = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingPosts = false);
        // Silently fail or show simple error since profile already loaded
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoadingMore || !_hasMorePosts || _profile == null) return;
    setState(() => _isLoadingMore = true);
    try {
      final nextSkip = (_currentPage + 1) * _pageSize;
      final posts = await _postService.getPostsByProfile(_profile!.id, skip: nextSkip, limit: _pageSize, filterType: _currentFilterType);
      if (mounted) {
        setState(() {
          _posts.addAll(posts);
          _currentPage++;
          _isLoadingMore = false;
          _hasMorePosts = posts.length >= _pageSize;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _toggleFollow() async {
    if (_profile == null) return;
    
    final bool isCurrentlyFollowing = _profile!.isFollowing;
    
    // Optimistic Update
    setState(() {
      _profile!.isFollowing = !isCurrentlyFollowing;
      if (!isCurrentlyFollowing) {
        _profile!.followersCount += 1;
      } else {
        _profile!.followersCount -= 1;
      }
    });

    try {
      if (isCurrentlyFollowing) {
        await ProfileApi().unfollowProfile(_profile!.id);
      } else {
        await ProfileApi().followProfile(_profile!.id);
      }
    } catch (e) {
      // Revert on error
      if (mounted) {
        setState(() {
          _profile!.isFollowing = isCurrentlyFollowing;
          if (isCurrentlyFollowing) {
            _profile!.followersCount += 1;
          } else {
            _profile!.followersCount -= 1;
          }
        });
        _showSnackBar('Failed to follow/unfollow. Please try again.', Colors.red.shade700);
      }
    }
  }

  Future<void> _handleLike(String postId, int index) async {
    if (_currentUserId == null) return;
    
    final post = _posts[index];
    final isLiked = post['is_liked'] == true;
    final currentLikes = post['likes_count'] ?? 0;

    setState(() {
      _posts[index] = {
        ...post,
        'is_liked': !isLiked,
        'likes_count': isLiked ? currentLikes - 1 : currentLikes + 1,
      };
    });

    try {
      if (isLiked) {
        await _postService.unlikeItem(postId, _currentUserId!);
      } else {
        await _postService.likeItem(postId, _currentUserId!);
      }
    } catch (e) {
      if (mounted) setState(() => _posts[index] = post); // Revert on failure
    }
  }

  Future<void> _handleRepost(String postId, int index) async {
    if (_currentUserId == null) return;
    
    final post = _posts[index];
    final wasReposted = post['is_reposted'] == true;

    setState(() {
      _posts[index] = {
        ...post,
        'is_reposted': !wasReposted,
        'reposts_count': (post['reposts_count'] ?? 0) + (wasReposted ? -1 : 1),
      };
    });

    try {
      if (wasReposted) {
        await _postService.deleteRepost(postId, _currentUserId!);
      } else {
        await _postService.repost(postId, _currentUserId!);
      }
    } catch (e) {
      if (mounted) setState(() => _posts[index] = post); // Revert on failure
    }
  }

  Future<void> _handleShare(String postId, int index) async {
    try {
      final post = _posts[index];
      final subject = post['subject'] ?? 'a post';
      final authorName = post['author_profile']?['name'] ?? 'someone';
      
      // Open native share sheet
      await Share.share('Check out $subject by $authorName on Tameri Network!\nhttps://tameri.network/posts/$postId');

      // Update backend and UI
      await _postService.sharePost(postId);
      if (mounted) {
        setState(() {
          _posts[index] = {
            ...post,
            'shares_count': (post['shares_count'] ?? 0) + 1,
          };
        });
      }
    } catch (e) {
      debugPrint('Error sharing: $e');
    }
  }

  Future<void> _handleSave(String postId, int index) async {
    if (_currentUserId == null) return;
    
    final post = _posts[index];
    final isSaved = post['is_saved'] == true;

    setState(() {
      _posts[index] = {
        ...post,
        'is_saved': !isSaved,
      };
    });

    try {
      if (isSaved) {
        await _postService.unsavePost(postId, _currentUserId!);
      } else {
        await _postService.savePost(postId, _currentUserId!);
      }
    } catch (e) {
      if (mounted) setState(() => _posts[index] = post); // Revert on failure
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }

  Widget _buildPostFromData(Map<String, dynamic> postData, int index) {
    final authorProfile = postData['author_profile'] as Map<String, dynamic>?;
    final authorName = authorProfile?['name'] ?? 'Unknown User';
    final authorAvatar = authorProfile?['avatar_url'] as String?;
    final profileType = authorProfile?['profile_type'] ?? 'visitor';
    final isOrphanagePost = postData['post_type'] == 'orphanage' || profileType == 'orphanage';
    final verificationStatus = authorProfile?['verification_status'];

    final repostedByProfile = postData['reposted_by_profile'] as Map<String, dynamic>?;
    final repostedByName = repostedByProfile != null 
        ? (repostedByProfile['id'] == _currentUserId ? 'You' : repostedByProfile['name']) 
        : null;

    final mediaUrls = (postData['media_object_names'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList() ?? [];

    final createdAt = DateTime.tryParse(postData['created_at'] ?? '');
    final timeAgo = createdAt != null ? _formatTimeAgo(createdAt) : '';

    final postId = postData['id']?.toString() ?? '';

    return PostCard(
      postId: postId,
      authorName: authorName,
      authorAvatarUrl: authorAvatar,
      timeAgo: timeAgo,
      subject: postData['subject'],
      content: postData['content'] ?? '',
      images: mediaUrls,
      location: postData['location'] ?? '',
      isOrphanage: isOrphanagePost,
      isVerified: verificationStatus == 'approved' || verificationStatus == 'verified' || authorProfile?['is_verified'] == true,
      isNetworkImage: true,
      likesCount: postData['likes_count'] ?? 0,
      commentsCount: postData['comments_count'] ?? 0,
      repostsCount: postData['reposts_count'] ?? 0,
      sharesCount: postData['shares_count'] ?? 0,
      isLiked: postData['is_liked'] == true,
      isReposted: postData['is_reposted'] == true,
      isSaved: postData['is_saved'] == true,
      repostedBy: repostedByName,
      isFundraisingPost: postData['is_fundraising_post'] == true,
      targetAmount: (postData['target_amount'] as num?)?.toDouble(),
      collectedAmount: (postData['collected_amount'] as num?)?.toDouble() ?? 0.0,
      currency: postData['currency'],
      onProfileTap: null, // Already on profile
      onMoreTap: () => _showMoreOptions(context),
      onDonationTap: (isOrphanagePost && !widget.isOwner)
          ? () {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                builder: (context) => DonationTypeBottomSheet(
                  orphanageName: authorName,
                  orphanageImage: authorAvatar ?? '',
                  receiverProfileId: postData['profile_id']?.toString() ?? '',
                  postId: postId,
                ),
              );
            }
          : null,
      onLikeTap: () => _handleLike(postId, index),
      onRepostTap: () => _handleRepost(postId, index),
      onShareTap: () => _handleShare(postId, index),
      onSaveTap: () => _handleSave(postId, index),
      currentProfileId: _currentUserId,
    );
  }

  void _switchToAccount(bool isOrphanage) {
    setState(() {
      _isOrphanage = isOrphanage;
      _isOwner = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      body: _isLoading
          ? const Center(
              child: TameriLoadingOverlay(
                message: 'Loading your profile...',
                icon: Icons.account_circle_rounded,
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadProfile,
              color: AppColors.primaryBlue,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildProfileInfo(),
                const SizedBox(height: 16),
                _buildStatsRow(),
                const SizedBox(height: 16),
                _buildCompletionStatus(),
                const SizedBox(height: 16),
                _buildActionButtons(context),
                const SizedBox(height: 24),
                _buildTabs(),
                const SizedBox(height: 16),
              ],
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (_isLoadingPosts) {
                  if (index == 0) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator(color: AppColors.primaryBlue)),
                    );
                  }
                  return const SizedBox.shrink();
                }

                if (_posts.isEmpty) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          'No items here yet',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                }

                if (index == _posts.length && _hasMorePosts) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: _buildPostFromData(_posts[index], index),
                );
              },
              childCount: _isLoadingPosts || _posts.isEmpty 
                  ? 1 
                  : _posts.length + (_hasMorePosts ? 1 : 0),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
      ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      backgroundColor: Colors.white,
      pinned: true,
      elevation: 0,
      leading: const SizedBox.shrink(),
      leadingWidth: 0,
      title: Row(
        children: [
          const SizedBox(width: 16),
          Image.asset('assets/images/f.png', width: 24, height: 24),
          const SizedBox(width: 8),
          const Text(
            'Profile page',
            style: TextStyle(
              color: Colors.black,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      actions: const [
        UniversalAppBarActions(),
      ],
    );
  }



  void _showImageViewer(BuildContext context, ImageProvider imageProvider) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withOpacity(0.9),
        barrierDismissible: true,
        pageBuilder: (context, _, __) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            body: Center(
              child: InteractiveViewer(
                child: Image(image: imageProvider),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    final verificationStatus = _profile?.verificationStatus ?? 'none';
    if (_isOrphanage) {
      final coverProvider = _profile?.fullCoverUrl != null
          ? CachedNetworkImageProvider(_profile!.fullCoverUrl!)
          : const AssetImage('assets/images/orphanages.png') as ImageProvider;

      return Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          GestureDetector(
            onTap: () => _showImageViewer(context, coverProvider),
            child: Image(
              image: coverProvider,
              width: double.infinity,
              height: 140,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            bottom: -50,
            child: _buildProfileAvatar(
              _profile?.fullAvatarUrl,
              fallback: 'assets/images/logo.png',
              radius: 46,
            ),
          ),
          const SizedBox(height: 50, width: double.infinity),
        ],
      );
    } else {
      return Container(
        margin: const EdgeInsets.only(bottom: 30),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Floating Premium Cover
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlue.withOpacity(0.15),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: _profile?.fullCoverUrl != null
                    ? GestureDetector(
                        onTap: () => _showImageViewer(context, CachedNetworkImageProvider(_profile!.fullCoverUrl!)),
                        child: Image(
                          image: CachedNetworkImageProvider(_profile!.fullCoverUrl!),
                          fit: BoxFit.cover,
                        ),
                      )
                    : Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF3371FF), Color(0xFF8B5CF6)], // Premium blue-to-purple gradient
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
              ),
            ),
            
            // Overlapping Avatar
            Positioned(
              bottom: -28,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: _buildProfileAvatar(
                  _profile?.fullAvatarUrl,
                  fallback: 'assets/images/logo.png',
                  radius: 52,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildProfileAvatar(String? imageUrl, {
    required String fallback,
    required double radius,
  }) {
    final imageProvider = imageUrl != null ? CachedNetworkImageProvider(imageUrl) : AssetImage(fallback) as ImageProvider;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showImageViewer(context, imageProvider),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Stack(
          children: [
            CircleAvatar(
              radius: radius,
              backgroundImage: imageProvider,
            ),
            // Online indicator - only shown to signed-in viewers.
            if (_currentUserId != null)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
        ],
      ),
    ));
  }

  Widget _buildProfileInfo() {
    return Column(
      children: [
        SizedBox(height: _isOrphanage ? 50 : 0),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _profile?.displayName ?? 'Loading...',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (_isOrphanage) ...[
              const SizedBox(width: 6),
              if (_profile?.verificationStatus == 'approved')
                const Icon(Icons.verified_rounded, color: Colors.blue, size: 18)
              else if (_profile?.verificationStatus == 'pending')
                const Icon(Icons.pending_actions_rounded, color: Colors.orange, size: 18)
              else
                const Icon(Icons.info_outline_rounded, color: Colors.redAccent, size: 18),
            ],
          ],
        ),
        if (_profile?.motto != null && _profile!.motto!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            _formatMotto(_profile!.motto!),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryBlue,
              letterSpacing: 0.5,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/location.png', width: 14, height: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(_profile?.location ?? 'Location not set', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ],
    );
  }

  String _formatMotto(String motto) {
    // If user already typed bullets, just return it
    if (motto.contains('•')) return motto;
    
    // Otherwise, try to split by spaces and add bullets (max 3 words)
    final words = motto.trim().split(RegExp(r'\s+'));
    if (words.isEmpty) return '';
    
    return words.take(3).map((w) => '• $w').join('  ');
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}m';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}k';
    }
    return count.toString();
  }

  Widget _buildStatsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: _isOrphanage
          ? [
              _buildStatItem(_formatCount(_profile?.totalLikesReceived ?? 0), 'Likes'),
              _buildStatItem(_formatCount(_profile?.numberOfChildren ?? 0), 'Children'),
              _buildStatItem(_formatCount(_profile?.followersCount ?? 0), 'Visitors'),
            ]
          : [
              _buildStatItem(_formatCount(_profile?.followersCount ?? 0), 'Followers'),
              _buildStatItem(_formatCount(_profile?.postsCount ?? 0), 'Posts'),
              _buildStatItem(_formatCount(_profile?.donationsGivenCount ?? 0), 'Donations'),
            ],
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
      ],
    );
  }

  Color _completionColor(int pct) {
    if (pct < 50) return Colors.red;
    if (pct < 80) return Colors.orange;
    return Colors.green;
  }

  Widget _buildCompletionStatus() {
    if (!_isOwner) return const SizedBox.shrink();

    final int completionPercentage = _profile?.completionPercentage ?? 0;
    final String verificationStatus = _profile?.verificationStatus ?? 'none';
    final bool isVerified = verificationStatus == 'approved';
    final bool isPending = verificationStatus == 'pending';
    final bool isRejected = verificationStatus == 'rejected';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Completion bar — hidden at 100%
          if (completionPercentage < 100) ...[
            _buildCompletionBar(completionPercentage),
            const SizedBox(height: 16),
          ],

          // Verification banner — orphanages only, hidden when approved
          if (_isOrphanage && !isVerified) ...[
            _buildVerificationBanner(
              status: verificationStatus,
              pct: completionPercentage,
              isPending: isPending,
              isRejected: isRejected,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompletionBar(int pct) {
    final color = _completionColor(pct);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Profile Completion',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                '$pct%',
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: pct / 100,
            backgroundColor: color.withOpacity(0.12),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            borderRadius: BorderRadius.circular(8),
            minHeight: 8,
          ),
          const SizedBox(height: 12),
          Text(
            pct < 50
                ? 'Fill in your profile details to get started.'
                : 'Keep going! Add more info to reach 100%.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationBanner({
    required String status,
    required int pct,
    required bool isPending,
    required bool isRejected,
  }) {
    final bool isNotComplete = pct < 100;
    
    final Color bannerColor = isNotComplete 
        ? Colors.red 
        : isPending
            ? Colors.orange
            : Colors.red;
        
    final IconData bannerIcon = isNotComplete
        ? Icons.warning_amber_rounded
        : isPending
            ? Icons.pending_actions_rounded
            : isRejected
                ? Icons.error_outline_rounded
                : Icons.warning_amber_rounded;
            
    final String title = isNotComplete
        ? 'Incomplete Profile'
        : isPending
            ? 'Verification Pending'
            : isRejected
                ? 'Verification Rejected'
                : 'Documents Required';
                
    final String subtitle = isNotComplete
        ? 'Finish your profile before you can submit your verification documents.'
        : isPending
            ? 'Your documents are under review by our team.'
            : isRejected
                ? 'Your submission was not approved. Tap to resubmit.'
                : 'Submit your NGO documents to verify your orphanage.';

    return GestureDetector(
      onTap: () {
        if (pct < 100) {
          _showSnackBar(
            'Complete your profile to 100% before submitting documents.',
            Colors.orange,
          );
        } else if (isPending) {
          _showSnackBar(
            'Your documents are under review. Please wait for a response.',
            Colors.orange,
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrphanageVerificationScreen()),
          ).then((result) {
            if (result == true && mounted) _loadProfile();
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bannerColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bannerColor.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bannerColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(bannerIcon, color: bannerColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.bold, color: bannerColor, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: bannerColor.withOpacity(0.85)),
                  ),
                ],
              ),
            ),
            if (!isPending)
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: bannerColor),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(Icons.info_outline, color: Colors.white),
          SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          if (_isOwner) ...[
            // Owner view
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _profile == null ? null : () async {
                      final updated = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (context) => EditProfileScreen(profile: _profile!)),
                      );
                      if (updated == true && mounted) {
                        _loadProfile(); // Reload profile after edit
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.edit, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        const Text(
                          'Edit profile',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => _showMoreOptions(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: Color(0xFFE8ECF4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  child: Image.asset('assets/images/more.png', width: 24, height: 24, color: const Color(0xFF757575)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _showSwitchAccount(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                side: const BorderSide(color: AppColors.primaryBlue),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swap_horiz, color: AppColors.primaryBlue, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Switch account',
                    style: TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Visitor view
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (_isOrphanage) {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent,
                          isScrollControlled: true,
                          builder: (context) => DonationTypeBottomSheet(
                            orphanageName: _profile?.name ?? 'Orphanage',
                            orphanageImage: _profile?.avatarUrl ?? '',
                            receiverProfileId: widget.profileId ?? '',
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ChatScreen(
                            otherProfileId: widget.profileId ?? '',
                            otherProfileName: _profile?.displayName ?? 'User',
                          )),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isOrphanage ? Icons.favorite : Icons.message,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isOrphanage ? 'Donate' : 'Message',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => _showMoreOptions(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: Color(0xFFE8ECF4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  child: Image.asset('assets/images/more.png', width: 24, height: 24, color: const Color(0xFF757575)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProfileMoreOptionsSheet(isOwner: _isOwner),
    );
  }

  void _showSwitchAccount(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const SwitchAccountSheet(),
    );
  }

  Widget _buildTabs() {
    final tabs = ['Posts', 'Likes', 'Saved', 'Repost'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(tabs.length, (index) {
          final isSelected = _selectedTabIndex == index;
          return GestureDetector(
            onTap: () => _onTabChanged(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryBlue : AppColors.primaryBlue.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                tabs[index],
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.primaryBlue.withOpacity(0.5),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

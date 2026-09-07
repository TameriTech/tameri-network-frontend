import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/post_service.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/home_bottom_nav_bar.dart';
import '../widgets/post_card.dart';
import '../../../search/presentation/screens/search_map_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../widgets/bottom_sheets/post_options_bottom_sheet.dart';
import '../../../donation/presentation/screens/wallet_screen.dart';
import '../../../donation/presentation/widgets/donation_type_bottom_sheet.dart';
import '../../../messages/presentation/screens/messages_screen.dart';
import '../../../post/presentation/screens/create_post_screen.dart';
import '../../../../core/services/websocket_service.dart';
import '../../../../core/services/push_notification_service.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';

class HomeScreen extends StatefulWidget {
  final int initialIndex;
  const HomeScreen({super.key, this.initialIndex = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _currentIndex;
  final PostService _postService = PostService();
  final ScrollController _scrollController = ScrollController();
  late final StreamSubscription<Map<String, dynamic>> _notificationSub;
  late final StreamSubscription<Map<String, dynamic>> _postSub;

  // Feed state
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMorePosts = true;
  int _currentPage = 0;
  static const int _pageSize = 20;
  int _profileKey = 0;

  // Current user info
  String? _currentProfileId;
  String _currentUserName = '';
  String? _currentUserAvatarUrl;
  bool _isOrphanage = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _loadUserProfile();
    _loadFeed();
    _scrollController.addListener(_onScroll);
    
    // Connect to WebSocket
    WebSocketService().connect();
    
    // Initialize FCM Push Notifications
    PushNotificationService().initialize();
    
    // Listen to notifications
    _notificationSub = WebSocketService().notificationStream.listen((event) {
      if (mounted) {
        _showNotificationBanner(event);
      }
    });
    // Listen to post updates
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

  void _showNotificationBanner(Map<String, dynamic> event) {
    // Play default notification sound
    try {
      SystemSound.play(SystemSoundType.click);
    } catch (e) {
      debugPrint('Error playing sound: $e');
    }

    String title = "New Notification";
    
    if (event['type'] == 'post_liked') {
      title = "Someone liked your post!";
    } else if (event['type'] == 'comment_added') {
      title = "Someone commented on your post!";
    } else if (event['type'] == 'post_reposted') {
      title = "Someone reposted your post!";
    } else if (event['type'] == 'NOTIFICATION_NEW') {
      title = "You have a new notification!";
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(title),
        backgroundColor: AppColors.primaryBlue,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(top: 50, left: 16, right: 16),
        dismissDirection: DismissDirection.up,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _notificationSub.cancel();
    _postSub.cancel();
    WebSocketService().disconnect();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMorePosts) {
        _loadMorePosts();
      }
    }
  }

  Future<void> _loadUserProfile() async {
    try {
      _currentProfileId = await SecureStorage.getProfileId();
      final response = await ApiClient().dio.get(ApiConstants.getProfileMe);
      if (mounted) {
        setState(() {
          _currentUserName = response.data['name'] ?? 'User';
          _isOrphanage = response.data['profile_type'] == 'orphanage';
          final avatarUrl = response.data['avatar_url'];
          if (avatarUrl != null && avatarUrl.toString().isNotEmpty) {
            _currentUserAvatarUrl = avatarUrl.toString().startsWith('http')
                ? avatarUrl
                : '${ApiConstants.mediaBaseUrl}/$avatarUrl';
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading user profile: $e');
    }
  }

  Future<void> _loadFeed() async {
    if (!mounted) return;
    if (_posts.isEmpty) setState(() => _isLoading = true);
    try {
      final posts = await _postService.getFeed(skip: 0, limit: _pageSize);
      if (mounted) {
        setState(() {
          _posts = posts;
          _currentPage = 0;
          _isLoading = false;
          _hasMorePosts = posts.length >= _pageSize;
        });
      }
    } catch (e) {
      debugPrint('Error loading feed: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoadingMore || !_hasMorePosts) return;
    setState(() => _isLoadingMore = true);
    try {
      final nextSkip = (_currentPage + 1) * _pageSize;
      final posts = await _postService.getFeed(skip: nextSkip, limit: _pageSize);
      if (mounted) {
        setState(() {
          _posts.addAll(posts);
          _currentPage++;
          _isLoadingMore = false;
          _hasMorePosts = posts.length >= _pageSize;
        });
      }
    } catch (e) {
      debugPrint('Error loading more posts: $e');
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _handleLike(String postId, int index) async {
    if (_currentProfileId == null) return;
    final post = _posts[index];
    final wasLiked = post['is_liked'] == true;

    // Optimistic update
    setState(() {
      _posts[index] = {
        ...post,
        'is_liked': !wasLiked,
        'likes_count': (post['likes_count'] ?? 0) + (wasLiked ? -1 : 1),
      };
    });

    try {
      if (wasLiked) {
        await _postService.unlikeItem(postId, _currentProfileId!);
      } else {
        await _postService.likeItem(postId, _currentProfileId!);
      }
    } catch (e) {
      // Revert on failure
      if (mounted) {
        setState(() {
          _posts[index] = post;
        });
      }
    }
  }

  Future<void> _handleRepost(String postId, int index) async {
    if (_currentProfileId == null) return;
    final post = _posts[index];
    final wasReposted = post['is_reposted'] == true;

    // Optimistic update
    setState(() {
      _posts[index] = {
        ...post,
        'is_reposted': !wasReposted,
        'reposts_count': (post['reposts_count'] ?? 0) + (wasReposted ? -1 : 1),
      };
    });

    try {
      if (wasReposted) {
        await _postService.deleteRepost(postId, _currentProfileId!);
      } else {
        await _postService.repost(postId, _currentProfileId!);
      }
    } catch (e) {
      // Revert on failure
      if (mounted) {
        setState(() {
          _posts[index] = post;
        });
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F9),
      appBar: _currentIndex == 0 ? const HomeAppBar() : null,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildFeedBody(),
          const SearchMapScreen(),
          const MessagesScreen(), // Just a placeholder for index 2, never shown
          const WalletScreen(),
          ProfileScreen(key: ValueKey('profile_tab_$_profileKey'), isOrphanage: _isOrphanage, isOwner: true),
        ],
      ),
      bottomNavigationBar: HomeBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 2) {
            _navigateToCreatePost();
          } else {
            if (_currentIndex != 0 && index == 0) {
              _loadUserProfile();
              _loadFeed();
            }
            setState(() => _currentIndex = index);
          }
        },
      ),
    );
  }

  void _navigateToCreatePost() async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) => CreatePostScreen(isOrphanage: _isOrphanage),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
    // Refresh feed after creating a post
    _loadFeed();
    setState(() => _profileKey++);
  }

  Widget _buildFeedBody() {
    return RefreshIndicator(
      onRefresh: _loadFeed,
      color: AppColors.primaryBlue,
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
          : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _posts.length + 3, // hero + create card + posts + loading indicator
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 12),
                    child: _buildHeroImage(),
                  );
                }
                if (index == 1) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildCreatePostCard(),
                  );
                }
                
                final postIndex = index - 2;
                
                if (postIndex < _posts.length) {
                  return _buildPostFromData(_posts[postIndex], postIndex);
                }
                
                // Loading indicator at the bottom
                if (_hasMorePosts) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                        ),
                      ),
                    ),
                  );
                }
                
                if (_posts.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.article_outlined, size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text(
                            'No posts yet',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade500),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Be the first to share something!',
                            style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                
                return const SizedBox(height: 32);
              },
            ),
    );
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
        ? (repostedByProfile['id'] == _currentProfileId ? 'You' : repostedByProfile['name']) 
        : null;

    // Parse media URLs
    final mediaUrls = (postData['media_object_names'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList() ?? [];

    // Parse date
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
      onProfileTap: () {
        final authorId = authorProfile?['id']?.toString();
        if (authorId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProfileScreen(
                isOwner: authorId == _currentProfileId,
                isOrphanage: isOrphanagePost,
                profileId: authorId,
              ),
            ),
          );
        }
      },
      onMoreTap: () => _showMoreOptions(context, postData['profile_id']?.toString() == _currentProfileId),
      onDonationTap: isOrphanagePost
          ? () => _showDonationType(context, authorName, authorAvatar ?? '', authorProfile?['id']?.toString() ?? '', postId)
          : null,
      onLikeTap: () => _handleLike(postId, index),
      onRepostTap: () => _handleRepost(postId, index),
      onShareTap: () => _handleShare(postId, index),
      onSaveTap: () => _handleSave(postId, index),
      currentProfileId: _currentProfileId,
    );
  }

  Future<void> _handleSave(String postId, int index) async {
    if (_currentProfileId == null) return;
    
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
        await _postService.unsavePost(postId, _currentProfileId!);
      } else {
        await _postService.savePost(postId, _currentProfileId!);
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

    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year}';
  }

  void _showMoreOptions(BuildContext context, bool isOwner) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PostOptionsBottomSheet(isOwner: isOwner),
    );
  }

  void _showDonationType(BuildContext context, String orphanageName, String orphanageImage, String receiverProfileId, String postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DonationTypeBottomSheet(
        orphanageName: orphanageName,
        orphanageImage: orphanageImage,
        receiverProfileId: receiverProfileId,
        postId: postId,
      ),
    );
  }

  Widget _buildHeroImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Image.asset(
            'assets/images/orphanages.png',
            height: 160,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: index == 3 ? 16 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: index == 3 ? AppColors.accentOrange : Colors.white.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(4),
                ),
              )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreatePostCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _navigateToCreatePost(),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: _currentUserAvatarUrl != null
                      ? CachedNetworkImageProvider(_currentUserAvatarUrl!)
                      : const AssetImage('assets/images/logo.png') as ImageProvider,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F8F9),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFE8ECF4)),
                    ),
                    child: const Text(
                      'Share your experience or idea',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildCreatePostAction(
                'assets/images/image.png',
                'Photo',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CreatePostScreen(initialAction: 'photo', isOrphanage: _isOrphanage)),
                  ).then((_) => _loadFeed());
                },
              ),
              _buildCreatePostAction(
                'assets/images/video.png',
                'Video',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CreatePostScreen(initialAction: 'video', isOrphanage: _isOrphanage)),
                  ).then((_) => _loadFeed());
                },
              ),
              _buildCreatePostAction(
                'assets/images/camera.png',
                'Camera',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CreatePostScreen(initialAction: 'camera', isOrphanage: _isOrphanage)),
                  ).then((_) => _loadFeed());
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCreatePostAction(String iconAsset, String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Image.asset(iconAsset, width: 20, height: 20, color: const Color(0xFF757575)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Color(0xFF333333), fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

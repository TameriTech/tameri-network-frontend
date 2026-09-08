import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'video_player_widget.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import 'bottom_sheets/comments_bottom_sheet.dart';
import 'bottom_sheets/repost_bottom_sheet.dart';
import 'bottom_sheets/share_bottom_sheet.dart';
import 'bottom_sheets/likes_bottom_sheet.dart';
import 'bottom_sheets/reposts_list_bottom_sheet.dart';

class PostCard extends StatefulWidget {
  final String postId;
  final String authorName;
  final String? authorAvatarUrl;
  final String timeAgo;
  final String content;
  final String? subject;
  final List<String> images;
  final String location;
  final bool isOrphanage;
  final bool isVerified;
  final bool isNetworkImage;
  
  // Interactions
  final int likesCount;
  final int commentsCount;
  final int repostsCount;
  final int sharesCount;
  final bool isLiked;
  final bool isReposted;
  final bool isSaved;
  
  // Fundraising
  final bool isFundraisingPost;
  final double? targetAmount;
  final double collectedAmount;
  final String? currency;

  // Current user
  final String? currentProfileId;

  // Callbacks
  final VoidCallback? onProfileTap;
  final VoidCallback? onMoreTap;
  final VoidCallback? onDonationTap;
  final VoidCallback? onLikeTap;
  final VoidCallback? onShareTap;
  final VoidCallback? onRepostTap;
  final VoidCallback? onSaveTap;
  
  // Repost info
  final String? repostedBy;

  const PostCard({
    super.key,
    required this.postId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.timeAgo,
    required this.content,
    this.subject,
    required this.images,
    this.location = '',
    this.isOrphanage = false,
    this.isVerified = false,
    this.isNetworkImage = true,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.repostsCount = 0,
    this.sharesCount = 0,
    this.isLiked = false,
    this.isReposted = false,
    this.isSaved = false,
    this.isFundraisingPost = false,
    this.targetAmount,
    this.collectedAmount = 0.0,
    this.currency,
    this.currentProfileId,
    this.onProfileTap,
    this.onMoreTap,
    this.onDonationTap,
    this.onLikeTap,
    this.onShareTap,
    this.onRepostTap,
    this.onSaveTap,
    this.repostedBy,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _isExpanded = false;
  late bool _isLiked;
  late int _likesCount;
  late bool _isReposted;
  late int _repostsCount;
  late bool _isSaved;
  late int _sharesCount;
  late int _commentsCount;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.isLiked;
    _isSaved = widget.isSaved;
    _likesCount = widget.likesCount;
    _isReposted = widget.isReposted;
    _repostsCount = widget.repostsCount;
    _sharesCount = widget.sharesCount;
    _commentsCount = widget.commentsCount;
  }

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.postId != widget.postId ||
        oldWidget.isLiked != widget.isLiked ||
        oldWidget.likesCount != widget.likesCount ||
        oldWidget.isReposted != widget.isReposted ||
        oldWidget.repostsCount != widget.repostsCount ||
        oldWidget.sharesCount != widget.sharesCount ||
        oldWidget.commentsCount != widget.commentsCount) {
      _isLiked = widget.isLiked;
      _likesCount = widget.likesCount;
      _isReposted = widget.isReposted;
      _repostsCount = widget.repostsCount;
      _sharesCount = widget.sharesCount;
      _commentsCount = widget.commentsCount;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.repostedBy != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0, left: 16, right: 16),
              child: Row(
                children: [
                  const Icon(Icons.repeat_rounded, size: 14, color: Color(0xFF757575)),
                  const SizedBox(width: 6),
                  Text(
                    '${widget.repostedBy} reposted',
                    style: const TextStyle(color: Color(0xFF757575), fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildHeader(context),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildContent(),
          ),
          const SizedBox(height: 16),
          _buildImageGrid(),
          if (widget.isOrphanage || widget.isFundraisingPost) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildFooter(context),
            ),
          ],
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildCounters(),
          ),
          const Divider(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildActions(context),
          ),
        ],
      ),
    );
  }

  Widget _buildCounters() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _showLikes(context),
            child: _buildCounterText(_likesCount, 'Likes'),
          ),
        ),
        Expanded(child: _buildCounterText(_commentsCount, 'Comments')),
        Expanded(
          child: GestureDetector(
            onTap: () => _showReposts(context),
            child: _buildCounterText(_repostsCount, 'Reposts'),
          ),
        ),
        Expanded(child: _buildCounterText(_sharesCount, 'Shares')),
      ],
    );
  }

  Widget _buildCounterText(int count, String label) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$count $label',
          style: const TextStyle(
            color: Color(0xFFBDBDBD),
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: widget.onProfileTap,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: widget.authorAvatarUrl != null
                    ? (widget.isNetworkImage
                        ? CachedNetworkImage(
                            imageUrl: widget.authorAvatarUrl!,
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => Image.asset(
                              widget.isOrphanage ? 'assets/images/logo.png' : 'assets/images/profile.jpg',
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Image.asset(
                            widget.authorAvatarUrl!,
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                          ))
                    : Image.asset(
                        widget.isOrphanage ? 'assets/images/logo.png' : 'assets/images/profile.jpg',
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                      ),
              ),
              // Online indicator - only shown to signed-in viewers.
              if (widget.currentProfileId != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: widget.onProfileTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.authorName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.isVerified) ...[
                      const SizedBox(width: 4),
                      Image.asset('assets/images/tick-circle.png', width: 14, height: 14),
                    ],
                  ],
                ),
                Text(
                  '${widget.timeAgo}${widget.location.isNotEmpty ? ' • ${widget.location}' : ''}',
                  style: const TextStyle(color: Color(0xFF757575), fontSize: 11),
                ),
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: _handleSave,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Icon(
              _isSaved ? Icons.bookmark : Icons.bookmark_border,
              size: 24,
              color: _isSaved ? AppColors.primaryBlue : const Color(0xFF757575),
            ),
          ),
        ),
        GestureDetector(
          onTap: widget.onMoreTap,
          child: Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: Image.asset('assets/images/more.png', width: 20, height: 20, color: const Color(0xFF757575)),
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.isOrphanage && widget.subject != null && widget.subject!.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Subject: ${widget.subject}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Text(
          widget.content,
          maxLines: _isExpanded ? null : 4,
          overflow: _isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: const TextStyle(height: 1.4, color: Colors.black, fontSize: 13),
        ),
        if (widget.content.length > 150) ...[
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Text(
              _isExpanded ? 'Read less' : 'Read more',
              style: const TextStyle(
                color: AppColors.accentOrange,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ]
      ],
    );
  }

  void _openImageGallery(int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: PageView.builder(
            itemCount: widget.images.length,
            controller: PageController(initialPage: initialIndex),
            itemBuilder: (context, index) {
              return InteractiveViewer(
                child: Center(
                  child: widget.isNetworkImage
                    ? _buildMediaItem(widget.images[index], fit: BoxFit.contain, isThumbnail: false)
                    : _buildMediaItem(widget.images[index], fit: BoxFit.contain, isThumbnail: false),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildImageGrid() {
    if (widget.images.isEmpty) return const SizedBox.shrink();
    
    if (widget.images.length == 1) {
      return GestureDetector(
        onTap: () => _openImageGallery(0),
        child: ClipRRect(
          borderRadius: BorderRadius.zero,
          child: _buildMediaItem(widget.images[0], width: double.infinity, height: 180, fit: BoxFit.cover),
        ),
      );
    }

    if (widget.images.length == 2) {
      return Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _openImageGallery(0),
              child: ClipRRect(
                borderRadius: BorderRadius.zero,
                child: _buildMediaItem(widget.images[0], height: 180, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: GestureDetector(
              onTap: () => _openImageGallery(1),
              child: ClipRRect(
                borderRadius: BorderRadius.zero,
                child: _buildMediaItem(widget.images[1], height: 180, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: GestureDetector(
            onTap: () => _openImageGallery(0),
            child: ClipRRect(
              borderRadius: BorderRadius.zero,
              child: _buildMediaItem(widget.images[0], height: 180, fit: BoxFit.cover),
            ),
          ),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _openImageGallery(1),
                child: ClipRRect(
                  borderRadius: BorderRadius.zero,
                  child: _buildMediaItem(widget.images[1], height: 89, width: double.infinity, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () => _openImageGallery(2),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: _buildMediaItem(widget.images[2], height: 89, width: double.infinity, fit: BoxFit.cover),
                    ),
                    if (widget.images.length > 3)
                      Container(
                        height: 89,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: BorderRadius.zero,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '+${widget.images.length - 3}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMediaItem(String path, {double? width, double? height, BoxFit fit = BoxFit.cover, bool isThumbnail = true}) {
    final isVideo = path.toLowerCase().endsWith('.mp4') || 
                    path.toLowerCase().endsWith('.mov') || 
                    path.toLowerCase().endsWith('.avi') || 
                    path.toLowerCase().endsWith('.mkv') || 
                    path.toLowerCase().endsWith('.webm');
    
    if (isVideo) {
      if (isThumbnail) {
        return Container(
          width: width ?? double.infinity,
          height: height ?? 200,
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A1A),
          ),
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
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10),
                  ],
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
              ),
            ],
          ),
        );
      } else {
        return SizedBox(
          width: width ?? double.infinity,
          height: height ?? double.infinity,
          child: VideoPlayerWidget(videoUrl: path),
        );
      }
    }
    
    if (widget.isNetworkImage) {
      return CachedNetworkImage(
        imageUrl: path,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) => Container(
          width: width,
          height: height,
          color: Colors.grey.shade100,
        ),
        errorWidget: (context, url, error) => Container(
          width: width,
          height: height,
          color: Colors.grey.shade200,
          child: const Center(child: Icon(Icons.image_not_supported, color: Colors.grey)),
        ),
      );
    }
    
    return Image.asset(path, width: width, height: height, fit: fit);
  }

  Widget _buildFooter(BuildContext context) {
    if (widget.isFundraisingPost && widget.targetAmount != null) {
      final progress = widget.targetAmount! > 0 ? (widget.collectedAmount / widget.targetAmount!).clamp(0.0, 1.0) : 0.0;
      final curr = widget.currency ?? 'USD';
      
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: progress >= 1.0 
            ? const LinearGradient(colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)]) 
            : null,
          color: progress >= 1.0 ? null : const Color(0xFFF7F8F9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: progress >= 1.0 ? Colors.green.shade200 : const Color(0xFFE8ECF4)),
          boxShadow: progress >= 1.0 ? [
            BoxShadow(color: Colors.green.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 4))
          ] : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      progress >= 1.0 ? Icons.check_circle_rounded : Icons.volunteer_activism, 
                      color: progress >= 1.0 ? Colors.green.shade700 : AppColors.primaryBlue, 
                      size: 18
                    ),
                    const SizedBox(width: 8),
                    Text(
                      progress >= 1.0 ? 'Goal Reached! 🎉' : 'Fundraising Goal', 
                      style: TextStyle(
                        fontWeight: FontWeight.w800, 
                        fontSize: 14, 
                        color: progress >= 1.0 ? Colors.green.shade700 : AppColors.primaryBlue
                      )
                    ),
                  ],
                ),
                if (widget.onDonationTap != null && progress < 1.0)
                  ElevatedButton(
                    onPressed: widget.onDonationTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(80, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: const Text('Donate', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  )
                else
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w800, 
                      color: progress >= 1.0 ? Colors.green.shade700 : AppColors.primaryBlue, 
                      fontSize: 14
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: progress >= 1.0 ? Colors.green.shade100 : Colors.grey.shade200,
                color: progress >= 1.0 ? Colors.green : AppColors.primaryBlue,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Raised: ${widget.collectedAmount} $curr',
                  style: TextStyle(color: progress >= 1.0 ? Colors.green.shade800 : Colors.grey.shade700, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Goal: ${widget.targetAmount} $curr',
                  style: TextStyle(color: progress >= 1.0 ? Colors.green.shade800 : Colors.grey.shade700, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      );
    }
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Expanded(
          child: Text(
            'Doing something to change lives.',
            style: TextStyle(color: Color(0xFF757575), fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (widget.isOrphanage && widget.onDonationTap != null)
          GestureDetector(
            onTap: widget.onDonationTap,
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/star.png', width: 14, height: 14, color: Colors.white),
                  const SizedBox(width: 8),
                  const Text(
                    'Donation',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _handleComment(BuildContext context) {
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + kToolbarHeight,
        ),
        child: CommentsBottomSheet(
          postId: widget.postId,
          initialCommentsCount: _commentsCount,
          onCommentsUpdated: (newCount) {
            if (mounted) {
              setState(() {
                _commentsCount = newCount;
              });
            }
          },
        ),
      ),
    ).then((updatedCount) {
      if (updatedCount != null && mounted) {
        setState(() {
          _commentsCount = updatedCount;
        });
      }
    });
  }

  void _showLikes(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + kToolbarHeight,
        ),
        child: LikesBottomSheet(
          postId: widget.postId,
          isLikedByMe: _isLiked,
          currentProfileId: widget.currentProfileId,
        ),
      ),
    );
  }

  void _handleLike() {
    HapticFeedback.lightImpact();
    setState(() {
      if (_isLiked) {
        _isLiked = false;
        _likesCount = (_likesCount > 0) ? _likesCount - 1 : 0;
      } else {
        _isLiked = true;
        _likesCount += 1;
      }
    });
    
    if (widget.onLikeTap != null) {
      widget.onLikeTap!();
    }
  }

  void _handleSave() {
    HapticFeedback.lightImpact();
    setState(() {
      _isSaved = !_isSaved;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isSaved ? 'Post saved' : 'Post removed from saved'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
    
    if (widget.onSaveTap != null) {
      widget.onSaveTap!();
    }
  }

  void _showReposts(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + kToolbarHeight,
        ),
        child: RepostsListBottomSheet(
          postId: widget.postId,
          isRepostedByMe: _isReposted,
          currentProfileId: widget.currentProfileId,
        ),
      ),
    );
  }

  void _handleRepost(BuildContext context) {
    showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => const RepostBottomSheet(),
    ).then((result) {
      if (result == 'repost') {
        HapticFeedback.lightImpact();
        setState(() {
          if (_isReposted) {
            _isReposted = false;
            _repostsCount = (_repostsCount > 0) ? _repostsCount - 1 : 0;
          } else {
            _isReposted = true;
            _repostsCount += 1;
          }
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isReposted ? 'Reposted successfully' : 'Repost removed'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
        
        if (widget.onRepostTap != null) {
          widget.onRepostTap!();
        }
      }
    });
  }

  void _handleShare(BuildContext context) {
    setState(() {
      _sharesCount++;
    });
    if (widget.onShareTap != null) {
      widget.onShareTap!();
    }
  }

  Widget _buildActions(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: _buildActionButton(
            'assets/images/heart.png',
            'Like',
            _isLiked,
            _handleLike,
            activeColor: Colors.red,
          ),
        ),
        Expanded(
          child: _buildActionButton(
            'assets/images/messages.png',
            'Comment',
            false,
            () => _handleComment(context),
          ),
        ),
        Expanded(
          child: _buildActionButton(
            'assets/images/repeat.png',
            'Repost',
            _isReposted,
            () => _handleRepost(context),
            activeColor: Colors.green,
          ),
        ),
        Expanded(
          child: _buildActionButton(
            'assets/images/share.png',
            'Share',
            false,
            () => _handleShare(context),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String assetPath,
    String label,
    bool isActive,
    VoidCallback onTap, {
    Color activeColor = AppColors.primaryBlue,
  }) {
    final color = isActive ? activeColor : const Color(0xFF757575);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(assetPath, width: 16, height: 16, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label, style: TextStyle(color: color, fontSize: 11), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

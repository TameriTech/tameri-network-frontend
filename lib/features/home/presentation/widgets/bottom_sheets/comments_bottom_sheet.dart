import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/services/post_service.dart';
import '../../../../../core/storage/secure_storage.dart';
import '../../../../../core/network/api_constants.dart';

class CommentsBottomSheet extends StatefulWidget {
  final String postId;
  final int initialCommentsCount;
  final ValueChanged<int>? onCommentsUpdated;

  const CommentsBottomSheet({
    super.key,
    required this.postId,
    required this.initialCommentsCount,
    this.onCommentsUpdated,
  });

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final TextEditingController _commentController = TextEditingController();
  final PostService _postService = PostService();
  
  List<Map<String, dynamic>> _comments = [];
  bool _isLoading = true;
  String? _currentProfileId;
  String? _currentUserAvatarUrl;
  
  String? _replyingToCommentId;
  String? _replyingToName;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    _currentProfileId = await SecureStorage.getProfileId();
    if (_currentProfileId != null) {
      final accounts = await SecureStorage.getSavedAccounts();
      for (var acc in accounts) {
        if (acc['userId'] == _currentProfileId) {
          _currentUserAvatarUrl = acc['avatarUrl'];
          break;
        }
      }
    }
    await _fetchComments();
  }

  Future<void> _fetchComments() async {
    try {
      final comments = await _postService.getComments(widget.postId);
      if (mounted) {
        setState(() {
          final Map<String, bool> expandedState = {};
          for (var c in _comments) {
            expandedState[c['id']] = c['isExpanded'] == true;
          }

          _comments = comments.map((c) {
            final mapped = _mapCommentData(c);
            mapped['isExpanded'] = expandedState[mapped['id']] ?? false;
            return mapped;
          }).toList();
          _isLoading = false;
          
          final totalCount = _comments.length + _comments.fold<int>(0, (sum, c) => sum + (c['replies'] as List).length);
          widget.onCommentsUpdated?.call(totalCount);
        });
      }
    } catch (e) {
      debugPrint('Error fetching comments: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic> _mapCommentData(Map<String, dynamic> apiData) {
    final author = apiData['author_profile'] as Map<String, dynamic>?;
    final createdAt = DateTime.tryParse(apiData['created_at'] ?? '');
    
    final avatarUrl = author?['avatar_url']?.toString();
    final fullAvatarUrl = (avatarUrl != null && avatarUrl.isNotEmpty)
        ? (avatarUrl.startsWith('http') ? avatarUrl : '${ApiConstants.mediaBaseUrl}/$avatarUrl')
        : null;

    final replies = (apiData['replies'] as List<dynamic>?)
        ?.map((r) => _mapCommentData(r as Map<String, dynamic>))
        .toList() ?? [];

    return {
      'id': apiData['id'].toString(),
      'name': author?['name'] ?? 'User',
      'avatar': fullAvatarUrl,
      'text': apiData['content'] ?? '',
      'time': createdAt != null ? _formatTimeAgo(createdAt) : '',
      'isOrphanage': author?['profile_type'] == 'orphanage',
      'isVerified': author?['verification_status'] == 'approved' || author?['is_verified'] == true,
      'isLiked': apiData['is_liked'] == true,
      'likeCount': apiData['likes_count'] ?? 0,
      'isExpanded': false,
      'replies': replies,
    };
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${(diff.inDays / 7).floor()}w ago';
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _currentProfileId == null) return;
    
    final parentId = _replyingToCommentId;
    final parentName = _replyingToName;
    
    // Optimistic UI update
    setState(() {
      final newComment = {
        'id': 'temp_${DateTime.now().millisecondsSinceEpoch}',
        'name': 'You',
        'avatar': _currentUserAvatarUrl,
        'text': text,
        'time': 'Just now',
        'isOrphanage': false,
        'isVerified': false,
        'isLiked': false,
        'likeCount': 0,
        'isExpanded': false,
        'replies': <Map<String, dynamic>>[],
      };

      if (parentId != null) {
        final parentIndex = _comments.indexWhere((c) => c['id'] == parentId);
        if (parentIndex != -1) {
          _comments[parentIndex]['replies'].add(newComment);
          _comments[parentIndex]['isExpanded'] = true;
        }
      } else {
        _comments.add(newComment);
      }
      
      _replyingToCommentId = null;
      _replyingToName = null;
      
      final totalCount = _comments.length + _comments.fold<int>(0, (sum, c) => sum + (c['replies'] as List).length);
      widget.onCommentsUpdated?.call(totalCount);
    });
    
    _commentController.clear();
    FocusScope.of(context).unfocus();

    try {
      String actualText = text;
      
      await _postService.createComment(
        postId: widget.postId,
        content: actualText,
        profileId: _currentProfileId!,
        parentCommentId: parentId,
      );
      // Reload to get real IDs and precise data
      _fetchComments();
    } catch (e) {
      debugPrint('Error adding comment: $e');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to post comment')));
      _fetchComments(); // Revert on failure
    }
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Send Attachment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAttachmentOption(Icons.image, 'Image', Colors.purple),
                _buildAttachmentOption(Icons.gif_box, 'GIF', Colors.orange),
                _buildAttachmentOption(Icons.emoji_emotions, 'Sticker', Colors.blue),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentOption(IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label attached')));
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Future<void> _toggleLike(String commentId, int index, {int? replyIndex}) async {
    if (_currentProfileId == null) return;

    final comment = replyIndex == null 
        ? _comments[index] 
        : _comments[index]['replies'][replyIndex];
        
    final wasLiked = comment['isLiked'] == true;
    final currentLikes = comment['likeCount'] as int;

    // Optimistic update
    setState(() {
      comment['isLiked'] = !wasLiked;
      comment['likeCount'] = currentLikes + (wasLiked ? -1 : 1);
    });

    try {
      if (wasLiked) {
        await _postService.unlikeItem(commentId, _currentProfileId!, isComment: true);
      } else {
        await _postService.likeItem(commentId, _currentProfileId!, isComment: true);
      }
    } catch (e) {
      // Revert on failure
      setState(() {
        comment['isLiked'] = wasLiked;
        comment['likeCount'] = currentLikes;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
              : _comments.isEmpty
                ? const Center(child: Text('No comments yet. Be the first!', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _comments.length,
                    itemBuilder: (context, index) {
                      final comment = _comments[index];
                      return _buildCommentGroup(comment, index);
                    },
                  ),
          ),
          _buildCommentInput(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(width: 24),
          Text(
            '${_comments.length + _comments.fold<int>(0, (sum, c) => sum + (c['replies'] as List).length)} Comments',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pop(context, _comments.length + _comments.fold<int>(0, (sum, c) => sum + (c['replies'] as List).length));
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.grey, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentGroup(Map<String, dynamic> comment, int index) {
    final List replies = comment['replies'] ?? [];
    final bool isExpanded = comment['isExpanded'] ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSingleCommentContent(comment, isReply: false, commentIndex: index),
          if (replies.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 52, top: 4),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _comments[index]['isExpanded'] = !isExpanded;
                  });
                },
                child: Row(
                  children: [
                    Container(width: 24, height: 1, color: Colors.grey[400]),
                    const SizedBox(width: 8),
                    Text(
                      isExpanded
                          ? 'Hide replies'
                          : 'View ${replies.length} repl${replies.length > 1 ? 'ies' : 'y'}',
                      style: const TextStyle(color: Color(0xFF757575), fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 52, top: 12),
              child: Column(
                children: List.generate(
                  replies.length,
                  (replyIndex) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildSingleCommentContent(replies[replyIndex], isReply: true, commentIndex: index, replyIndex: replyIndex),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSingleCommentContent(Map<String, dynamic> item, {required bool isReply, required int commentIndex, int? replyIndex}) {
    final bool isLiked = item['isLiked'] ?? false;
    final int likeCount = item['likeCount'] ?? 0;
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: isReply ? 14 : 18,
          backgroundImage: item['avatar'] != null 
              ? CachedNetworkImageProvider(item['avatar']) 
              : const AssetImage('assets/images/logo.png') as ImageProvider,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F2F6), // Soft gray for beautiful Facebook-style bubble
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item['name'],
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            if (item['isVerified'] == true) ...[
                              const SizedBox(width: 4),
                              Image.asset('assets/images/tick-circle.png', width: 12, height: 12),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        _buildCommentText(item['text']),
                      ],
                    ),
                  ),
                  if (likeCount > 0)
                    Positioned(
                      bottom: -8,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryBlue,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.thumb_up, color: Colors.white, size: 8),
                            ),
                            const SizedBox(width: 4),
                            Text('$likeCount', style: const TextStyle(fontSize: 11, color: Colors.black87)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Row(
                  children: [
                    Text(item['time'], style: const TextStyle(color: Color(0xFF757575), fontSize: 12)),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                           _replyingToCommentId = _comments[commentIndex]['id'];
                           _replyingToName = item['name'].toString().split(' ').first;
                           _commentController.text = '@$_replyingToName ';
                           FocusScope.of(context).requestFocus();
                        });
                      },
                      child: const Text('Reply', style: TextStyle(color: Color(0xFF757575), fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _toggleLike(item['id'], commentIndex, replyIndex: replyIndex),
                      child: Text(
                        isLiked ? 'Liked' : 'Like', 
                        style: TextStyle(
                          color: isLiked ? AppColors.primaryBlue : const Color(0xFF757575), 
                          fontSize: 12, 
                          fontWeight: isLiked ? FontWeight.bold : FontWeight.bold
                        )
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

  Widget _buildCommentText(String text) {
    if (text.startsWith('@')) {
      final parts = text.split(' ');
      final mention = parts.first;
      final remaining = parts.skip(1).join(' ');
      return RichText(
        text: TextSpan(
          children: [
            TextSpan(text: '$mention ', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryBlue, fontSize: 14)),
            TextSpan(text: remaining, style: const TextStyle(color: Colors.black87, fontSize: 14)),
          ],
        ),
      );
    }
    return Text(text, style: const TextStyle(fontSize: 14, color: Colors.black87));
  }

  Widget _buildCommentInput() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_replyingToName != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFF7F8F9),
            child: Row(
              children: [
                Text('Replying to ', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                Text(_replyingToName!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _replyingToCommentId = null;
                      _replyingToName = null;
                      _commentController.clear();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Colors.grey[200], shape: BoxShape.circle),
                    child: const Icon(Icons.close, size: 14, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 12,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                offset: const Offset(0, -2),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: _currentUserAvatarUrl != null
                    ? CachedNetworkImageProvider(_currentUserAvatarUrl!)
                    : const AssetImage('assets/images/logo.png') as ImageProvider,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: 'Add a comment...',
                    hintStyle: const TextStyle(color: Color(0xFFBDBDBD)),
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.add_circle_outline, color: Colors.grey),
                      onPressed: _showAttachmentMenu,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF5F5F5),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _addComment,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.send,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}


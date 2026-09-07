import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_constants.dart';

class RepostsListBottomSheet extends StatefulWidget {
  final String postId;
  final bool isRepostedByMe;
  final String? currentProfileId;

  const RepostsListBottomSheet({
    super.key,
    required this.postId,
    required this.isRepostedByMe,
    this.currentProfileId,
  });

  @override
  State<RepostsListBottomSheet> createState() => _RepostsListBottomSheetState();
}

class _RepostsListBottomSheetState extends State<RepostsListBottomSheet> {
  List<Map<String, dynamic>> _reposts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchReposts();
  }

  Future<void> _fetchReposts() async {
    try {
      final response = await ApiClient().dio.get(
        '/posts/${widget.postId}/reposts',
        queryParameters: {'skip': 0, 'limit': 50},
      );
      if (mounted) {
        setState(() {
          var fetchedReposts = List<Map<String, dynamic>>.from(response.data);
          if (widget.currentProfileId != null) {
            fetchedReposts.sort((a, b) {
              final aId = a['profile_id']?.toString();
              final bId = b['profile_id']?.toString();
              if (aId == widget.currentProfileId && bId != widget.currentProfileId) return -1;
              if (bId == widget.currentProfileId && aId != widget.currentProfileId) return 1;
              return 0;
            });
          }
          _reposts = fetchedReposts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load reposts';
          _isLoading = false;
        });
      }
    }
  }

  String _resolveAvatarUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return '${ApiConstants.mediaBaseUrl}/$url';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: CircularProgressIndicator(),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(_error!, style: const TextStyle(color: Colors.grey)),
            )
          else if (_reposts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text('No reposts yet', style: TextStyle(color: Colors.grey)),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _reposts.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: Color(0xFFF1F2F6)),
                itemBuilder: (context, index) {
                  final repost = _reposts[index];
                  final profile = repost['reposted_by_profile'] as Map<String, dynamic>?;
                  final profileId = repost['profile_id']?.toString();
                  final isMe = widget.currentProfileId != null &&
                      profileId == widget.currentProfileId;
                  return _buildProfileItem(profile, isMe);
                },
              ),
            ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(width: 32),
          const Text(
            'Reposts',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          GestureDetector(
            onTap: () => Navigator.pop(context),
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

  Widget _buildProfileItem(Map<String, dynamic>? profile, bool isMe) {
    final name = isMe ? 'You' : (profile?['name'] ?? 'Unknown User');
    final avatarUrl = _resolveAvatarUrl(profile?['avatar_url']);
    final isOrphanage = profile?['profile_type'] == 'orphanage';
    final isVerified = profile?['is_verified'] == true ||
        profile?['verification_status'] == 'approved';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: avatarUrl.isNotEmpty
                ? CachedNetworkImageProvider(avatarUrl)
                : null,
            child: avatarUrl.isEmpty
                ? Icon(
                    isOrphanage ? Icons.home_work : Icons.person,
                    color: Colors.grey,
                    size: 20,
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontWeight: isMe ? FontWeight.bold : FontWeight.w600,
                      fontSize: 15,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isVerified) ...[
                  const SizedBox(width: 4),
                  Image.asset('assets/images/tick-circle.png', width: 14, height: 14),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Image.asset(
              'assets/images/repeat.png',
              width: 20,
              height: 20,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}

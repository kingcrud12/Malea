import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../providers/discover_provider.dart';
import '../models/discover_post_model.dart';
import '../models/comment_model.dart';
import 'create_post_screen.dart';
import 'auth_screen.dart';
import '../providers/social_provider.dart';
import '../providers/connectivity_provider.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Découvrir', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Colors.black, size: 28),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreatePostScreen()),
              );
            },
          ),
        ],
      ),
      body: Consumer2<DiscoverProvider, ConnectivityProvider>(
        builder: (context, provider, connectivity, child) {
          // 1. Check Internet first
          if (!connectivity.isConnected) {
            return _buildOfflineState();
          }

          if (provider.isLoading && provider.posts.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: Colors.black));
          }

          if (provider.error != null) {
            return _buildErrorState(provider.error!);
          }

          if (provider.posts.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: provider.posts.length,
            itemBuilder: (context, index) => _PostCard(post: provider.posts[index]),
          );
        },
      ),
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom > 0 
        ? null 
        : FloatingActionButton.extended(
            onPressed: () {
              final auth = Provider.of<AuthProvider>(context, listen: false);
              if (auth.isGuest) {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const AuthScreen()));
              } else {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const CreatePostScreen()));
              }
            },
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Partager un lieu', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assistant_direction_rounded, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          const Text(
            'Aucune découverte pour le moment',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const Text(
            'Soyez le premier à partager un pépite ! ✨',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wifi_off_rounded, size: 80, color: Colors.grey[400]),
            ),
            const SizedBox(height: 24),
            const Text(
              'Connexion internet requise',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Text(
              'Vous devez être connecté à internet pour découvrir les nouvelles pépites et partager les vôtres.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                // DiscoverProvider will naturally refresh when status changes, 
                // but we can force a check here if needed.
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                elevation: 0,
              ),
              child: const Text('Réessayer', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    final bool isIndexError = error.contains('requires an index');
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 64, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(
              isIndexError ? 'Action requise : Index manquant' : 'Oups ! Une erreur est survenue',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Text(
              isIndexError 
                ? 'Firestore nécessite la création d\'un index pour afficher les posts. Veuillez cliquer sur le lien envoyé par l\'assistant ou ouvrir la console Firebase.'
                : error,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], height: 1.5),
            ),
            if (isIndexError) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _launchIndexUrl(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Ouvrir la console Firebase', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _launchIndexUrl() async {
    const url = 'https://console.firebase.google.com/v1/r/project/malea-a98ee/firestore/indexes?create_composite=ClJwcm9qZWN0cy9tYWxlYS1hOThlZS9kYXRhYmFzZXMvKGRlZmF1bHQpL2NvbGxlY3Rpb25Hcm91cHMvZGlzY292ZXJfcG9zdHMvaW5kZXhlcy9fEAEaCgoGc3RhdHVzEAEaDQoJdGltZXN0YW1wEAIaDAoIX19uYW1lX18QAg';
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d\'ouvrir le lien')),
        );
      }
    }
  }
}

class _PostCard extends StatelessWidget {
  final DiscoverPostModel post;

  const _PostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final social = Provider.of<SocialProvider>(context);
    final isMe = auth.user?.uid == post.userId;
    final isFriend = social.isFriend(post.userId);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: post.userAvatar != null ? NetworkImage(post.userAvatar!) : null,
                  child: post.userAvatar == null ? const Icon(Icons.person, color: Colors.grey) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            post.userName,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                          ),
                          if (isFriend) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Ami(e)', 
                                style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold)
                              ),
                            ),
                          ] else if (!isMe && !auth.isGuest) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18, color: Colors.blueAccent),
                              onPressed: () {
                                social.sendDirectFriendRequest(auth.user!.firstname ?? 'Un utilisateur', post.userId);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Demande d\'ami envoyée ! ✨')),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                      Text(
                        _formatTimestamp(post.timestamp) ,
                        style: TextStyle(color: Colors.grey[500], fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _buildRatingBadge(post.rating),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              post.spotName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    post.address,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (post.imageUrls.isNotEmpty) ...[
              SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: post.imageUrls.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          post.imageUrls[index],
                          width: 280,
                          height: 200,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              width: 280,
                              height: 200,
                              color: Colors.grey[100],
                              child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                post.review,
                style: const TextStyle(height: 1.5, color: Colors.black87),
              ),
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _CommentSection(postId: post.id),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingBadge(double rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 18, color: Colors.amber[800]),
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(fontWeight: FontWeight.w900, color: Colors.amber[900]),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return "Il y a ${diff.inMinutes} min";
    if (diff.inHours < 24) return "Il y a ${diff.inHours}h";
    return "${dt.day}/${dt.month}/${dt.year}";
  }
}

class _CommentSection extends StatefulWidget {
  final String postId;
  const _CommentSection({required this.postId});

  @override
  State<_CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<_CommentSection> {
  final _commentController = TextEditingController();
  bool _isExpanded = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isGuest) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const AuthScreen()));
      return;
    }

    final comment = CommentModel(
      id: '',
      userId: auth.user!.uid,
      userName: auth.user!.pseudo ?? auth.user!.firstname,
      userAvatar: auth.user!.photoUrl,
      text: text,
      timestamp: DateTime.now(),
    );

    await Provider.of<DiscoverProvider>(context, listen: false).addComment(widget.postId, comment);
    _commentController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 20, color: Colors.grey),
                const SizedBox(width: 8),
                const Text('Commentaires', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black)),
                const Spacer(),
                Icon(
                  _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),
        if (_isExpanded) ...[
          const SizedBox(height: 12),
          StreamBuilder<List<CommentModel>>(
            stream: Provider.of<DiscoverProvider>(context, listen: false).getCommentsStream(widget.postId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator(strokeWidth: 2)));
              }
              final comments = snapshot.data ?? [];
              if (comments.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Soyez le premier à commenter ! ✨', style: TextStyle(color: Colors.grey, fontSize: 13)),
                );
              }

              final auth = Provider.of<AuthProvider>(context, listen: false);
              final social = Provider.of<SocialProvider>(context);

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: comments.length,
                itemBuilder: (context, index) {
                  final c = comments[index];
                  final isMe = auth.user?.uid == c.userId;
                  final isFriend = social.isFriend(c.userId);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundImage: c.userAvatar != null ? NetworkImage(c.userAvatar!) : null,
                          child: c.userAvatar == null ? const Icon(Icons.person, size: 14) : null,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(c.userName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                                  if (isFriend) ...[
                                    const SizedBox(width: 6),
                                    const Text(
                                      'Ami(e)', 
                                      style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold)
                                    ),
                                  ] else if (!isMe && !auth.isGuest) ...[
                                    const SizedBox(width: 4),
                                    GestureDetector(
                                      onTap: () {
                                        social.sendDirectFriendRequest(auth.user!.firstname ?? 'Un utilisateur', c.userId);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Demande d\'ami envoyée ! ✨')),
                                        );
                                      },
                                      child: const Icon(Icons.person_add_alt_1_rounded, size: 14, color: Colors.blueAccent),
                                    ),
                                  ],
                                ],
                              ),
                              Text(c.text, style: const TextStyle(fontSize: 13, height: 1.3)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: 'Votre commentaire...',
                    isDense: true,
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _submitComment,
                icon: const Icon(Icons.send_rounded, color: Colors.blueAccent),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../services/places_service.dart';
import '../services/social_service.dart';
import 'auth_screen.dart';
import '../config/app_config.dart';
import '../models/notification_model.dart';
import 'favorites_screen.dart';
import 'chat_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final isGuest = auth.isGuest;
    final user = auth.user;

    if (!auth.isAuthenticated || isGuest) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Notifications', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.notifications_none_outlined, size: 80, color: Colors.grey),
              const SizedBox(height: 24),
              const Text('Restez informé !', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'Inscrivez-vous pour recevoir des notifications quand vos amis partagent leurs lieux favoris avec vous.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AuthScreen())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Soummettre mon inscription', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Notifications', 
          style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black, fontSize: 22, letterSpacing: -1)
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: SocialService().getNotificationsStream(user!.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.black));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyView();
          }

          final notifications = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              return _NotificationTile(notification: notifications[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.grey[50], shape: BoxShape.circle),
            child: Icon(Icons.notifications_none_outlined, size: 64, color: Colors.grey[300]),
          ),
          const SizedBox(height: 24),
          const Text(
            'Tout est calme ici...', 
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)
          ),
          const SizedBox(height: 8),
          const Text(
            'Invitez des amis pour voir vos activités !', 
            style: TextStyle(color: Colors.grey)
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;

  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context) {
    final bool isSuccess = notification.type == 'friend_accepted';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isSuccess ? Colors.green.withOpacity(0.05) : (notification.read ? Colors.white : Colors.blue.withOpacity(0.05)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isSuccess ? Colors.green.withOpacity(0.1) : (notification.read ? Colors.grey[100]! : Colors.blue.withOpacity(0.1))),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: () async {
              if (notification.type == 'chat_message' && notification.fromUid != null) {
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        friendUid: notification.fromUid!,
                        friendName: notification.fromName ?? 'Ami',
                      ),
                    ),
                  );
                }
              } else if (notification.type == 'place_shared' && notification.placeId != null) {
                // 1. Fetch full place if not already in shared state
                final favProvider = Provider.of<FavoritesProvider>(context, listen: false);
                if (notification.placeId != null) {
                  final place = await PlacesService(apiKey: AppConfig.googlePlacesApiKey).getPlaceById(notification.placeId!);
                  if (place != null && context.mounted) {
                    favProvider.addSharedPlace(place, notification.fromName ?? 'Un ami');
                  }
                }
                
                // 2. Navigate to Favorites
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FavoritesScreen(),
                    ),
                  );
                }
              }
            },
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: notification.type == 'chat_message' ? const Color(0xFF007AFF) :
                               notification.type == 'place_shared' ? Colors.black : 
                               notification.type == 'friend_accepted' ? Colors.green[600] : Colors.blue[600],
              child: Icon(
                notification.type == 'chat_message' ? Icons.chat_bubble_rounded :
                notification.type == 'place_shared' ? Icons.send_rounded : 
                notification.type == 'friend_request' ? Icons.person_add_rounded :
                notification.type == 'friend_accepted' ? Icons.check_circle_rounded :
                Icons.person_outline, 
                color: Colors.white, 
                size: 18
              ),
            ),
            title: Text(
              notification.message,
              style: TextStyle(
                fontWeight: notification.read ? FontWeight.w600 : FontWeight.w800,
                fontSize: 15,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _formatTimestamp(notification.createdAt),
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
            ),
          ),
          if (notification.type == 'friend_request')
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final auth = Provider.of<AuthProvider>(context, listen: false);
                        SocialService().acceptFriendRequest(
                          notificationId: notification.id,
                          currentUid: auth.user!.uid,
                          currentName: auth.user!.pseudo ?? auth.user!.firstname ?? 'Un ami',
                          fromUid: notification.fromUid!,
                          fromName: notification.fromName ?? 'Utilisateur',
                          inviteId: notification.inviteId,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Accepter', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        SocialService().declineFriendRequest(
                          notificationId: notification.id,
                          fromUid: notification.fromUid!,
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black,
                        side: BorderSide(color: Colors.grey[300]!),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Refuser'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

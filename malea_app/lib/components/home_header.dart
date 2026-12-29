import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../utils/validator_utils.dart';
import '../providers/auth_provider.dart';
import '../providers/social_provider.dart';
import '../views/account_screen.dart';
import '../views/notifications_screen.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.interests, size: 32, color: Colors.black),
              SizedBox(width: 8),
              Text(
                'MALEA',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
          Row(
            children: [
              if (!authProvider.isGuest) ...[
                IconButton(
                  onPressed: () => _showAddFriendDialog(
                    context,
                    user!.uid,
                    user.pseudo ?? user.firstname,
                  ),
                  icon: const Icon(Icons.person_add_outlined),
                ),
                Consumer<SocialProvider>(
                  builder: (context, social, _) {
                    return Stack(
                      children: [
                        IconButton(
                          onPressed: () async {
                            // 1. Navigate immediately
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationsScreen(),
                              ),
                            );
                            // 2. Wait 1.5s before clearing (UX Tempo)
                            await Future.delayed(
                              const Duration(milliseconds: 1500),
                            );
                            if (context.mounted) {
                              social.markNotificationsAsRead();
                            }
                          },
                          icon: const Icon(Icons.notifications_none_outlined),
                        ),
                        if (social.unreadCount > 0)
                          Positioned(
                            right: 10,
                            top: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              child: Text(
                                social.unreadCount > 9
                                    ? '9+'
                                    : '${social.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AccountScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.black,
                  backgroundImage: user?.photoUrl != null
                      ? NetworkImage(user!.photoUrl!)
                      : null,
                  child: user?.photoUrl == null
                      ? const Icon(Icons.person, color: Colors.white, size: 20)
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddFriendDialog(BuildContext context, String uid, String name) {
    final emailController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSending = false;
    String? localError;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Inviter un ami',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Entrez l\'e-mail de votre ami pour l\'ajouter sur Malea.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  inputFormatters: ValidatorUtils.emailFormatters,
                  validator: ValidatorUtils.validateEmail,
                  onChanged: (_) {
                    if (localError != null)
                      setDialogState(() => localError = null);
                  },
                  decoration: InputDecoration(
                    hintText: 'ami@exemple.com',
                    filled: true,
                    fillColor: Colors.grey[50],
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (localError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    localError!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSending ? null : () => Navigator.pop(context),
              child: Text(
                'Annuler',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: isSending
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      final email = emailController.text.trim();
                      setDialogState(() => isSending = true);

                      try {
                        final social = Provider.of<SocialProvider>(
                          context,
                          listen: false,
                        );

                        // 1. Record invitation for linkage (no existence check needed here)
                        await social.sendInvite(uid, name, email);

                        // 2. Close dialog
                        if (context.mounted) Navigator.pop(context);

                        // 3. Open share sheet immediately "comme avant"
                        final box = context.findRenderObject() as RenderBox?;
                        Share.share(
                          "Salut ! Rejoins-moi sur Malea, l'application élégante pour découvrir les meilleurs commerces et professionnels. ✨\n\nTélécharge l'app ici : https://malea-app.com",
                          subject: "Rejoins-moi sur Malea ✨",
                          sharePositionOrigin: box != null
                              ? box.localToGlobal(Offset.zero) & box.size
                              : null,
                        );
                      } catch (e) {
                        setDialogState(() {
                          localError =
                              "Une erreur est survenue lors de l'invitation.";
                          isSending = false;
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Partager l\'invitation'),
            ),
          ],
        ),
      ),
    );
  }
}

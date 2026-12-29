import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../utils/encryption_utils.dart';
import '../utils/validator_utils.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';

class ChatScreen extends StatefulWidget {
  final String friendUid;
  final String friendName;
  final String? friendPhotoUrl;
  final String? friendEmail;

  const ChatScreen({
    super.key,
    required this.friendUid,
    required this.friendName,
    this.friendPhotoUrl,
    this.friendEmail,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _roomId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      final roomId = await chatProvider.getOrCreateChatRoom(
        auth.user!.uid,
        widget.friendUid,
      );
      setState(() {
        _roomId = roomId;
      });
    });
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _roomId == null) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    // Basic sanitization
    final rawText = ValidatorUtils.sanitize(_messageController.text).trim();
    if (rawText.isEmpty) return;

    if (rawText.contains('<script') || rawText.contains('javascript:')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contenu non autorisé'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final textToSend = rawText;
    _messageController.clear();
    _scrollToBottom();

    try {
      await chatProvider.sendMessage(
        roomId: _roomId!,
        senderId: auth.user!.uid,
        receiverId: widget.friendUid,
        senderName: auth.user!.firstname ?? 'Utilisateur',
        text: textToSend,
      );
    } on ModerationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red[900],
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erreur lors de l\'envoi : $e')));
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _handleReport(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Signaler et bloquer ?',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Cela supprimera cet utilisateur de vos amis, bloquera ce chat et vous redirigera vers l\'envoi d\'un email de signalement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text(
              'Confirmer',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && _roomId != null) {
      // 1. Logic: Block & Unfriend
      await chatProvider.reportAndBlock(
        _roomId!,
        auth.user!.uid,
        widget.friendUid,
      );

      // 2. Email redirection
      final String email = widget.friendEmail ?? "non-disponible@malea.com";
      final Uri emailLaunchUri = Uri(
        scheme: 'mailto',
        path: 'support@malea-app.com',
        queryParameters: {
          'subject': 'Signalement utilisateur - Malea',
          'body':
              'Je souhaite signaler l’utilisateur suivant :\n\n'
              'Nom : ${widget.friendName}\n'
              'Email : $email\n'
              'Motif du signalement :\n[Veuillez décrire le problème ici]\n\n'
              'ID Chat : $_roomId',
        },
      );

      if (await canLaunchUrl(emailLaunchUri)) {
        await launchUrl(emailLaunchUri);
      }

      if (context.mounted) {
        Navigator.pop(context); // Close chat
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utilisateur signalé et bloqué.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_roomId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.black)),
      );
    }

    final chatProvider = Provider.of<ChatProvider>(context);

    return StreamBuilder<ChatRoomModel?>(
      stream: chatProvider.getRoom(_roomId!),
      builder: (context, roomSnapshot) {
        final room = roomSnapshot.data;
        final bool isBlocked = room?.isBlocked ?? false;

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 1,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios,
                color: Colors.black,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.black,
                  backgroundImage: widget.friendPhotoUrl != null
                      ? NetworkImage(widget.friendPhotoUrl!)
                      : null,
                  child: widget.friendPhotoUrl == null
                      ? Text(
                          widget.friendName.isNotEmpty
                              ? widget.friendName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.friendName,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'report') _handleReport(context);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'report',
                    child: Row(
                      children: [
                        Icon(
                          Icons.report_problem_outlined,
                          color: Colors.red,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Signaler / Bloquer',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              if (isBlocked)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: Colors.red[50],
                  child: const Text(
                    'Cette discussion est bloquée suite à un signalement.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),

              Expanded(
                child: StreamBuilder<List<MessageModel>>(
                  stream: chatProvider.getMessages(_roomId!),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.black),
                      );

                    final messages = snapshot.data!;
                    final auth = Provider.of<AuthProvider>(
                      context,
                      listen: false,
                    );

                    return ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isMe = msg.senderId == auth.user!.uid;

                        // Decrypt the text for display
                        final decryptedText = EncryptionService.decrypt(
                          msg.text,
                        );

                        return _MessageBubble(
                          text: decryptedText,
                          isMe: isMe,
                          timestamp: msg.timestamp,
                        );
                      },
                    );
                  },
                ),
              ),

              // Bottom Input
              if (!isBlocked)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: TextField(
                            controller: _messageController,
                            decoration: const InputDecoration(
                              hintText: 'Écrivez votre message...',
                              hintStyle: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              border: InputBorder.none,
                            ),
                            maxLines: null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _sendMessage,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: Colors.black,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String text;
  final bool isMe;
  final DateTime? timestamp;

  const _MessageBubble({
    required this.text,
    required this.isMe,
    this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? Colors.black : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isMe ? 20 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 20),
          ),
          boxShadow: [
            if (!isMe)
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isMe ? Colors.white : Colors.black,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

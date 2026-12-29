import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../services/social_service.dart';
import '../models/user_model.dart';
import '../providers/social_provider.dart';
import '../utils/validator_utils.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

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
          title: const Text(
            'Mes Amis',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.people_outline, size: 80, color: Colors.grey),
              const SizedBox(height: 24),
              const Text(
                'Malea est plus fun à plusieurs !',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'Inscrivez-vous pour ajouter des amis, voir leurs favoris et partager vos meilleures adresses.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AuthScreen()),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Créer un compte',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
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
          'Mes Amis',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.black,
            fontSize: 24,
            letterSpacing: -1,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined, color: Colors.black),
            onPressed: () => _showAddFriendDialog(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<String>>(
        stream: SocialService().getFriendsStream(user!.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.black),
            );
          }
          if (snapshot.hasError) {
            if (kDebugMode)
              print('FRIENDS_UI: ❌ Erreur Flux : ${snapshot.error}');
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            if (kDebugMode)
              print(
                'FRIENDS_UI: ℹ️ Aucun ami trouvé dans Firestore pour ${user.uid}',
              );
            return _buildEmptyView();
          }

          final friendUids = snapshot.data!;
          if (kDebugMode)
            print('FRIENDS_UI: ✨ ${friendUids.length} amis récupérés !');
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: friendUids.length,
            itemBuilder: (context, index) {
              return _FriendTile(friendUid: friendUids[index]);
            },
          );
        },
      ),
    );
  }

  void _showAddFriendDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddFriendSheet(),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.people_outline,
              size: 64,
              color: Colors.grey[300],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Pas encore d\'amis ?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          const SizedBox(height: 8),
          const Text(
            'Invitez vos proches pour partager vos favoris !',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _AddFriendSheet extends StatefulWidget {
  @override
  State<_AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends State<_AddFriendSheet> {
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pseudoController = TextEditingController();
  int _selectedIndex = 0; // 0: Email, 1: Phone, 2: Pseudo
  bool _isSending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_clearError);
    _phoneController.addListener(_clearError);
    _pseudoController.addListener(_clearError);
  }

  void _clearError() {
    if (_errorMessage != null) {
      if (mounted) setState(() => _errorMessage = null);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _pseudoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final isEligible = auth.isEligibleForPhoneInvite;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
        top: 24,
        left: 24,
        right: 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ajouter un ami',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Selector
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _buildSelectorItem('Pseudo', 2),
                _buildSelectorItem('E-mail', 0),
                _buildSelectorItem('Tél.', 1),
              ],
            ),
          ),
          const SizedBox(height: 32),

          if (_selectedIndex == 2) ...[
            _buildFieldLabel('Pseudo Malea'),
            _buildTextField(
              _pseudoController,
              'ex: hugo_92',
              TextInputType.text,
              formatters: ValidatorUtils.pseudoFormatters,
            ),
            const SizedBox(height: 8),
            Text(
              'Recherchez un ami par son identifiant unique.',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ] else if (_selectedIndex == 0) ...[
            _buildFieldLabel('Adresse E-mail'),
            _buildTextField(
              _emailController,
              'ami@exemple.com',
              TextInputType.emailAddress,
              formatters: ValidatorUtils.emailFormatters,
            ),
          ] else if (!isEligible) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.orange),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Cette fonctionnalité nécessite un compte Google/Email et un numéro de téléphone enregistré.',
                      style: TextStyle(
                        color: Colors.orange[900],
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            _buildFieldLabel('Numéro de téléphone'),
            _buildTextField(
              _phoneController,
              '06 12 34 56 78',
              TextInputType.phone,
              formatters: ValidatorUtils.phoneFormatters,
            ),
            const SizedBox(height: 8),
            Text(
              'L\'ami doit avoir inscrit son numéro sur l\'app.',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],

          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: (_isSending || (_selectedIndex == 1 && !isEligible))
                  ? null
                  : _handleInvite,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: _isSending
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Ajouter un ami',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectorItem(String label, int index) {
    final bool isSelected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          _clearError();
          setState(() => _selectedIndex = index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.black : Colors.grey[500],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    TextInputType type, {
    List<TextInputFormatter>? formatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: type,
      inputFormatters: formatters,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400]),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
      ),
    );
  }

  Future<void> _handleInvite() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final social = Provider.of<SocialProvider>(context, listen: false);
    final input = _selectedIndex == 0
        ? _emailController.text.trim()
        : (_selectedIndex == 1
              ? _phoneController.text.trim()
              : _pseudoController.text.trim());

    if (input.isEmpty) return;

    setState(() {
      _errorMessage = null;
      _isSending = true;
    });
    try {
      if (_selectedIndex == 0) {
        final emailErr = ValidatorUtils.validateEmail(input);
        if (emailErr != null) throw Exception(emailErr);

        await social.inviteByEmail(auth.user!.firstname, input);
        if (mounted) _showToast('Demande envoyée à $input ! ✨');
      } else if (_selectedIndex == 1) {
        final phoneErr = ValidatorUtils.validatePhone(input);
        if (phoneErr != null) throw Exception(phoneErr);

        await social.inviteByPhoneNumber(auth.user!.firstname, input);
        if (mounted) _showToast('Ami trouvé ! Demande envoyée. ✨');
      } else {
        // Pseudo search
        final pseudoErr = ValidatorUtils.validatePseudo(input);
        if (pseudoErr != null) throw Exception(pseudoErr);

        await social.inviteByPseudo(auth.user!.firstname, input);
        if (mounted) _showToast('Ami trouvé ! Demande envoyée. ✨');
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _isSending = false;
        });
      }
    } finally {
      if (mounted && _errorMessage == null) setState(() => _isSending = false);
    }
  }

  void _showToast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.black,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  final String friendUid;

  const _FriendTile({required this.friendUid});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: SocialService().getUserProfile(friendUid),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) return const SizedBox.shrink();
        final friend = snapshot.data!;
        final String displayName = friend.pseudo ?? friend.fullName;
        final String initial = displayName.isNotEmpty
            ? displayName[0].toUpperCase()
            : '?';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: ListTile(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatScreen(
                    friendUid: friendUid,
                    friendName: displayName,
                    friendPhotoUrl: friend.photoUrl,
                    friendEmail: friend.email,
                  ),
                ),
              );
            },
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: Colors.black,
              backgroundImage: friend.photoUrl != null
                  ? NetworkImage(friend.photoUrl!)
                  : null,
              child: friend.photoUrl == null
                  ? Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            title: Text(
              displayName,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            subtitle: friend.pseudo != null
                ? Text(
                    friend.fullName,
                    style: TextStyle(color: Colors.grey[500], fontSize: 13),
                  )
                : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 20,
                  color: Colors.grey,
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    Icons.person_remove_outlined,
                    color: Colors.red[400],
                    size: 20,
                  ),
                  onPressed: () =>
                      _showDeleteConfirmation(context, displayName),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Supprimer $name ?',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Souhaitez-vous vraiment retirer $name de votre liste d\'amis ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final auth = Provider.of<AuthProvider>(context, listen: false);
              await SocialService().deleteFriend(auth.user!.uid, friendUid);
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[600],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'auth_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../services/places_service.dart';
import '../config/app_config.dart';
import '../components/business_detail_card.dart';
import 'auth_screen.dart';

class FavoritesScreen extends StatefulWidget {
  final String? userId;
  final String? userName;
  final String? sharedPlaceId;
  final String? fromName;

  const FavoritesScreen({
    super.key,
    this.userId,
    this.userName,
    this.sharedPlaceId,
    this.fromName,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  bool _isLoading = true;
  bool _isEditMode = false;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _initData();
  }

  void _initData() {
    Future.microtask(() async {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (widget.sharedPlaceId != null) {
        final place = await PlacesService(
          apiKey: AppConfig.googlePlacesApiKey,
        ).getPlaceById(widget.sharedPlaceId!);
        if (place != null && mounted) {
          Provider.of<FavoritesProvider>(
            context,
            listen: false,
          ).setTemporarySharedPlace(place);
        }
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // Mode 2: Standard Favorites List
      final uid = widget.userId ?? authProvider.user?.uid;

      if (uid == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final favProvider = Provider.of<FavoritesProvider>(
        context,
        listen: false,
      );

      // 🛡️ SECURITY CHECK: You can only view YOUR OWN favorites screen directly.
      // Shared places are already imported into your own collection.
      if (widget.userId != null && widget.userId != uid) {
        if (kDebugMode)
          print('FAVORITES: Accès refusé aux favoris de ${widget.userId}');
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Vous n'avez pas accès à ces favoris 🔐"),
            ),
          );
        }
        return;
      }

      // 1. Fetch existing favorites (FAST)
      await favProvider.fetchFavorites(uid);
      if (mounted) setState(() => _isLoading = false);

      // 2. Sync in background (LENT, but non-blocking)
      favProvider.syncSharedPlaces(uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final favProvider = Provider.of<FavoritesProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final isGuest = auth.isGuest;
    final user = auth.user;

    if (!auth.isAuthenticated || isGuest) {
      if (widget.sharedPlaceId == null && !isGuest) {
        return const Scaffold(
          body: Center(child: Text('Connectez-vous pour voir vos favoris')),
        );
      }

      if (isGuest && widget.sharedPlaceId == null) {
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            title: const Text(
              'Favoris',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.favorite_border, size: 80, color: Colors.grey),
                const SizedBox(height: 24),
                const Text(
                  'Sauvegardez vos pépites !',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Inscrivez-vous pour enregistrer vos commerces favoris et ne jamais les perdre.',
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
    }

    String title = 'Mes Favoris';
    if (widget.userId != null) {
      title = widget.userName != null
          ? "Favoris de ${widget.userName}"
          : 'Favoris';
    }

    // Unified list: Only use personal favorites (shares are now imported)
    final List<Place> combinedItems = favProvider.favorites;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w900,
                fontSize: 24,
                letterSpacing: -1,
              ),
            ),
            if (favProvider.isSyncing)
              const Text(
                'Synchronisation...',
                style: TextStyle(
                  color: Colors.blue,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        actions: [
          if (combinedItems.isNotEmpty && widget.userId == null)
            IconButton(
              icon: Icon(
                _isEditMode ? Icons.close : Icons.edit_note_rounded,
                color: Colors.black,
              ),
              onPressed: () {
                setState(() {
                  _isEditMode = !_isEditMode;
                  _selectedIds.clear();
                });
              },
            ),
        ],
        bottom: (_isEditMode || favProvider.isSyncing)
            ? PreferredSize(
                preferredSize: Size.fromHeight(_isEditMode ? 48 : 2),
                child: _isEditMode
                    ? Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        color: Colors.grey[50],
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  if (_selectedIds.length ==
                                      combinedItems.length) {
                                    _selectedIds.clear();
                                  } else {
                                    _selectedIds.addAll(
                                      combinedItems.map((p) => p.id),
                                    );
                                  }
                                });
                              },
                              icon: Icon(
                                _selectedIds.length == combinedItems.length
                                    ? Icons.deselect
                                    : Icons.select_all,
                                size: 18,
                              ),
                              label: Text(
                                _selectedIds.length == combinedItems.length
                                    ? 'Désélectionner tout'
                                    : 'Tout sélectionner',
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.black,
                              ),
                            ),
                            if (_selectedIds.isNotEmpty)
                              TextButton.icon(
                                onPressed: () async {
                                  final confirm = await _showDeleteConfirmation(
                                    context,
                                    '${_selectedIds.length} favoris',
                                  );
                                  if (confirm == true) {
                                    await favProvider.removeMultipleFavorites(
                                      _selectedIds.toList(),
                                    );
                                    setState(() {
                                      _isEditMode = false;
                                      _selectedIds.clear();
                                    });
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                label: Text(
                                  'Supprimer (${_selectedIds.length})',
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )
                    : const LinearProgressIndicator(
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                        minHeight: 2,
                      ),
              )
            : null,
        leading: (widget.userId != null || widget.sharedPlaceId != null)
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.black,
                  size: 20,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.black))
          : combinedItems.isEmpty
          ? _buildEmptyView()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: combinedItems.length,
              itemBuilder: (context, index) {
                final place = combinedItems[index];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Dismissible(
                    key: Key(place.id),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.red[600],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.delete_sweep,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    confirmDismiss: (direction) =>
                        _showDeleteConfirmation(context, place.name),
                    onDismissed: (direction) async {
                      final String placeName = place.name;
                      final messenger = ScaffoldMessenger.of(context);

                      await favProvider.toggleFavorite(place);

                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text("$placeName supprimé"),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      }
                    },
                    child: _FavoriteTile(
                      place: place,
                      fromName: widget.fromName,
                      isEditMode: _isEditMode,
                      isSelected: _selectedIds.contains(place.id),
                      onSelect: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedIds.add(place.id);
                          } else {
                            _selectedIds.remove(place.id);
                          }
                        });
                      },
                      onTap: () => _showPlaceDetails(context, place),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context, String name) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Supprimer $name ?',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Souhaitez-vous vraiment retirer ce lieu de vos favoris ? Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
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

  void _showPlaceDetails(BuildContext context, Place place) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => BusinessDetailCard(
        place: place,
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'Aucun favori pour le moment',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestView(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite_outline, size: 80, color: Colors.grey),
              const SizedBox(height: 24),
              const Text(
                'Connectez-vous pour voir vos favoris',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AuthScreen()),
                ),
                child: const Text('Se connecter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  final Place place;
  final VoidCallback onTap;
  final String? fromName;
  final bool isEditMode;
  final bool isSelected;
  final ValueChanged<bool?>? onSelect;

  const _FavoriteTile({
    required this.place,
    required this.onTap,
    this.fromName,
    this.isEditMode = false,
    this.isSelected = false,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (fromName != null)
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 12),
              child: Row(
                children: [
                  Icon(Icons.person_outline, size: 14, color: Colors.blue[700]),
                  const SizedBox(width: 4),
                  Text(
                    'Favori de $fromName',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
          ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: isEditMode
                ? Checkbox(
                    value: isSelected,
                    onChanged: onSelect,
                    activeColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 60,
                      height: 60,
                      color: Colors.grey[100],
                      child: const Icon(Icons.store, color: Colors.black26),
                    ),
                  ),
            title: Text(
              place.name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            subtitle: Text(
              place.address ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: isEditMode ? () => onSelect!(!isSelected) : onTap,
          ),
        ],
      ),
    );
  }
}

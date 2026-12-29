import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../services/directions_service.dart';
import '../services/places_service.dart';
import '../services/social_service.dart';
import '../views/auth_screen.dart';
import '../models/user_model.dart';

class BusinessDetailCard extends StatelessWidget {
  final Place place;
  final VoidCallback onClose;
  final bool isLoadingDetails;

  const BusinessDetailCard({
    super.key,
    required this.place,
    required this.onClose,
    this.isLoadingDetails = false,
  });

  Future<void> _makeCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber.replaceAll(RegExp(r'\s+'), ''),
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Future<void> _openWebsite(String url) async {
    final Uri launchUri = Uri.parse(url);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    }
  }

  void _showItineraryDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _ItineraryDialog(place: place),
    );
  }

  void _showToast(BuildContext context, String message, {bool isError = false}) {
    final overlay = Overlay.of(context);
    final overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 20,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              color: isError ? Colors.red[900] : Colors.black,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Row(
              children: [
                Icon(isError ? Icons.error_outline : Icons.check_circle_outline, 
                     color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);
    Future.delayed(const Duration(seconds: 2), () => overlayEntry.remove());
  }

  void _showShareDialog(BuildContext context, String currentUid, String currentName, String placeName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Partager à un ami', style: TextStyle(fontWeight: FontWeight.w900)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: SizedBox(
          width: double.maxFinite,
          height: 300, // Fixed height to ensure scrollability
          child: StreamBuilder<List<String>>(
            stream: SocialService().getFriendsStream(currentUid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Colors.black));
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text('Vous n\'avez pas encore d\'amis à qui partager ce lieu.', textAlign: TextAlign.center),
                );
              }
              final friendUids = snapshot.data!;
              return ListView.builder(
                itemCount: friendUids.length,
                itemBuilder: (context, index) {
                  return FutureBuilder<UserModel?>(
                    future: SocialService().getUserProfile(friendUids[index]),
                    builder: (context, profileSnapshot) {
                      if (!profileSnapshot.hasData) return const SizedBox.shrink();
                      final friend = profileSnapshot.data!;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.black,
                          child: Text(friend.firstname[0], style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text('${friend.firstname} ${friend.lastname}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        onTap: () async {
                          final shareResultContext = context;
                          await SocialService().sharePlace(
                            fromUid: currentUid,
                            fromName: currentName,
                            toUid: friendUids[index],
                            placeId: place.id,
                            placeName: place.name,
                          );
                          if (shareResultContext.mounted) {
                            Navigator.pop(shareResultContext);
                            _showToast(shareResultContext, 'Partagé à ${friend.firstname} ! ✨');
                          }
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (place.rating != null) ...[
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            place.rating.toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${place.userRatingsTotal ?? 0})',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (place.openNow ?? true)
                                ? Colors.green[50]
                                : Colors.red[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            (place.openNow ?? true) ? 'Ouvert' : 'Fermé',
                            style: TextStyle(
                              color: (place.openNow ?? true)
                                  ? Colors.green[700]
                                  : Colors.red[700],
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Consumer<FavoritesProvider>(
                    builder: (context, favProvider, _) {
                      final isFav = favProvider.isFavorite(place.id);
                      return IconButton(
                        onPressed: () {
                          final auth = Provider.of<AuthProvider>(context, listen: false);
                          if (auth.isAuthenticated && !auth.isGuest) {
                            favProvider.toggleFavorite(place);
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AuthScreen()),
                            );
                            _showToast(context, 'Connectez-vous pour ajouter des favoris ❤️', isError: true);
                          }
                        },
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: isFav ? Colors.red : Colors.grey[400],
                        ),
                      );
                    },
                  ),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(Icons.close, size: 20),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey[50],
                      padding: const EdgeInsets.all(8),
                    ),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          if (place.address != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Icon(Icons.location_on_rounded,
                      color: Colors.grey[400], size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      place.address!,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          if (isLoadingDetails)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(
                  minHeight: 2, color: Colors.black12, backgroundColor: Colors.transparent),
            )
          else if (place.phoneNumber != null || place.website != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16, top: 4),
              child: Row(
                children: [
                  if (place.phoneNumber != null)
                    Expanded(
                      child: _ContactButton(
                        icon: Icons.phone_rounded,
                        label: 'Appeler',
                        onTap: () => _makeCall(place.phoneNumber!),
                        color: Colors.blue[50]!,
                        iconColor: Colors.blue[700]!,
                      ),
                    ),
                  if (place.phoneNumber != null && place.website != null)
                    const SizedBox(width: 8),
                  if (place.website != null)
                    Expanded(
                      child: _ContactButton(
                        icon: Icons.language_rounded,
                        label: 'Visiter',
                        onTap: () => _openWebsite(place.website!),
                        color: Colors.purple[50]!,
                        iconColor: Colors.purple[700]!,
                      ),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ContactButton(
                      icon: Icons.send_rounded,
                      label: 'Partager',
                      onTap: () {
                        final auth = Provider.of<AuthProvider>(context, listen: false);
                        if (auth.isAuthenticated && !auth.isGuest) {
                          _showShareDialog(context, auth.user!.uid, auth.user!.firstname, place.name);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AuthScreen()),
                          );
                          _showToast(context, 'Connectez-vous pour partager !', isError: true);
                        }
                      },
                      color: Colors.black,
                      iconColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 8),
          
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showItineraryDialog(context),
              icon: const Icon(Icons.directions_rounded, size: 22),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
              ),
              label: const Text(
                'Voir l\'itinéraire',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItineraryDialog extends StatefulWidget {
  final Place place;
  const _ItineraryDialog({required this.place});

  @override
  State<_ItineraryDialog> createState() => _ItineraryDialogState();
}

class _ItineraryDialogState extends State<_ItineraryDialog> {
  String _selectedMode = 'driving';
  bool _isLoading = true;
  DirectionsResult? _result;

  @override
  void initState() {
    super.initState();
    _calculateItinerary();
  }

  Future<void> _calculateItinerary() async {
    setState(() => _isLoading = true);
    try {
      final position = await Geolocator.getCurrentPosition();
      final service = DirectionsService(apiKey: AppConfig.googlePlacesApiKey);
      final res = await service.getDirections(
        originLat: position.latitude,
        originLng: position.longitude,
        destLat: widget.place.lat,
        destLng: widget.place.lng,
        mode: _selectedMode,
      );
      if (mounted) setState(() { _result = res; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _launchNavigation() async {
    final url = 'https://www.google.com/maps/dir/?api=1&destination=${widget.place.lat},${widget.place.lng}&travelmode=$_selectedMode';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 24),
          const Text('Comment on y va ?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ModeChip(icon: Icons.directions_car_rounded, mode: 'driving', isSelected: _selectedMode == 'driving', onTap: (m) { setState(() => _selectedMode = m); _calculateItinerary(); }),
              _ModeChip(icon: Icons.directions_bus_rounded, mode: 'transit', isSelected: _selectedMode == 'transit', onTap: (m) { setState(() => _selectedMode = m); _calculateItinerary(); }),
              _ModeChip(icon: Icons.directions_bike_rounded, mode: 'bicycling', isSelected: _selectedMode == 'bicycling', onTap: (m) { setState(() => _selectedMode = m); _calculateItinerary(); }),
              _ModeChip(icon: Icons.directions_walk_rounded, mode: 'walking', isSelected: _selectedMode == 'walking', onTap: (m) { setState(() => _selectedMode = m); _calculateItinerary(); }),
            ],
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(20)),
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Colors.black))
              : _result != null 
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.timer_outlined, size: 20),
                      const SizedBox(width: 8),
                      Text(_result!.durationText, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                      const SizedBox(width: 12),
                      Text('•', style: TextStyle(color: Colors.grey[300])),
                      const SizedBox(width: 12),
                      Text(_result!.distanceText, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey)),
                    ],
                  )
                : const Text('Itinéraire indisponible', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _result != null ? _launchNavigation : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
              child: const Text('Démarrer la navigation', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final IconData icon;
  final String mode;
  final bool isSelected;
  final Function(String) onTap;

  const _ModeChip({required this.icon, required this.mode, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onTap(mode),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, color: isSelected ? Colors.white : Colors.black54, size: 28),
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color iconColor;

  const _ContactButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: iconColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

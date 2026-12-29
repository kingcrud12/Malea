import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/places_service.dart';
import '../config/app_config.dart';
import '../components/business_detail_card.dart';

class LeisureScreen extends StatefulWidget {
  const LeisureScreen({super.key});

  @override
  State<LeisureScreen> createState() => _LeisureScreenState();
}

class _LeisureScreenState extends State<LeisureScreen> {
  static const CameraPosition _kInitialPosition = CameraPosition(
    target: LatLng(48.8566, 2.3522),
    zoom: 14.0,
  );

  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  Position? _currentPosition;
  bool _isLoading = true;
  bool _isLoadingDetails = false;
  bool _showSearchInAreaButton = false;
  LatLng? _lastSearchCenter;
  LatLng? _currentCameraPosition;
  Place? _selectedPlace;
  String? _selectedCategory;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  final Map<String, String> _categories = {
    'leisure_attraction': 'Parcs attraction',
    'leisure_arcade': 'Salles arcade',
    'leisure_climbing': 'Escalades',
    'leisure_trampoline': 'Trampolines',
    'leisure_sport': 'Salles sport',
    'leisure_workout': 'Workout',
    'movie_theater': 'Cinémas',
  };

  final PlacesService _placesService = PlacesService(
    apiKey: AppConfig.googlePlacesApiKey,
  );

  @override
  void initState() {
    super.initState();
    _selectedCategory = 'leisure_attraction';
    _checkLocationPermission();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _checkLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _isLoading = false;
        _lastSearchCenter = LatLng(position.latitude, position.longitude);
      });
      _mapController?.animateCamera(CameraUpdate.newLatLng(LatLng(position.latitude, position.longitude)));
      _performSearch(position.latitude, position.longitude);
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _performSearch(double lat, double lng) async {
    final String query = _searchController.text.trim();
    if (!mounted) return;
    setState(() {
      _isLoading = _markers.isEmpty;
      _lastSearchCenter = LatLng(lat, lng);
      _showSearchInAreaButton = false;
      _selectedPlace = null;
    });

    final places = await _placesService.searchNearby(lat, lng, query: query.isEmpty ? null : query, category: _selectedCategory);
    if (!mounted) return;
    setState(() {
      _markers.clear();
      for (final place in places) {
        _markers.add(Marker(
          markerId: MarkerId(place.id),
          position: LatLng(place.lat, place.lng),
          onTap: () => _onMarkerTapped(place),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
        ));
      }
      _isLoading = false;
    });
  }

  Future<void> _onMarkerTapped(Place place) async {
    if (!mounted) return;
    setState(() {
      _selectedPlace = place;
      _isLoadingDetails = true;
    });
    _mapController?.animateCamera(CameraUpdate.newLatLng(LatLng(place.lat, place.lng)));
    if (place.phoneNumber == null && place.website == null) {
      try {
        final details = await _placesService.getPlaceDetails(place.id);
        if (mounted) setState(() { _selectedPlace?.updateWithDetails(details); _isLoadingDetails = false; });
      } catch (e) {
        if (mounted) setState(() => _isLoadingDetails = false);
      }
    } else {
      if (mounted) setState(() => _isLoadingDetails = false);
    }
  }

  void _onCameraMove(CameraPosition position) {
    _currentCameraPosition = position.target;
    if (_lastSearchCenter != null) {
      if ((position.target.latitude - _lastSearchCenter!.latitude).abs() > 0.003 || 
          (position.target.longitude - _lastSearchCenter!.longitude).abs() > 0.003) {
        if (!_showSearchInAreaButton) setState(() => _showSearchInAreaButton = true);
      } else {
        if (_showSearchInAreaButton) setState(() => _showSearchInAreaButton = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _kInitialPosition,
            onMapCreated: (controller) => _mapController = controller,
            markers: _markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            onCameraMove: _onCameraMove,
            onTap: (_) { _searchFocusNode.unfocus(); setState(() => _selectedPlace = null); },
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      CircleAvatar(backgroundColor: Colors.white, child: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 12, offset: const Offset(0, 4))]),
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) {
                              final lat = _currentCameraPosition?.latitude ?? _lastSearchCenter?.latitude ?? _currentPosition?.latitude;
                              final lng = _currentCameraPosition?.longitude ?? _lastSearchCenter?.longitude ?? _currentPosition?.longitude;
                              if (lat != null && lng != null) _performSearch(lat, lng);
                            },
                            decoration: InputDecoration(
                              hintText: 'Cinémas, Karting, Arcade...',
                              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
                              prefixIcon: const Icon(Icons.festival_outlined, color: Colors.indigoAccent),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _buildCategoryChip('leisure_attraction', 'Parcs d\'attraction', Icons.festival_outlined),
                        const SizedBox(width: 8),
                        _buildCategoryChip('leisure_arcade', 'Salles d\'arcade', Icons.sports_esports_outlined),
                        const SizedBox(width: 8),
                        _buildCategoryChip('leisure_climbing', 'Escalades', Icons.terrain_outlined),
                        const SizedBox(width: 8),
                        _buildCategoryChip('leisure_trampoline', 'Trampolines', Icons.rocket_launch_outlined),
                        const SizedBox(width: 8),
                        _buildCategoryChip('leisure_sport', 'Salles de sport', Icons.fitness_center_outlined),
                        const SizedBox(width: 8),
                        _buildCategoryChip('leisure_workout', 'Workout', Icons.sports_gymnastics_outlined),
                        const SizedBox(width: 8),
                        _buildCategoryChip('movie_theater', 'Cinémas', Icons.movie_outlined),
                      ],
                    ),
                  ),
                ),
                Visibility(
                  visible: _showSearchInAreaButton,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: ElevatedButton.icon(
                      onPressed: _showSearchInAreaButton && !_isLoading ? () {
                        final lat = _currentCameraPosition?.latitude;
                        final lng = _currentCameraPosition?.longitude;
                        if (lat != null && lng != null) { _markers.clear(); _performSearch(lat, lng); }
                      } : null,
                      icon: _isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(_isLoading ? 'Chargement...' : 'Rechercher ici'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.indigoAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)), elevation: 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator(color: Colors.indigoAccent)),
          if (_selectedPlace != null)
            Positioned(bottom: 0, left: 0, right: 0, child: BusinessDetailCard(place: _selectedPlace!, isLoadingDetails: _isLoadingDetails, onClose: () => setState(() { _selectedPlace = null; _isLoadingDetails = false; }))),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String? category, String label, IconData icon) {
    final isSelected = _selectedCategory == category;
    return FilterChip(
      showCheckmark: false,
      avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.black54),
      label: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black)),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedCategory = category;
          if (selected) {
            _searchController.clear();
            final lat = _currentCameraPosition?.latitude ?? _lastSearchCenter?.latitude ?? _currentPosition?.latitude;
            final lng = _currentCameraPosition?.longitude ?? _lastSearchCenter?.longitude ?? _currentPosition?.longitude;
            if (lat != null && lng != null) _performSearch(lat, lng);
          }
        });
      },
      backgroundColor: Colors.white,
      selectedColor: Colors.indigoAccent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? Colors.indigoAccent : Colors.grey[300]!)),
      elevation: 2,
    );
  }
}

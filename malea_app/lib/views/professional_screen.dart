import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/places_service.dart';
import '../components/business_detail_card.dart';
import '../config/app_config.dart';

class ProfessionalScreen extends StatefulWidget {
  const ProfessionalScreen({super.key});

  @override
  State<ProfessionalScreen> createState() => _ProfessionalScreenState();
}

class _ProfessionalScreenState extends State<ProfessionalScreen> {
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
    'professional': 'Tout Pro',
    'doctor': 'Santé',
    'lawyer': 'Droit',
    'photographer': 'Créatif',
    'restaurant': 'Restauration',
    'gym': 'Sport',
    'beauty_salon': 'Beauté',
    'mechanic': 'Auto',
  };

  final PlacesService _placesService = PlacesService(
    apiKey: AppConfig.googlePlacesApiKey,
  );

  @override
  void initState() {
    super.initState();
    _selectedCategory = 'professional';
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
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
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
                              hintText: 'Chercher Médecin, Avocat, Photographe...',
                              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
                              prefixIcon: const Icon(Icons.work_outline_rounded, color: Colors.blueAccent),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onChanged: (val) { if (_selectedCategory != null) setState(() => _selectedCategory = null); },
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
                        _buildCategoryChip('professional', 'Tout Pro', Icons.explore_rounded),
                        const SizedBox(width: 8),
                        _buildCategoryChip('doctor', 'Médecins', Icons.medical_information_rounded),
                        const SizedBox(width: 8),
                        _buildCategoryChip('lawyer', 'Avocats', Icons.gavel_rounded),
                        const SizedBox(width: 8),
                        _buildCategoryChip('photographer', 'Photos', Icons.camera_alt_rounded),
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
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)), elevation: 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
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
      selectedColor: Colors.blueAccent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? Colors.blueAccent : Colors.grey[300]!)),
      elevation: 2,
    );
  }
}

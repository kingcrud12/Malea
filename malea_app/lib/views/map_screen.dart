import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../components/business_detail_card.dart';
import '../services/places_service.dart';
import '../config/app_config.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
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

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String? _selectedCategory;

  final Map<String, String> _categories = {
    'supermarket': 'Supermarchés',
    'bakery': 'Boulangeries',
  };

  // Use the API key provided by the user
  final PlacesService _placesService = PlacesService(
    apiKey: AppConfig.googlePlacesApiKey,
  );

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _checkLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError('Service de localisation désactivé.');
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError('Permissions de localisation refusées.');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showError('Les permissions sont définitivement refusées.');
      return;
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

      _mapController?.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(position.latitude, position.longitude),
        ),
      );

      _performSearch(position.latitude, position.longitude);
    } catch (e) {
      _showError('Erreur lors de la récupération de la position : $e');
    }
  }

  Future<void> _performSearch(double lat, double lng) async {
    final String query = _searchController.text.trim();
    
    if (!mounted) return;
    setState(() {
      _isLoading = _markers.isEmpty; 
      _lastSearchCenter = LatLng(lat, lng);
      _showSearchInAreaButton = false;
      _selectedPlace = null; // Close current card on new search
    });

    final places = await _placesService.searchNearby(
      lat, 
      lng, 
      query: query.isEmpty ? null : query,
      category: _selectedCategory,
    );
    
    if (!mounted) return;
    setState(() {
      // Clear markers for any custom search (keyword or category) to ensure precision
      if (query.isNotEmpty || _selectedCategory != null) {
        _markers.clear();
      }
      
      for (final place in places) {
        _markers.add(
          Marker(
            markerId: MarkerId(place.id),
            position: LatLng(place.lat, place.lng),
            onTap: () => _onMarkerTapped(place),
          ),
        );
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

    _mapController?.animateCamera(
      CameraUpdate.newLatLng(LatLng(place.lat, place.lng)),
    );

    if (place.phoneNumber == null && place.website == null) {
      try {
        final details = await _placesService.getPlaceDetails(place.id);
        if (mounted) {
          setState(() {
            _selectedPlace?.updateWithDetails(details);
            _isLoadingDetails = false;
          });
        }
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
      // Sensitivity increased: ~300m movement is enough to show the button
      final double latDiff = (position.target.latitude - _lastSearchCenter!.latitude).abs();
      final double lngDiff = (position.target.longitude - _lastSearchCenter!.longitude).abs();
      
      if (latDiff > 0.003 || lngDiff > 0.003) {
        if (!_showSearchInAreaButton) {
          setState(() => _showSearchInAreaButton = true);
        }
      } else {
        if (_showSearchInAreaButton) {
          setState(() => _showSearchInAreaButton = false);
        }
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    setState(() {
      _isLoading = false;
    });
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
            onTap: (_) {
              _searchFocusNode.unfocus();
              setState(() {
                _selectedPlace = null;
                _isLoadingDetails = false;
              });
            },
          ),
          
          // Functional Search Header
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
                      CircleAvatar(
                        backgroundColor: Colors.white,
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.black),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) {
                              // Use current camera position if available, fallback to last search center or current position
                              final double? searchLat = _currentCameraPosition?.latitude ?? _lastSearchCenter?.latitude ?? _currentPosition?.latitude;
                              final double? searchLng = _currentCameraPosition?.longitude ?? _lastSearchCenter?.longitude ?? _currentPosition?.longitude;
                              
                              if (searchLat != null && searchLng != null) {
                                _performSearch(searchLat, searchLng);
                                _searchFocusNode.unfocus();
                              }
                            },
                            decoration: InputDecoration(
                              hintText: 'Chercher un service, restaurant...',
                              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
                              prefixIcon: const Icon(Icons.search, color: Colors.black54),
                              suffixIcon: _searchController.text.isNotEmpty 
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded, size: 20),
                                    onPressed: () {
                                      _searchController.clear();
                                      final double? searchLat = _currentCameraPosition?.latitude ?? _lastSearchCenter?.latitude ?? _currentPosition?.latitude;
                                      final double? searchLng = _currentCameraPosition?.longitude ?? _lastSearchCenter?.longitude ?? _currentPosition?.longitude;
                                      if (searchLat != null && searchLng != null) {
                                        _performSearch(searchLat, searchLng);
                                      }
                                    },
                                  )
                                : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onChanged: (val) {
                              if (_selectedCategory != null) {
                                setState(() => _selectedCategory = null);
                              }
                              if (val.length < 2) setState(() {}); // Refresh suffix icon visibility
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Category Filters
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _buildCategoryChip(null, 'Tout', Icons.explore_rounded),
                        const SizedBox(width: 8),
                        _buildCategoryChip('supermarket', 'Supermarchés', Icons.shopping_cart_rounded),
                        const SizedBox(width: 8),
                        _buildCategoryChip('bakery', 'Boulangeries', Icons.bakery_dining_rounded),
                      ],
                    ),
                  ),
                ),
                
                // Search in this area button
                Visibility(
                  visible: _showSearchInAreaButton,
                  child: AnimatedOpacity(
                    opacity: _showSearchInAreaButton ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: ElevatedButton.icon(
                        onPressed: _showSearchInAreaButton && !_isLoading
                            ? () {
                                final double? searchLat = _currentCameraPosition?.latitude;
                                final double? searchLng = _currentCameraPosition?.longitude;
                                if (searchLat != null && searchLng != null) {
                                  _markers.clear(); // Visual feedback: clear markers immediately
                                  _performSearch(searchLat, searchLng);
                                }
                              }
                            : null,
                        icon: _isLoading 
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(
                          _isLoading ? 'Chargement...' : (_selectedCategory != null 
                              ? 'Rechercher ${_categories[_selectedCategory]!} ici'
                              : (_searchController.text.isEmpty ? 'Rechercher ici' : 'Chercher "${_searchController.text}" ici')),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          elevation: 8,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Colors.black)),
            
          // Detail Card
          if (_selectedPlace != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: BusinessDetailCard(
                place: _selectedPlace!,
                isLoadingDetails: _isLoadingDetails,
                onClose: () {
                  setState(() {
                    _selectedPlace = null;
                    _isLoadingDetails = false;
                  });
                },
              ),
            ),
        ],
      ),
      floatingActionButton: _selectedPlace == null ? FloatingActionButton(
        onPressed: _getCurrentLocation,
        backgroundColor: Colors.white,
        child: const Icon(Icons.my_location, color: Colors.black),
      ) : null,
    );
  }

  Widget _buildCategoryChip(String? category, String label, IconData icon) {
    final bool isSelected = _selectedCategory == category;
    return FilterChip(
      showCheckmark: false,
      avatar: Icon(
        icon, 
        size: 16, 
        color: isSelected ? Colors.white : Colors.black54
      ),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.black,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedCategory = category;
          if (selected) {
            _searchController.clear();
            _searchFocusNode.unfocus();
            
            final double? searchLat = _currentCameraPosition?.latitude ?? _lastSearchCenter?.latitude ?? _currentPosition?.latitude;
            final double? searchLng = _currentCameraPosition?.longitude ?? _lastSearchCenter?.longitude ?? _currentPosition?.longitude;
            
            if (searchLat != null && searchLng != null) {
              _performSearch(searchLat, searchLng);
            }
          }
        });
      },
      backgroundColor: Colors.white,
      selectedColor: Colors.black,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? Colors.black : Colors.grey[300]!,
          width: 1,
        ),
      ),
      elevation: 2,
      pressElevation: 4,
    );
  }
}

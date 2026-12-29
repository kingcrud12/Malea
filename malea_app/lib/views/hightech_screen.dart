import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/places_service.dart';
import '../config/app_config.dart';
import '../components/business_detail_card.dart';

class HighTechScreen extends StatefulWidget {
  const HighTechScreen({super.key});

  @override
  State<HighTechScreen> createState() => _HighTechScreenState();
}

class _HighTechScreenState extends State<HighTechScreen> {
  static const CameraPosition _kInitialPosition = CameraPosition(
    target: LatLng(48.8566, 2.3522), // Paris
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
    'hightech': 'High Tech',
    'electronics': 'Électronique',
    'home_appliances': 'Électroménager',
  };

  final PlacesService _placesService = PlacesService(
    apiKey: AppConfig.googlePlacesApiKey,
  );

  Future<void> _fetchPlaces() async {
    final position = await Geolocator.getCurrentPosition();
    final places = await _placesService.searchNearby(
      position.latitude,
      position.longitude,
      category: 'hightech',
    );
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedCategory = 'hightech'; // Default for this screen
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
      _showError('Erreur position : $e');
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

    final places = await _placesService.searchNearby(
      lat, 
      lng, 
      query: query.isEmpty ? null : query,
      category: _selectedCategory,
    );
    
    if (!mounted) return;
    setState(() {
      if (query.isNotEmpty || _selectedCategory != null) {
        _markers.clear();
      }
      
      for (final place in places) {
        _markers.add(
          Marker(
            markerId: MarkerId(place.id),
            position: LatLng(place.lat, place.lng),
            onTap: () => _onMarkerTapped(place),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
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
    setState(() => _isLoading = false);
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
                                color: Colors.black.withOpacity(0.12),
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
                              final double? searchLat = _currentCameraPosition?.latitude ?? _lastSearchCenter?.latitude ?? _currentPosition?.latitude;
                              final double? searchLng = _currentCameraPosition?.longitude ?? _lastSearchCenter?.longitude ?? _currentPosition?.longitude;
                              if (searchLat != null && searchLng != null) {
                                _performSearch(searchLat, searchLng);
                                _searchFocusNode.unfocus();
                              }
                            },
                            decoration: InputDecoration(
                              hintText: 'Chercher Fnac, Darty, Apple...',
                              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
                              prefixIcon: const Icon(Icons.computer_rounded, color: Colors.blueAccent),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onChanged: (val) {
                              if (_selectedCategory != null) {
                                setState(() => _selectedCategory = null);
                              }
                            },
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
                        _buildCategoryChip('hightech', 'Tout Tech', Icons.devices_other_rounded),
                        const SizedBox(width: 8),
                        _buildCategoryChip('electronics', 'Électronique', Icons.smartphone_rounded),
                        const SizedBox(width: 8),
                        _buildCategoryChip('home_appliances', 'Électroménager', Icons.kitchen_rounded),
                      ],
                    ),
                  ),
                ),
                
                Visibility(
                  visible: _showSearchInAreaButton,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: ElevatedButton.icon(
                      onPressed: _showSearchInAreaButton && !_isLoading
                          ? () {
                              final double? searchLat = _currentCameraPosition?.latitude;
                              final double? searchLng = _currentCameraPosition?.longitude;
                              if (searchLat != null && searchLng != null) {
                                _markers.clear();
                                _performSearch(searchLat, searchLng);
                              }
                            }
                          : null,
                      icon: _isLoading 
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(_isLoading ? 'Chargement...' : 'Rechercher ici'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        elevation: 8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
            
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
        child: const Icon(Icons.my_location, color: Colors.blueAccent),
      ) : null,
    );
  }

  Widget _buildCategoryChip(String? category, String label, IconData icon) {
    final bool isSelected = _selectedCategory == category;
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
            _searchFocusNode.unfocus();
            final double? searchLat = _currentCameraPosition?.latitude ?? _lastSearchCenter?.latitude ?? _currentPosition?.latitude;
            final double? searchLng = _currentCameraPosition?.longitude ?? _lastSearchCenter?.longitude ?? _currentPosition?.longitude;
            if (searchLat != null && searchLng != null) _performSearch(searchLat, searchLng);
          }
        });
      },
      backgroundColor: Colors.white,
      selectedColor: Colors.blueAccent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: isSelected ? Colors.blueAccent : Colors.grey[300]!),
      ),
      elevation: 2,
    );
  }
}

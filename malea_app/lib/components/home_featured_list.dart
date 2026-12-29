import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../views/map_screen.dart';
import '../views/hightech_screen.dart';
import '../views/mode_screen.dart';
import '../views/beauty_screen.dart';
import '../views/professional_screen.dart';
import '../views/restaurant_screen.dart';
import '../views/leisure_screen.dart';
import '../views/accommodation_screen.dart';

class HomeFeaturedList extends StatelessWidget {
  const HomeFeaturedList({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 220,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1542838132-92c53300491e?q=80&w=1000&auto=format&fit=crop',
                title: 'Alimentaire',
                catchyText: 'Un petit creux ?',
                destination: const MapScreen(),
              ),
              const SizedBox(width: 16),
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1498049794561-7780e7231661?q=80&w=1000&auto=format&fit=crop',
                title: 'High Tech',
                catchyText: 'Besoin d\'un chargeur ?',
                destination: const HighTechScreen(),
              ),
              const SizedBox(width: 16),
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1483985988355-763728e1935b?q=80&w=1000&auto=format&fit=crop',
                title: 'Mode',
                catchyText: 'Affirmez votre style !',
                destination: const ModeScreen(),
              ),
              const SizedBox(width: 16),
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1522335789203-aabd1fc54bc9?q=80&w=1000&auto=format&fit=crop',
                title: 'Beauté & Santé',
                catchyText: 'Rayonnez de santé !',
                destination: const BeautyScreen(),
              ),
              const SizedBox(width: 16),
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1497366216548-37526070297c?q=80&w=1000&auto=format&fit=crop',
                title: 'Professionnel',
                catchyText: 'Allo Docteur !',
                destination: const ProfessionalScreen(),
              ),
              const SizedBox(width: 16),
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1514933651103-005eec06c04b?q=80&w=1000&auto=format&fit=crop',
                title: 'Restaurants',
                catchyText: 'À table !',
                destination: const RestaurantScreen(),
              ),
              const SizedBox(width: 16),
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1566073771259-6a8506099945?q=80&w=1000&auto=format&fit=crop',
                title: 'Logement',
                catchyText: 'Dormir comme un roi ?',
                destination: const AccommodationScreen(),
              ),
              const SizedBox(width: 16),
              _FeaturedCard(
                imageUrl:
                    'https://images.unsplash.com/photo-1518310383802-640c2de311b2?q=80&w=1000&auto=format&fit=crop',
                title: 'Sports et Loisirs',
                catchyText: 'Besoin de vous amuser ?',
                destination: const LeisureScreen(),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeaturedCard extends StatefulWidget {
  final String imageUrl;
  final String title;
  final String catchyText;
  final Widget? destination;

  const _FeaturedCard({
    required this.imageUrl,
    required this.title,
    required this.catchyText,
    this.destination,
  });

  @override
  State<_FeaturedCard> createState() => _FeaturedCardState();
}

class _FeaturedCardState extends State<_FeaturedCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  Timer? _timer;
  bool _showFront = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Initial random delay to avoid all cards flipping at the same time
    final randomDelay = Random().nextInt(5000);
    Future.delayed(Duration(milliseconds: randomDelay), () {
      if (mounted) {
        _startTimer();
      }
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        if (_showFront) {
          _controller.forward();
        } else {
          _controller.reverse();
        }
        _showFront = !_showFront;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final angle = _animation.value * pi;
        return Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // perspective
            ..rotateY(angle),
          alignment: Alignment.center,
          child: angle < pi / 2
              ? _buildFront()
              : Transform(
                  transform: Matrix4.identity()..rotateY(pi),
                  alignment: Alignment.center,
                  child: _buildBack(),
                ),
        );
      },
    );
  }

  Widget _buildFront() {
    return Container(
      width: 180,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: _onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Image.network(
                  widget.imageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                        color: Colors.black12,
                        strokeWidth: 2,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[100],
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.wifi_off_rounded, color: Colors.grey[400], size: 32),
                          const SizedBox(height: 8),
                          const Text(
                            'Oups ! Votre téléphone n\'est pas connecté à Internet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 10, color: Colors.grey),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      width: 180,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: _onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                widget.imageUrl,
                fit: BoxFit.cover,
                color: Colors.black.withOpacity(0.65),
                colorBlendMode: BlendMode.darken,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.white24, strokeWidth: 2),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.black,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.wifi_off_rounded, color: Colors.grey[800], size: 40),
                        const SizedBox(height: 12),
                        const Text(
                          'Votre téléphone n\'est pas connecté à Internet. Veuillez vous connecter pour profiter des services Maléa.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white38,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    widget.catchyText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      shadows: [
                        Shadow(blurRadius: 10, color: Colors.black45, offset: Offset(0, 2)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onTap() {
    if (widget.destination != null) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(builder: (context) => widget.destination!),
      );
    }
  }
}

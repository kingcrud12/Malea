import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../components/home_search_bar.dart';
import '../components/search_category_tile.dart';
import 'account_screen.dart';
import 'notifications_screen.dart';
import 'map_screen.dart';
import 'hightech_screen.dart';
import 'mode_screen.dart';
import 'beauty_screen.dart';
import 'professional_screen.dart';
import 'restaurant_screen.dart';
import 'leisure_screen.dart';
import 'accommodation_screen.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Recherche',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Colors.black,
            letterSpacing: -1,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationsScreen()),
              );
            },
            icon: const Icon(Icons.notifications_none_outlined, color: Colors.black),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const AccountScreen()),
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
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const HomeSearchBar(),
            const SizedBox(height: 24),
            SearchCategoryTile(
              title: 'Alimentaire',
              icon: Icons.shopping_basket_outlined,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const MapScreen()),
                );
              },
            ),
            SearchCategoryTile(
              title: 'High-Tech',
              icon: Icons.headphones_outlined,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const HighTechScreen()),
                );
              },
            ),
            SearchCategoryTile(
              title: 'Mode',
              icon: Icons.checkroom_outlined,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const ModeScreen()),
                );
              },
            ),
            SearchCategoryTile(
              title: 'Beauté & Santé',
              icon: Icons.brush_outlined,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const BeautyScreen()),
                );
              },
            ),
            SearchCategoryTile(
              title: 'Logement',
              icon: Icons.hotel_class_outlined,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const AccommodationScreen()),
                );
              },
            ),
            SearchCategoryTile(
              title: 'Professionnel',
              icon: Icons.work_outline,
              iconColor: Colors.blueAccent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const ProfessionalScreen()),
                );
              },
            ),
            SearchCategoryTile(
              title: 'Restaurants',
              icon: Icons.restaurant,
              iconColor: Colors.orangeAccent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const RestaurantScreen()),
                );
              },
            ),
            SearchCategoryTile(
              title: 'Sports et Loisirs',
              icon: Icons.sports_esports_outlined,
              iconColor: Colors.indigoAccent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const LeisureScreen()),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

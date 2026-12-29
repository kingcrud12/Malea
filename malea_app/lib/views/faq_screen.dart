import 'package:flutter/material.dart';
import 'faq_detail_screen.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  int _depth = 0; // 0: Collections, 1: Categories, 2: Articles

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _depth > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
                onPressed: () => setState(() => _depth--),
              )
            : null,
        actions: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, color: Colors.black, size: 24),
          ),
          const SizedBox(width: 8),
        ],
        centerTitle: true,
        title: const Text(
          'Aide',
          style: TextStyle(
            color: Colors.black,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Stack(
        children: [
          _buildBody(),
          // Barre de recherche "trouver une réponse" en bas
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
                border: Border.all(color: Colors.grey[100]!),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search, color: Colors.black54),
                  SizedBox(width: 12),
                  Text(
                    'Trouver une réponse',
                    style: TextStyle(color: Colors.black54, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_depth) {
      case 0:
        return _buildLevel(
          header: '1 collection',
          items: [
            _FaqItemData(title: 'Questions sur Malea', subtitle: '15 articles'),
          ],
        );
      case 1:
        return _buildLevel(
          header: 'Questions sur Malea',
          subheader: '15 articles',
          items: [
            _FaqItemData(title: 'Informations générales', subtitle: 'Fonctionnement de Malea', detailCount: '8 articles'),
          ],
        );
      case 2:
        return _buildLevel(
          header: 'Informations générales',
          subheader: 'Fonctionnement de Malea',
          detailCount: '8 articles',
          items: [
            _FaqItemData(title: 'Malea comment ça marche ?', isArticle: true, content: 'Malea est votre assistant personnel pour explorer les meilleurs commerces, professionnels et boutiques. Sélectionnez une catégorie, découvrez les établissements et laissez-vous guider grâce à notre calcul d\'itinéraire intelligent. ✨'),
            _FaqItemData(title: 'Qui peut utiliser Malea ?', isArticle: true, content: 'Tout le monde ! Malea est conçue pour les locaux à la recherche de nouveaux services comme pour les voyageurs souhaitant explorer la ville en toute simplicité. 🌍'),
            _FaqItemData(title: 'Où trouver les conditions générales ?', isArticle: true, content: 'Vous pouvez consulter les CGU directement depuis votre profil dans la section "Documents légaux" ou sur notre site web officiel. 📜'),
          ],
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildLevel({
    required String header,
    String? subheader,
    String? detailCount,
    required List<_FaqItemData> items,
  }) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          header,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        if (subheader != null) ...[
          const SizedBox(height: 8),
          Text(
            subheader,
            style: TextStyle(color: Colors.grey[500], fontSize: 15),
          ),
        ],
        if (detailCount != null) ...[
          const SizedBox(height: 16),
          Text(
            detailCount,
            style: TextStyle(color: Colors.grey[400], fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
        const SizedBox(height: 24),
        ...items.map((item) => _buildTile(item)),
        const SizedBox(height: 100), // Pour ne pas être caché par la barre de recherche
      ],
    );
  }

  Widget _buildTile(_FaqItemData item) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            item.title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.black),
          ),
          subtitle: item.subtitle != null
              ? Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    item.subtitle!,
                    style: TextStyle(color: Colors.grey[500], fontSize: 14),
                  ),
                )
              : null,
          trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.black87),
          onTap: () {
            if (item.isArticle) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FaqDetailScreen(title: item.title, content: item.content ?? ''),
                ),
              );
            } else {
              setState(() => _depth++);
            }
          },
        ),
        Divider(color: Colors.grey[100], height: 1),
      ],
    );
  }
}

class _FaqItemData {
  final String title;
  final String? subtitle;
  final String? detailCount;
  final bool isArticle;
  final String? content;

  _FaqItemData({
    required this.title,
    this.subtitle,
    this.detailCount,
    this.isArticle = false,
    this.content,
  });
}

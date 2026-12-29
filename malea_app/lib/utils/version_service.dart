import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppVersionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<Map<String, dynamic>?> getUpdateConfig() async {
    try {
      final doc = await _firestore.collection('config').doc('app_config').get();
      if (doc.exists) {
        return doc.data();
      }
    } catch (e) {
      print('Error fetching app config: $e');
    }
    return null;
  }

  static Future<bool> isUpdateRequired() async {
    final config = await getUpdateConfig();
    if (config == null || config['min_version'] == null) return false;

    final packageInfo = await PackageInfo.fromPlatform();
    final String currentVersion = packageInfo.version; // e.g., "1.0.0"
    final String minRequiredVersion = config['min_version']; // e.g., "1.0.1"

    return _compareVersion(currentVersion, minRequiredVersion) < 0;
  }

  /// Compares two semantic version strings.
  /// Returns 0 if equal, -1 if v1 < v2, 1 if v1 > v2.
  static int _compareVersion(String v1, String v2) {
    List<int> v1Parts = v1.split('.').map(int.parse).toList();
    List<int> v2Parts = v2.split('.').map(int.parse).toList();

    for (int i = 0; i < 3; i++) {
      int p1 = i < v1Parts.length ? v1Parts[i] : 0;
      int p2 = i < v2Parts.length ? v2Parts[i] : 0;
      if (p1 < p2) return -1;
      if (p1 > p2) return 1;
    }
    return 0;
  }
}

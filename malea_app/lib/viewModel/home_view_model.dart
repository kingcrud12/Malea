import 'package:flutter/foundation.dart';

class HomeViewModel extends ChangeNotifier {
  String _searchQuery = '';
  bool _isConnectingBank = true;
  final int _pendingSetupTasks = 1;

  int _currentTabIndex = 0;

  String get searchQuery => _searchQuery;
  bool get isConnectingBank => _isConnectingBank;
  int get pendingSetupTasks => _pendingSetupTasks;
  int get currentTabIndex => _currentTabIndex;

  void updateTabIndex(int index) {
    _currentTabIndex = index;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void dismissBankAlert() {
    _isConnectingBank = false;
    notifyListeners();
  }
}

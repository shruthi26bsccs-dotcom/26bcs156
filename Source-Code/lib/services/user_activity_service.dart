import 'package:shared_preferences/shared_preferences.dart';

/// Persists recently opened files, favourite files, and recent searches
/// strictly on the device using [SharedPreferences].
class UserActivityService {
  static const String _recentFilesKey = 'secondbrain_recent_files_v1';
  static const String _favoritesKey = 'secondbrain_favorite_files_v1';
  static const String _recentSearchesKey = 'secondbrain_recent_searches_v1';

  static const int maxRecentFiles = 20;
  static const int maxRecentSearches = 15;

  // --- Recently Opened Files ---

  Future<List<String>> getRecentFileIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentFilesKey) ?? [];
  }

  Future<List<String>> recordOpenedFile(String fileId) async {
    final id = fileId.trim();
    if (id.isEmpty) return getRecentFileIds();
    final prefs = await SharedPreferences.getInstance();
    final current = List<String>.from(prefs.getStringList(_recentFilesKey) ?? []);
    current.remove(id);
    current.insert(0, id);
    if (current.length > maxRecentFiles) {
      current.removeRange(maxRecentFiles, current.length);
    }
    await prefs.setStringList(_recentFilesKey, current);
    return current;
  }

  // --- Favourite Files ---

  Future<List<String>> getFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_favoritesKey) ?? [];
  }

  Future<bool> isFavorite(String fileId) async {
    final favorites = await getFavoriteIds();
    return favorites.contains(fileId);
  }

  Future<List<String>> toggleFavorite(String fileId) async {
    final id = fileId.trim();
    if (id.isEmpty) return getFavoriteIds();
    final prefs = await SharedPreferences.getInstance();
    final current = List<String>.from(prefs.getStringList(_favoritesKey) ?? []);
    if (current.contains(id)) {
      current.remove(id);
    } else {
      current.insert(0, id);
    }
    await prefs.setStringList(_favoritesKey, current);
    return current;
  }

  // --- Recent Searches ---

  Future<List<String>> getRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentSearchesKey) ?? [];
  }

  Future<List<String>> recordSearchQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return getRecentSearches();
    final prefs = await SharedPreferences.getInstance();
    final current =
        List<String>.from(prefs.getStringList(_recentSearchesKey) ?? []);
    current.removeWhere((q) => q.toLowerCase() == trimmed.toLowerCase());
    current.insert(0, trimmed);
    if (current.length > maxRecentSearches) {
      current.removeRange(maxRecentSearches, current.length);
    }
    await prefs.setStringList(_recentSearchesKey, current);
    return current;
  }

  Future<void> clearRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentSearchesKey);
  }
}

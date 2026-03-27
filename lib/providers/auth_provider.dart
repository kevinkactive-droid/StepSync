import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/database_service.dart';
import 'walk_provider.dart';

class AuthProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  bool _isAuthenticated = false;
  String? _userEmail;

  bool get isAuthenticated => _isAuthenticated;
  String? get userEmail => _userEmail;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isAuthenticated = prefs.getBool('is_authenticated') ?? false;
    _userEmail = prefs.getString('user_email');
    notifyListeners();
  }

  Future<bool> login(String email, String password, {bool rememberMe = true}) async {
    debugPrint('Attempting login for: $email');
    final user = await _dbService.getUser(email);
    if (user == null) {
      debugPrint('Login failed: User not found in database.');
      return false;
    }
    
    if (user['password'] == password) {
      debugPrint('Login successful for: $email');
      final prefs = await SharedPreferences.getInstance();
      if (rememberMe) {
        await prefs.setBool('is_authenticated', true);
        await prefs.setString('user_email', email);
      } else {
        await prefs.setBool('is_authenticated', false);
        await prefs.remove('user_email');
      }
      _isAuthenticated = true;
      _userEmail = email;
      notifyListeners();
      return true;
    } else {
      debugPrint('Login failed: Incorrect password.');
      return false;
    }
  }

  Future<bool> register(String email, String password) async {
    final existingUser = await _dbService.getUser(email);
    if (existingUser == null) {
      await _dbService.saveUser(email, password);
      return true;
    }
    return false;
  }

  Future<void> logout(WalkProvider walkProvider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_authenticated', false);
    await prefs.remove('user_email');
    _isAuthenticated = false;
    _userEmail = null;
    await walkProvider.setActiveUser(null);
    
    notifyListeners();
  }
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/security_utils.dart';
import '../models/user_model.dart';
import '../repositories/user_repository.dart';

enum AuthState { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final UserRepository _userRepository;

  AuthState _state = AuthState.initial;
  UserModel? _currentUser;
  String? _errorMessage;

  AuthState get state => _state;
  UserModel? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _state == AuthState.authenticated;
  int? get currentUserId => _currentUser?.id;

  AuthProvider({UserRepository? userRepository})
      : _userRepository = userRepository ?? UserRepository() {
    _checkExistingSession();
  }

  Future<void> _checkExistingSession() async {
    _setState(AuthState.loading);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(AppConstants.prefKeyLoggedInUserId);
      if (userId != null) {
        final user = await _userRepository.getUserById(userId);
        if (user != null) {
          _currentUser = user;
          _setState(AuthState.authenticated);
          return;
        }
      }
      _setState(AuthState.unauthenticated);
    } catch (e) {
      _setState(AuthState.unauthenticated);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    _setState(AuthState.loading);
    _errorMessage = null;

    try {
      // Check if email already exists
      if (await _userRepository.emailExists(email.toLowerCase().trim())) {
        _errorMessage = 'An account with this email already exists.';
        _setState(AuthState.unauthenticated);
        return false;
      }

      final user = UserModel(
        name: name.trim(),
        email: email.toLowerCase().trim(),
        passwordHash: SecurityUtils.hashPassword(password),
        phone: phone?.trim(),
      );

      final id = await _userRepository.createUser(user);
      _currentUser = user.copyWith(id: id);
      await _saveSession(id);
      _setState(AuthState.authenticated);
      return true;
    } catch (e) {
      _errorMessage = 'Registration failed. Please try again.';
      _setState(AuthState.unauthenticated);
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setState(AuthState.loading);
    _errorMessage = null;

    try {
      final user = await _userRepository.getUserByEmail(
        email.toLowerCase().trim(),
      );

      if (user == null) {
        _errorMessage = 'No account found with this email.';
        _setState(AuthState.unauthenticated);
        return false;
      }

      if (!SecurityUtils.verifyPassword(password, user.passwordHash)) {
        _errorMessage = 'Incorrect password.';
        _setState(AuthState.unauthenticated);
        return false;
      }

      _currentUser = user;
      await _saveSession(user.id!);
      _setState(AuthState.authenticated);
      return true;
    } catch (e) {
      _errorMessage = 'Login failed. Please try again.';
      _setState(AuthState.unauthenticated);
      return false;
    }
  }

  Future<bool> updateProfile(UserModel updatedUser) async {
    try {
      await _userRepository.updateUser(updatedUser);
      _currentUser = updatedUser;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefKeyLoggedInUserId);
    _currentUser = null;
    _setState(AuthState.unauthenticated);
  }

  Future<void> _saveSession(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.prefKeyLoggedInUserId, userId);
  }

  void _setState(AuthState state) {
    _state = state;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

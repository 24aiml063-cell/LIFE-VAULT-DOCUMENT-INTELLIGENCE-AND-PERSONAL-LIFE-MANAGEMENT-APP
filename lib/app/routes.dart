import 'package:flutter/material.dart';

import '../features/authentication/screens/splash_screen.dart';
import '../features/authentication/screens/onboarding_screen.dart';
import '../features/authentication/screens/login_screen.dart';
import '../features/authentication/screens/register_screen.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/documents/screens/document_list_screen.dart';
import '../features/documents/screens/document_categories_screen.dart';
import '../features/documents/screens/add_document_screen.dart';
import '../features/documents/screens/edit_document_screen.dart';
import '../features/documents/screens/document_detail_screen.dart';
import '../features/reminders/screens/reminder_dashboard_screen.dart';
import '../features/reminders/screens/add_reminder_screen.dart';
import '../features/life_manager/screens/life_manager_screen.dart';
import '../features/life_manager/screens/task_management_screen.dart';
import '../features/life_manager/screens/important_dates_screen.dart';
import '../features/life_manager/screens/notes_screen.dart';
import '../features/ai_assistant/screens/ai_assistant_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/profile/screens/edit_profile_screen.dart';
import '../features/profile/screens/settings_screen.dart';
import '../features/profile/screens/about_screen.dart';
import '../core/widgets/main_navigation.dart';
import '../models/document_model.dart';
import '../models/reminder_model.dart';

class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String documents = '/documents';
  static const String documentCategories = '/document-categories';
  static const String addDocument = '/add-document';
  static const String editDocument = '/edit-document';
  static const String documentDetail = '/document-detail';
  static const String reminders = '/reminders';
  static const String addReminder = '/add-reminder';
  static const String lifeManager = '/life-manager';
  static const String tasks = '/tasks';
  static const String importantDates = '/important-dates';
  static const String notes = '/notes';
  static const String aiAssistant = '/ai-assistant';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String settings = '/settings';
  static const String about = '/about';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _buildRoute(const SplashScreen(), settings);
      case onboarding:
        return _buildRoute(const OnboardingScreen(), settings);
      case login:
        return _buildRoute(const LoginScreen(), settings);
      case register:
        return _buildRoute(const RegisterScreen(), settings);
      case home:
        return _buildRoute(const MainNavigation(), settings);
      case addDocument:
        return _buildRoute(const AddDocumentScreen(), settings);
      case editDocument:
        final doc = settings.arguments as DocumentModel;
        return _buildRoute(EditDocumentScreen(document: doc), settings);
      case documentDetail:
        final doc = settings.arguments as DocumentModel;
        return _buildRoute(DocumentDetailScreen(document: doc), settings);
      case documentCategories:
        return _buildRoute(const DocumentCategoriesScreen(), settings);
      case addReminder:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(AddReminderScreen(initialArgs: args), settings);
      case lifeManager:
        return _buildRoute(const LifeManagerScreen(), settings);
      case tasks:
        return _buildRoute(const TaskManagementScreen(), settings);
      case importantDates:
        return _buildRoute(const ImportantDatesScreen(), settings);
      case notes:
        return _buildRoute(const NotesScreen(), settings);
      case aiAssistant:
        return _buildRoute(const AiAssistantScreen(), settings);
      case editProfile:
        return _buildRoute(const EditProfileScreen(), settings);
      case AppRoutes.settings:
        return _buildRoute(const SettingsScreen(), settings);
      case about:
        return _buildRoute(const AboutScreen(), settings);
      default:
        return _buildRoute(const SplashScreen(), settings);
    }
  }

  static PageRouteBuilder _buildRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
          child: child,
        );
      },
      transitionDuration: const Duration(milliseconds: 220),
    );
  }
}

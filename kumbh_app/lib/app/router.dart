import 'package:flutter/material.dart';
import 'package:kumbh_app/features/home/presentation/home_screen.dart';
import 'package:kumbh_app/features/splash/presentation/splash_screen.dart';
import 'package:kumbh_app/features/language/presentation/language_selection_screen.dart';
import 'package:kumbh_app/features/chat/presentation/chat_screen.dart';
import 'package:kumbh_app/features/events/presentation/events_screen.dart';
import 'package:kumbh_app/features/announcements/presentation/announcements_screen.dart';
import 'package:kumbh_app/features/more/presentation/placeholder_content_screen.dart';
import 'package:kumbh_app/features/emergency/presentation/emergency_screen.dart';
import 'package:kumbh_app/features/plan/presentation/plan_my_visit_screen.dart';
import 'package:kumbh_app/features/plan/presentation/travel_plan_screen.dart';
import 'package:kumbh_app/features/more/presentation/all_reports_screen.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case '/language':
        return MaterialPageRoute(
            builder: (_) => const LanguageSelectionScreen());
      case '/language_selected':
        final lang = settings.arguments as String? ?? 'English';
        return MaterialPageRoute(
            builder: (_) => LanguageSelectedScreen(selectedLanguage: lang));
      case '/home':
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case '/chat':
        return MaterialPageRoute(builder: (_) => const ChatScreen());
      case '/plan':
      case '/plan_my_visit':
        return MaterialPageRoute(builder: (_) => const PlanMyVisitScreen());
      case '/travel_plan':
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
            builder: (_) => TravelPlanScreen(planData: args));
      case '/events':
        return MaterialPageRoute(builder: (_) => const EventsScreen());
      case '/announcements':
        return MaterialPageRoute(builder: (_) => const AnnouncementsScreen());
      case '/all_reports':
        return MaterialPageRoute(builder: (_) => const AllReportsScreen());
      case '/sos':
      case '/emergency':
        return MaterialPageRoute(builder: (_) => const EmergencyScreen());
      case '/content':
        final title = settings.arguments as String? ?? 'Content';
        return MaterialPageRoute(
            builder: (_) => PlaceholderContentScreen(title: title));
      case '/details':
        final args = settings.arguments;
        String title = 'Details';
        String description = 'Content Description Page';
        String? subtitle;
        if (args is Map) {
          title = args['title'] as String? ?? title;
          description = args['description'] as String? ?? description;
          subtitle = args['subtitle'] as String?;
        } else if (args is String) {
          title = args;
        }
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (subtitle != null) ...[
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 16, color: Colors.grey)),
                    const SizedBox(height: 12),
                  ],
                  Text(description,
                      style: const TextStyle(fontSize: 15, height: 1.5)),
                ],
              ),
            ),
          ),
        );
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}

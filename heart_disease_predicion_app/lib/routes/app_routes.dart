import 'package:get/get.dart';

import '../screens/input_screen.dart';
import '../screens/welcome_screen.dart';

class AppRoutes {
  static const welcomeScreen = '/welcomeScreen';
  static const inputScreen = '/inputScreen';

  static final List<GetPage<dynamic>> routes = <GetPage<dynamic>>[
    GetPage<dynamic>(name: welcomeScreen, page: () => const WelcomeScreen()),
    GetPage<dynamic>(name: inputScreen, page: () => const InputScreen()),
  ];
}

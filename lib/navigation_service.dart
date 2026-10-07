import 'package:flutter/material.dart';

class NavigationService {
  const NavigationService._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static Future<dynamic> navigateTo(Widget page) {
    final state = navigatorKey.currentState;
    if (state == null) return Future.value(null);
    return state.push(
      MaterialPageRoute(builder: (context) => page),
    );
  }
}

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppIconOption {
  const AppIconOption({required this.id, required this.assetPath});

  final String id;
  final String assetPath;
}

/// Controls Android launcher aliases and remembers the icon selected in Settings.
/// iOS and desktop keep the normal launcher icon because they do not support the
/// Android component-alias mechanism used here.
class AppIconService {
  AppIconService._();

  static const _preferenceKey = 'selected_app_icon';
  static const _channel = MethodChannel('com.samirkahlawy.moamenpro/app_icon');

  static const options = <AppIconOption>[
    AppIconOption(
      id: 'icon_1',
      assetPath: 'assets/app_icons/5852867778577110715_121.jpg',
    ),
    AppIconOption(
      id: 'icon_2',
      assetPath: 'assets/app_icons/5852867778577110716_121.jpg',
    ),
    AppIconOption(
      id: 'icon_3',
      assetPath: 'assets/app_icons/5852867778577110717_121.jpg',
    ),
    AppIconOption(
      id: 'icon_4',
      assetPath: 'assets/app_icons/5852867778577110718_121.jpg',
    ),
    AppIconOption(
      id: 'icon_5',
      assetPath: 'assets/app_icons/5852867778577110719_121.jpg',
    ),
    AppIconOption(
      id: 'icon_6',
      assetPath: 'assets/app_icons/5852867778577110721_121.jpg',
    ),
    AppIconOption(id: 'icon_7', assetPath: 'assets/app_icons/ornate_icon_7.webp'),
    AppIconOption(id: 'icon_8', assetPath: 'assets/app_icons/ornate_icon_8.webp'),
    AppIconOption(id: 'icon_9', assetPath: 'assets/app_icons/ornate_icon_9.webp'),
    AppIconOption(id: 'icon_10', assetPath: 'assets/app_icons/ornate_icon_10.webp'),
  ];

  static Future<String> selectedId() async {
    final prefs = await SharedPreferences.getInstance();
    final selected = prefs.getString(_preferenceKey);
    return options.any((option) => option.id == selected)
        ? selected!
        : options.first.id;
  }

  static Future<bool> select(String id) async {
    if (!options.any((option) => option.id == id)) return false;
    if (!Platform.isAndroid) return false;
    final changed = await _channel.invokeMethod<bool>('setIcon', {'id': id});
    if (changed != true) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_preferenceKey, id);
    return true;
  }
}

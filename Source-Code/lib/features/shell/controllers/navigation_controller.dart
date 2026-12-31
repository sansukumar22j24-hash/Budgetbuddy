import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_tab.dart';

/// Tracks the active bottom-navigation tab across the authenticated shell.
final navigationControllerProvider =
    NotifierProvider<NavigationController, AppTab>(NavigationController.new);

class NavigationController extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.home;

  void selectTab(AppTab tab) {
    if (state != tab) {
      state = tab;
    }
  }

  /// Handles Android back presses by returning to Home before exiting the app.
  ///
  /// Returns `true` when the press was consumed by switching back to Home.
  bool handleBackPress() {
    if (state != AppTab.home) {
      state = AppTab.home;
      return true;
    }
    return false;
  }

  void reset() {
    state = AppTab.home;
  }
}

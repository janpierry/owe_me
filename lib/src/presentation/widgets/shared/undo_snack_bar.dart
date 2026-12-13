import 'dart:async';

import 'package:flutter/material.dart';
import 'package:owe_me/src/presentation/navigation/app_route_observer.dart';

/// The snackbar that confirms a change with "Desfazer" (`HomeConfirmado`,
/// `RegistroExcluido`; `docs/design/proposta.md` §7.1).
///
/// It belongs to the screen it was shown from, which undoes the change and
/// refreshes itself: it closes as soon as the user leaves that screen, when
/// another opens over it or it closes. Otherwise it would follow them to the
/// next screen, which "Desfazer" wouldn't refresh. It hears of that through
/// [appRouteObserver], so that observer must be on the navigator (`App`
/// puts it there).
abstract final class UndoSnackBar {
  /// How long a snackbar with "Desfazer" stays: twice the usual, which was
  /// easy to miss before reaching the button. The favorites' snackbars in
  /// the record flow use it too.
  static const duration = Duration(seconds: 8);

  /// Shows [message], replacing the snackbar on screen. "Desfazer" calls
  /// [onUndo].
  static void show(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final route = ModalRoute.of(context);
    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        // A snackbar with an action would otherwise stay until tapped. A
        // screen reader user still gets that, to have time to reach
        // "Desfazer".
        persist: MediaQuery.accessibleNavigationOf(context),
        action: SnackBarAction(label: 'Desfazer', onPressed: onUndo),
      ),
    );
    if (route == null) return;

    final watcher = _ScreenLeaveWatcher(onLeave: controller.close);
    appRouteObserver.subscribe(watcher, route);
    controller.closed.whenComplete(watcher.stop);
  }
}

/// Calls [onLeave] once, the first time the user leaves the screen it is
/// subscribed to, unless [stop] came first.
class _ScreenLeaveWatcher with RouteAware {
  final VoidCallback onLeave;
  bool _watching = true;

  _ScreenLeaveWatcher({required this.onLeave});

  @override
  void didPushNext() => _leave();

  @override
  void didPop() => _leave();

  void _leave() {
    if (!_watching) return;
    _watching = false;
    // The observer is still going through the screen's subscribers, and
    // fails if one leaves meanwhile: unsubscribe once it is done.
    scheduleMicrotask(() => appRouteObserver.unsubscribe(this));
    onLeave();
  }

  void stop() {
    if (!_watching) return;
    _watching = false;
    appRouteObserver.unsubscribe(this);
  }
}

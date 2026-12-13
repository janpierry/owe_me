import 'package:flutter/widgets.dart';
import 'package:owe_me/src/presentation/navigation/app_route_observer.dart';

/// Calls [onReturn] each time the screen around [child] is on top again,
/// after a screen, sheet or dialog opened over it closes.
///
/// A screen whose data may have changed in the meantime reloads there: Home,
/// after a record is saved in the record flow or on a person's page. It
/// hears of it through [appRouteObserver], so that observer must be on the
/// navigator (`App` puts it there).
class RouteReturnListener extends StatefulWidget {
  final VoidCallback onReturn;
  final Widget child;

  const RouteReturnListener({
    super.key,
    required this.onReturn,
    required this.child,
  });

  @override
  State<RouteReturnListener> createState() => _RouteReturnListenerState();
}

class _RouteReturnListenerState extends State<RouteReturnListener>
    with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) appRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => widget.onReturn();

  @override
  Widget build(BuildContext context) => widget.child;
}

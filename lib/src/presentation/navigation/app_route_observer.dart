import 'package:flutter/widgets.dart';

/// Tells a screen when the user comes back to it: the app's navigator
/// reports to it (`App`), and `RouteReturnListener` listens.
final RouteObserver<ModalRoute<void>> appRouteObserver =
    RouteObserver<ModalRoute<void>>();

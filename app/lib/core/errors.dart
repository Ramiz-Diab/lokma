import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:lokma/l10n/app_localizations.dart';

/// Server errors are raised as `LOKMA_<CODE>[:detail...]` by the Cloud Functions.
class LokmaError {
  final String code;
  final List<String> details;
  const LokmaError(this.code, this.details);

  static final _re = RegExp(r'LOKMA_([A-Z_]+)((?::[^\s:]+)*)');

  static LokmaError? parse(String message) {
    final m = _re.firstMatch(message);
    if (m == null) return null;
    final rest = m.group(2) ?? '';
    final details = rest.isEmpty ? <String>[] : rest.substring(1).split(':');
    return LokmaError(m.group(1)!, details);
  }
}

String _rawMessage(Object e) => switch (e) {
  FirebaseFunctionsException f => f.message ?? f.code,
  // Firestore refused a read or write (security rules).
  FirebaseException f when f.code == 'permission-denied' => 'LOKMA_FORBIDDEN',
  FirebaseException f => f.message ?? f.code,
  _ => e.toString(),
};

bool isNetworkError(Object e) {
  final s = e.toString();
  if (e is FirebaseException &&
      (e.code == 'unavailable' || e.code == 'network-request-failed')) {
    return true;
  }
  // On the web a lost connection is reported as code and message "internal"
  // (a server crash says "INTERNAL"), and a timeout as "deadline-exceeded".
  if (e is FirebaseFunctionsException &&
      (e.code == 'deadline-exceeded' ||
          (e.code == 'internal' && e.message?.trim() == 'internal'))) {
    return true;
  }
  return s.contains('SocketException') ||
      s.contains('ClientException') ||
      s.contains('Failed host lookup') ||
      s.contains('XMLHttpRequest error');
}

/// Turns any error into a short, translated message for the user.
String friendlyError(Object e, AppLocalizations l) {
  // The user sees a short message; the real cause goes to the debug console.
  if (kDebugMode) debugPrint('Lokma error: $e');
  if (isNetworkError(e)) return l.errNetwork;
  final err = LokmaError.parse(_rawMessage(e));
  if (err == null) return l.errGeneric;
  return switch (err.code) {
    'SOLD_OUT' => l.errSoldOut,
    'KITCHEN_UNAVAILABLE' => l.errKitchenUnavailable,
    'DISH_UNAVAILABLE' => l.errDishUnavailable,
    'BAD_DAY' => l.errBadDay,
    'NO_DELIVERY' => l.errNoDelivery,
    'ADDRESS_REQUIRED' => l.errAddressRequired,
    'OWN_KITCHEN' => l.errOwnKitchen,
    'FORBIDDEN' || 'AUTH_REQUIRED' => l.errForbidden,
    'BAD_TRANSITION' => l.errBadTransition,
    'OPEN_ORDERS' => l.errOpenOrders,
    'BELOW_SOLD' => l.errBelowSold(
      err.details.isEmpty ? '?' : err.details.first,
    ),
    _ => l.errGeneric,
  };
}

import '../../core/state/app_state.dart';

/// Thrown while no real payment method is connected yet.
class PaymentNotReadyException implements Exception {
  const PaymentNotReadyException();
  @override
  String toString() => 'Payments are not set up yet';
}

/// The ONE place where paying happens.
///
///  * No Supabase keys (demo): activates premium on this phone, for testing the screens.
///  * With Supabase: the subscription must be written by the SERVER after a real
///    payment (Google Play Billing or bKash/Nagad, checked by an Edge Function).
///    Until that is connected this throws [PaymentNotReadyException], so nobody
///    can get premium for free.
class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  /// Returns true when the person is premium after the purchase.
  Future<bool> purchase({required bool yearly}) async {
    if (!appAuth.useServer) {
      await Future.delayed(const Duration(milliseconds: 700)); // fake payment
      await appAuth.subscribe(days: yearly ? 365 : 30);
      return true;
    }
    // TODO(payments): start Google Play Billing / bKash here, send the receipt to the
    // Edge Function, then `await appAuth.refreshSubscription()` and return appAuth.isPremium.
    throw const PaymentNotReadyException();
  }
}

# Registration Fee System Documentation

## Overview

The registration fee system has been implemented to enforce a one-time registration fee requirement during the user lifecycle. Users can complete registration without paying the fee initially, but must pay the fee before accessing the full application after login.

## System Components

### 1. User Model Updates
**File:** `lib/features/profile/data/models/user.dart`

Added field:
- `registrationFeePaid` (bool): Tracks whether the user has completed the registration fee payment. Defaults to `false`.

The field is properly serialized/deserialized in `fromJson()` and `toJson()` methods.

### 2. Auth State Updates
**File:** `lib/features/auth/services/auth_state.dart`

Added field:
- `pendingRegistrationFee` (bool): Indicates if a user is logged in but hasn't paid the registration fee. Defaults to `false`.

Updated:
- `AuthStateUpdate` class to include `pendingRegistrationFee` parameter
- All state comparison methods (`==`, `hashCode`)
- The `update()` method to handle the new field
- The `withLogout()` method to reset the pending fee status

### 3. Auth Service Updates
**File:** `lib/features/auth/services/auth_service.dart`

#### Updated Methods:
- `_handleAuthResponse()`: Now checks the `registrationFeePaid` status from the backend response and sets `pendingRegistrationFee` flag accordingly. If the fee is pending, `isAuthenticated` remains `false` until payment is completed.

- `login()`: Returns `true` even if the fee is pending, allowing the system to route users to the payment screen.

#### New Methods:
- `markRegistrationFeePaid()`: Updates the user's registration fee status to `paid=true` and sets `isAuthenticated` to `true`. This is called after successful payment.

- `hasPendingRegistrationFee` (getter): Returns whether the current user has a pending fee.

- `hasRegistrationFeePaid` (getter): Returns whether the current user has paid the fee.

### 4. Registration Fee Payment Screen
**File:** `lib/features/auth/presentation/screens/registration_fee_screen.dart`

A new screen that:
- Displays the registration fee amount (configurable, default: $9.99)
- Shows a breakdown of the fee with a clear total
- Lists benefits the user receives after payment
- Provides two action buttons:
  - "Complete Payment": Processes the payment and navigates to home
  - "Pay Later": Allows users to defer payment and return to home (with a confirmation dialog)
- Displays error messages if payment fails
- Shows loading state during payment processing

### 5. Login Screen Updates
**File:** `lib/features/auth/presentation/screens/login_screen.dart`

Modified `_login()` method:
- After successful login, checks if `authState.pendingRegistrationFee` is true
- If fee is pending, routes to `/registration-fee` instead of home
- If fee is paid, routes to home as normal

### 6. Register Screen Updates
**File:** `lib/features/auth/presentation/screens/register_screen.dart`

Modified `_register()` method:
- After successful registration, navigates to `/registration-fee` instead of home
- Allows users to pay the fee immediately after registration or defer it

### 7. Router Configuration
**File:** `lib/main.dart`

Added new route:
```dart
GoRoute(
  path: '/registration-fee',
  name: 'registrationFee',
  builder: (context, state) {
    final feeAmount = state.extra as double? ?? 9.99;
    return RegistrationFeeScreen(feeAmount: feeAmount);
  },
),
```

## User Flow

### Registration Flow
```
1. User clicks "Register"
2. Registration form is filled and submitted
3. Backend creates user with registrationFeePaid=false
4. User is logged in (but pendingRegistrationFee=true)
5. User is routed to /registration-fee
6. User completes payment or clicks "Pay Later"
7. If payment: User redirected to home with full access
8. If "Pay Later": User redirected to home (with limited access if applicable)
```

### Login Flow
```
1. User enters credentials
2. Backend validates credentials
3. Backend returns user data with registrationFeePaid status
4. If registrationFeePaid=true:
   - User is authenticated and routed to home
5. If registrationFeePaid=false:
   - pendingRegistrationFee is set to true
   - User is routed to /registration-fee
   - User must complete payment before accessing home
```

## Backend Integration Requirements

The backend must:

1. **User Registration Endpoint** (`POST /register`):
   - Create user with `registrationFeePaid: false` by default
   - Return the user object with `registrationFeePaid` field

2. **User Login Endpoint** (`POST /login`):
   - Return user data with `registrationFeePaid` status in the response

3. **User Profile/Data Storage**:
   - Store `registrationFeePaid` status in the user document
   - Support updating this status when payment is processed

4. **Payment Processing** (Optional - for production):
   - Create endpoint to process registration fee payments
   - Update `registrationFeePaid` status to `true` upon successful payment
   - Return success/failure status to the client

## Key Implementation Details

### Fee Payment Logic
- The `markRegistrationFeePaid()` method in AuthService handles the local state update
- In production, this should be called only after confirming payment with the backend
- The method updates both the user object and SharedPreferences
- State is updated to set `isAuthenticated=true` and `pendingRegistrationFee=false`

### State Persistence
- Registration fee status is stored in the `registrationFeePaid` field of the User model
- The User object is serialized to SharedPreferences for offline access
- On app startup, the fee status is restored from the stored user data

### Accessibility
- Users with pending fees cannot access the home screen
- The login screen detects pending fees and routes appropriately
- Users can defer payment ("Pay Later" option) but would still have `pendingRegistrationFee=true`
- In production, you may want to implement time-based restrictions if payment is deferred

## Customization

### Changing the Fee Amount
```dart
// In registration fee screen route
RegistrationFeeScreen(feeAmount: 19.99)

// Or in the screen constructor
const RegistrationFeeScreen(feeAmount: 19.99)
```

### Implementing Actual Payment Processing
Replace the `_processPayment()` method in `RegistrationFeeScreen` with actual payment logic:

```dart
Future<void> _processPayment() async {
  // Call payment gateway (Stripe, etc.)
  // Get payment confirmation
  // Call backend to update registrationFeePaid
  // Call markRegistrationFeePaid() on success
}
```

### Implementing Feature Restrictions
If you want to restrict features until the fee is paid:

```dart
bool canAccessFeature(String featureName) {
  final authState = ref.read(authServiceProvider);
  if (authState.pendingRegistrationFee) {
    return false; // Block access
  }
  return true; // Allow access
}
```

## Testing Scenarios

1. **Registration with immediate payment**:
   - Register → Pay Fee → Access home

2. **Registration with deferred payment**:
   - Register → Click "Pay Later" → Try to access protected features → Redirect to payment

3. **Login with paid fee**:
   - User with registrationFeePaid=true logs in → Direct access to home

4. **Login with unpaid fee**:
   - User with registrationFeePaid=false logs in → Routed to payment screen

5. **Payment failure**:
   - User sees error message
   - Can retry payment
   - "Pay Later" option remains available

## Notes

- The current implementation is a UI/local state management framework
- Actual payment processing needs to be integrated with your payment gateway (Stripe, PayPal, etc.)
- Backend endpoints need to be created to persist the `registrationFeePaid` status
- Consider adding retry logic for payment failures
- Consider implementing email verification before fee payment in production
- You may want to add analytics tracking for fee payment conversions

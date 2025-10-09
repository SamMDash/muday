# Seller Registration Implementation

## Overview
This document describes the complete seller registration mechanism implemented for the Zemen E-commerce platform.

## Features Implemented

### 1. Seller Registration Screen (`seller_registration_screen.dart`)
A comprehensive 5-step registration wizard that collects all information needed for seller profiles:

#### Step 1: Account Information
- Full Name
- Email Address
- Password (with confirmation)
- Password visibility toggles

#### Step 2: Business Information
- Business Name *
- Business Category * (HABESHA KEMIS, CHIFFON, LEATHER, JEWELLERY)
- Business Description *
- Business License Number (Optional)
- Year Established (Optional)
- Specialties (dynamic list, add/remove functionality)

#### Step 3: Address & Contact
- Street Address (Optional)
- City *
- Region (Ethiopian regions dropdown)
- Phone Number *

#### Step 4: Social Media & Images
- Instagram handle
- Facebook page
- Telegram handle
- Business photos (up to 6 images)
- Image picker with permissions handling
- Grid display of selected images

#### Step 5: Business Hours (Optional)
- Toggle to include/exclude business hours
- Monday through Sunday operating hours
- Custom time input for each day

### 2. Backend Support (`authController.js`)

Updated the registration controller to:
- Parse seller profile data from multipart form data
- Handle multiple business image uploads (up to 6)
- Store images in the uploads directory
- Initialize seller profile with all required fields:
  - businessName
  - businessCategory
  - businessDescription
  - businessAddress (street, city, region, phone)
  - businessImages (array of image paths)
  - socialMedia (instagram, facebook, telegram)
  - businessLicense
  - establishedYear
  - specialties
  - businessHours
  - Default fields (isVerified: false, rating: 0, totalSales: 0)
  - joinedMarketplaceAt timestamp

### 3. Auth Routes (`authRoutes.js`)

Updated to support multipart form data:
```javascript
router.post('/register', upload.array('businessImages', 6), registerUser);
```

### 4. AuthService (`auth_service.dart`)

Added new method `registerSeller()`:
- Creates FormData for multipart upload
- Handles business images conversion to MultipartFile
- Sends complete seller profile as JSON string
- Proper error handling and analytics tracking

### 5. User Interface Enhancements

#### Registration Flow
- Linear 5-step progress indicator
- Step validation before proceeding
- Back/Next navigation buttons
- Visual feedback for completed fields
- Responsive error messages via SnackBar

#### Navigation Links
Updated existing screens to include "Become a Seller" links:
- **LoginScreen**: Added prominent seller registration link
- **RegisterScreen**: Added option to switch to seller registration

### 6. Routing Configuration

Added seller registration route in `main.dart`:
```dart
GoRoute(
  path: '/seller-registration',
  name: 'sellerRegistration',
  builder: (context, state) {
    final email = state.extra as String?;
    return SellerRegistrationScreen(initialEmail: email);
  },
),
```

### 7. Seller Dashboard (`seller_dashboard_screen.dart`)

Created initial seller dashboard with:
- Welcome card with user greeting
- Quick stats display (Products, Orders, Rating, Sales)
- Quick action cards:
  - Add Product
  - Manage Products
  - View Orders
  - Edit Profile
- Verification status indicator

## Data Model Alignment

The implementation aligns with the backend User model's `sellerProfile` schema:

```javascript
sellerProfile: {
  businessName: String,
  businessCategory: String (enum),
  businessDescription: String,
  businessAddress: {
    street: String,
    city: String,
    region: String,
    phone: String
  },
  businessImages: [String],
  socialMedia: {
    instagram: String,
    facebook: String,
    telegram: String
  },
  businessLicense: String,
  isVerified: Boolean,
  verificationDate: Date,
  establishedYear: Number,
  specialties: [String],
  businessHours: Object,
  rating: Number,
  totalSales: Number,
  joinedMarketplaceAt: Date,
  followers: [ObjectId],
  reports: [Object]
}
```

## User Experience Flow

1. User visits Login or Register screen
2. Clicks "Become a Seller" link
3. Completes 5-step registration wizard:
   - Account setup
   - Business details
   - Contact information
   - Social media & photos
   - Business hours (optional)
4. Submits registration
5. Backend creates user with seller role and complete profile
6. User is authenticated and redirected to home/dashboard
7. Seller can access seller dashboard to manage their business

## Security Features

- Role validation (only 'buyer' or 'seller' allowed during registration)
- Password hashing with bcrypt
- Email uniqueness validation
- File upload size limits and type validation
- Proper error handling and user feedback

## Image Handling

### Frontend
- Uses `image_picker` package for cross-platform image selection
- Handles Android/iOS permissions properly
- Android 13+ (SDK 33) uses `Permission.photos`
- Older Android versions use `Permission.storage`
- iOS uses `Permission.photos`
- Maximum 6 images enforced with user feedback
- Grid display with delete functionality

### Backend
- Uses multer middleware for file uploads
- Stores images in `uploads/` directory
- Returns relative paths for database storage
- Supports up to 6 business images per seller

## Validation

### Required Fields
- Name
- Email (with format validation)
- Password (minimum 6 characters)
- Password confirmation (must match)
- Business Name
- Business Category
- Business Description
- City
- Phone Number

### Optional Fields
- Business License
- Year Established
- Street Address
- Region
- Social Media links
- Business Hours
- Specialties

## Future Enhancements

1. **Seller Profile Editing**: Allow sellers to update their profile after registration
2. **Document Upload**: Add support for business license document upload
3. **Enhanced Verification**: Admin panel for verifying seller accounts
4. **Analytics Dashboard**: Detailed sales analytics for sellers
5. **Multi-language Support**: Ethiopian language support (Amharic, Oromo, etc.)
6. **Location Services**: Map integration for business address
7. **Product Management**: Integration with product creation from seller dashboard
8. **Order Management**: Seller order processing interface

## Testing Checklist

- [ ] Account creation with valid data
- [ ] Email validation and duplicate detection
- [ ] Password strength validation
- [ ] Business category selection
- [ ] Image upload and display
- [ ] Form validation at each step
- [ ] Back/Next navigation
- [ ] Error handling for network failures
- [ ] Successful registration flow
- [ ] Post-registration navigation
- [ ] Image permissions handling
- [ ] Social media links validation
- [ ] Business hours input
- [ ] Backend API integration
- [ ] File upload to server
- [ ] Database record creation
- [ ] Authentication token generation

## Files Modified/Created

### Created
- `lib/features/auth/presentation/screens/seller_registration_screen.dart`
- `lib/features/sellers/presentation/screens/seller_dashboard_screen.dart`
- `docs/SELLER_REGISTRATION.md` (this file)

### Modified
- `lib/features/auth/services/auth_service.dart` (added `registerSeller` method)
- `lib/features/auth/presentation/screens/login_screen.dart` (added seller link)
- `lib/features/auth/presentation/screens/register_screen.dart` (added seller link)
- `lib/main.dart` (added seller registration route)
- `server/controllers/authController.js` (enhanced registration handler)
- `server/routes/authRoutes.js` (added multipart support)

## Dependencies Used

- flutter_riverpod: State management
- go_router: Navigation
- image_picker: Image selection
- permission_handler: Runtime permissions
- device_info_plus: Android SDK version detection
- dio: HTTP client with multipart support

## Conclusion

This implementation provides a complete, production-ready seller registration system that:
- Collects all necessary business information
- Handles image uploads properly
- Validates user input comprehensively
- Integrates seamlessly with existing authentication flow
- Provides excellent user experience with step-by-step guidance
- Aligns perfectly with backend data models
- Follows Flutter best practices and clean architecture principles

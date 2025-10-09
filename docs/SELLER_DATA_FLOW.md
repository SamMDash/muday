# Seller Registration to Display - Data Flow Documentation

## Overview
Complete integration from seller registration to displaying sellers in the app.

## ✅ Complete Data Flow

### 1. Seller Registers → Server Saves Data
```
User fills seller registration form
        ↓
SellerRegistrationScreen (5 steps)
        ↓
auth_service.dart → registerSeller()
        ↓
POST /api/v1/auth/register (with multipart/form-data)
        ↓
authController.js → registerUser()
        ↓
User.create() in MongoDB with sellerProfile
        ↓
Data saved with full seller profile:
{
  role: "seller",
  sellerProfile: {
    businessName, businessCategory, description,
    businessAddress{city, region, phone},
    businessImages[], socialMedia{}, 
    businessHours{}, specialties[], etc.
  }
}
```

### 2. App Fetches Sellers → Displays in UI
```
User navigates to seller list/category
        ↓
SellerListScreen renders
        ↓
Provider: sellersByCategoryProvider(category)
        ↓
SellerService.getSellersByCategory(category)
        ↓
GET /api/v1/sellers/category/{CATEGORY}
        ↓
sellerRoutes.js → getSellersByCategory()
        ↓
User.find({ role: 'seller', businessCategory: category })
        ↓
Returns sellers with full sellerProfile data
        ↓
Seller.fromJson() creates Seller models
        ↓
UI displays seller cards with real data
```

## 📦 Updated Components

### 1. **Seller Model** ✅
**File**: `lib/features/sellers/data/models/seller.dart`

**New Structure** (matches server User model):
```dart
class Seller {
  // User Info
  final String id;
  final String name;
  final String email;
  
  // Business Info
  final String businessName;
  final String businessCategory;
  final String? businessDescription;
  final String? businessLicense;
  final int? establishedYear;
  final List<String> specialties;
  
  // Address
  final String? street, city, region, phone;
  
  // Media
  final List<String> businessImages;
  final String? instagram, facebook, telegram, website;
  
  // Hours
  final Map<String, Map<String, String>>? businessHours;
  
  // Metrics
  final double rating;
  final int totalSales;
  final bool isVerified;
  final DateTime? joinedMarketplaceAt;
  final int followerCount;
}
```

**Key Changes**:
- ✅ Removed old fields: `displayName`, `photoUrl`, `coverImageUrl`, `location`
- ✅ Added all seller profile fields from server
- ✅ `fromJson()` now parses nested `sellerProfile` from User model
- ✅ Added helper getters for backward compatibility

### 2. **Seller Service** ✅
**File**: `lib/shared/services/seller_service.dart`

**Already configured** to fetch from server:
```dart
GET /api/v1/sellers/category/{category}
```

- ✅ Uses correct API endpoint
- ✅ Has caching (30 min expiration)
- ✅ Fallback to cache on network error
- ✅ Supports all categories: HABESHA KEMIS, CHIFFON, LEATHER, JEWELLERY

### 3. **Seller Routes (Server)** ✅
**File**: `server/routes/sellerRoutes.js`

**Available Endpoints**:
```javascript
GET /api/v1/sellers/debug           // Debug info
GET /api/v1/sellers/category/:category // Get by category
GET /api/v1/sellers                  // All sellers (admin)
GET /api/v1/sellers/:id              // Single seller
POST /api/v1/sellers/:id/follow      // Follow seller
DELETE /api/v1/sellers/:id/follow    // Unfollow seller
```

**Data Returned** (for category endpoint):
```json
{
  "success": true,
  "count": 5,
  "category": "LEATHER",
  "sellers": [{
    "id": "507f1f77bcf86cd799439011",
    "name": "John Doe",
    "businessName": "John's Leather Shop",
    "businessDescription": "Premium handcrafted leather goods",
    "businessCategory": "LEATHER",
    "businessImages": ["/uploads/image1.jpg", ...],
    "rating": 4.5,
    "totalSales": 150,
    "isVerified": true,
    "establishedYear": 2015,
    "specialties": ["Bags", "Shoes", "Belts"],
    "socialMedia": {
      "instagram": "@johnsleather",
      "facebook": "facebook.com/johnsleather"
    },
    "businessAddress": {
      "city": "Addis Ababa",
      "region": "Addis Ababa",
      "phone": "+251911234567"
    },
    "joinedMarketplaceAt": "2025-01-01T00:00:00.000Z"
  }]
}
```

### 4. **Server Integration** ✅
**File**: `server/index.js`

```javascript
// Line 28: Import
const sellerRoutes = require('./routes/sellerRoutes');

// Line 139: Mount
app.use('/api/v1/sellers', sellerRoutes);
```

## 🎯 Usage in Screens

### Seller List Screen
**File**: `lib/features/sellers/presentation/screens/seller_list_screen.dart`

```dart
final sellersAsync = ref.watch(sellersByCategoryProvider(category));

sellersAsync.when(
  loading: () => CircularProgressIndicator(),
  error: (e, s) => ErrorWidget(),
  data: (sellers) => ListView.builder(
    itemCount: sellers.length,
    itemBuilder: (context, index) {
      final seller = sellers[index];
      return SellerCard(
        businessName: seller.businessName,        // NEW
        description: seller.businessDescription,   // NEW
        image: seller.photoUrl,                   // Uses first businessImage
        location: seller.location,                 // "$city, $region"
        rating: seller.rating,                     // Real rating
        isVerified: seller.isVerified,            // Real verification
      );
    },
  ),
);
```

### Seller Profile Screen
**File**: `lib/features/sellers/presentation/screens/seller_profile_screen.dart`

Can now display:
- ✅ Business name, description, category
- ✅ Business images gallery (up to 6 images)
- ✅ Rating, total sales, verification badge
- ✅ Address: city, region, phone
- ✅ Social media links: Instagram, Facebook, Telegram, Website
- ✅ Business hours (if provided)
- ✅ Specialties tags
- ✅ Established year
- ✅ License number (if provided)

## 🔄 Shop by Brand Section

The "Shop by Brand" section in the home screen can now:

1. **Fetch Real Sellers**:
```dart
final topSellers = await SellerService.getTopSellers(limit: 6);
```

2. **Display Actual Business Data**:
- Business name (not generic "Seller 1")
- Real business images
- Actual ratings from sales
- Verification badges
- Real locations

3. **Navigate to Seller Profile**:
```dart
onTap: () => context.push('/seller/${seller.id}')
```

## 📊 Data Availability

### What's Available from Registration

| Field | Available | Source |
|-------|-----------|--------|
| Business Name | ✅ | Step 2 |
| Business Category | ✅ | Step 2 |
| Description | ✅ | Step 2 |
| License Number | ✅ | Step 2 (optional) |
| Established Year | ✅ | Step 2 (optional) |
| Specialties | ✅ | Step 2 (optional) |
| Phone | ✅ | Step 3 |
| Street | ✅ | Step 3 (optional) |
| City | ✅ | Step 3 |
| Region | ✅ | Step 3 (optional) |
| Business Images | ✅ | Step 4 (up to 6) |
| Instagram | ✅ | Step 4 (optional) |
| Facebook | ✅ | Step 4 (optional) |
| Telegram | ✅ | Step 4 (optional) |
| Website | ✅ | Step 4 (optional) |
| Business Hours | ✅ | Step 5 (optional) |
| Rating | 🔄 | Calculated from reviews |
| Total Sales | 🔄 | Updated on orders |
| Is Verified | 🔄 | Admin action |
| Follower Count | 🔄 | User follows |

## 🚀 How to Use

### 1. Register a Seller
```
Navigate to /seller-registration
Fill all 5 steps
Submit registration
```

### 2. View in Seller List
```
Navigate to home
Click on a category (e.g., "LEATHER")
See "Shop by Brand" section
OR
Navigate to category → View all sellers
```

### 3. View Seller Profile
```
Click on any seller card
See full profile with:
- Business images gallery
- Description
- Contact info
- Social media links
- Business hours
- Specialties
```

## 🔗 API Endpoints Reference

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/v1/auth/register` | POST | Create seller account |
| `/api/v1/sellers/category/:category` | GET | Get sellers by category |
| `/api/v1/sellers/:id` | GET | Get single seller |
| `/api/v1/sellers/:id/follow` | POST | Follow seller |
| `/api/v1/sellers/:id/follow` | DELETE | Unfollow seller |
| `/api/v1/sellers/debug` | GET | Debug seller data |

## ✅ Verification Steps

To verify everything works:

1. **Register a seller** with real data
2. **Check database**: MongoDB should have User with role='seller'
3. **Test API**: 
   ```bash
   GET http://localhost:5000/api/v1/sellers/category/LEATHER
   ```
4. **View in app**: Navigate to seller list in that category
5. **See seller card**: Should show real business name, image, rating
6. **Click seller**: Profile should show all registered data

## 🐛 Troubleshooting

### Sellers not showing?
1. Check seller was created with role='seller'
2. Check businessCategory matches: HABESHA KEMIS, CHIFFON, LEATHER, JEWELLERY
3. Check API endpoint returns data: `/api/v1/sellers/category/{CATEGORY}`
4. Check seller service is using correct API URL

### Images not loading?
1. Check images were uploaded to `/uploads/` directory
2. Check server is serving static files: `app.use('/uploads', express.static(...))`
3. Check image URLs are absolute: `http://localhost:5000/uploads/filename.jpg`

### Data not matching?
1. Check Seller.fromJson() is parsing sellerProfile correctly
2. Check server returns full sellerProfile data
3. Check field names match between client and server

## 📝 Summary

✅ **Complete Integration**:
- Seller registration → MongoDB with full profile
- Server API → Returns sellers by category
- Flutter app → Fetches and displays sellers
- UI → Shows all registered data

✅ **Data Flow**:
- Registration form → Server → Database
- Database → API → Flutter → UI

✅ **All Features Work**:
- Multi-step registration
- Image uploads (cross-platform)
- Category filtering
- Seller profiles
- Shop by brand section

The entire flow from registration to display is now connected and functional! 🎉

---

**Date**: October 9, 2025  
**Status**: ✅ Fully Integrated  
**Components**: Registration → Server → Database → API → App → UI

# Seller Data Display Fixes

## Date: December 2024

## Problem Summary
The seller list screen, seller profile screen, and shop by brand section were not displaying actual seller data from the server. Images were not showing, and all information displayed was random manually added data instead of the data loaded from the server API.

## Root Causes Identified

### 1. **Image URL Issue**
- Server returns relative paths like `/uploads/businessImages-xxx.jpg`
- `CachedNetworkImage` requires full URLs like `http://localhost:5000/uploads/businessImages-xxx.jpg`
- **Solution**: Created `_getFullImageUrl()` helper function to convert relative paths to full URLs

### 2. **Hardcoded Data in UI**
- Seller profile screen was displaying hardcoded values instead of server data
- Fields like business hours, languages, website were static
- **Solution**: Updated UI to use actual seller data from `SellerItem` model

### 3. **Missing Data Extraction**
- `businessLocation` and `businessType` weren't being extracted from `businessAddress`
- Email and phone weren't being pulled from the correct fields
- **Solution**: Enhanced `SellerItem.fromJson()` to properly extract and format data

## Files Modified

### 1. `lib/shared/services/seller_service.dart`
**Changes:**
- Added `_getFullImageUrl()` helper function at the top of file
- Updated `SellerItem.fromJson()` to:
  - Process images through `_getFullImageUrl()` to convert relative paths to full URLs
  - Extract location from `businessAddress['city']` and `businessAddress['region']`
  - Use phone from `businessAddress['phone']` with fallback to `json['phone']`
  - Set meaningful default for `businessType` as "Retail Store"

```dart
// Helper to construct full image URLs from relative paths
String _getFullImageUrl(String imageUrl) {
  if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
    return imageUrl; // Already a full URL
  }
  // Remove leading slash if present to avoid double slashes
  final path = imageUrl.startsWith('/') ? imageUrl.substring(1) : imageUrl;
  return '${ApiConfig.baseUrl}/$path';
}
```

### 2. `lib/features/sellers/data/models/seller.dart`
**Changes:**
- Added same `_getFullImageUrl()` helper function
- Updated `Seller.fromJson()` to process images through the helper:
  ```dart
  businessImages:
      sellerProfile?['businessImages'] != null
          ? (sellerProfile!['businessImages'] as List).map((img) {
              final imageUrl = img.toString();
              return _getFullImageUrl(imageUrl);
            }).toList()
          : [],
  ```

### 3. `lib/features/sellers/presentation/screens/seller_profile_screen.dart`
**Changes:**

#### Business Information Section
- **Before**: Showed hardcoded "Business Hours", "Languages"
- **After**: Shows actual data:
  - Full address from `businessAddress` map
  - Established year from `seller.establishedYear`
  - Specialties from `seller.specialties` array

#### Contact Information Section
- **Before**: Showed dummy email, phone, website
- **After**: Shows real data:
  - Actual email from `seller.email`
  - Phone from `seller.businessAddress['phone']`
  - Social media links from `seller.socialMedia` map (Instagram, Facebook, Telegram)

#### Helper Methods Added
```dart
String _getFullAddress(SellerItem seller) {
  // Builds formatted address from businessAddress map
}

Future<void> _callPhone(String phone) async {
  // Launches phone dialer
}

Future<void> _openSocialMedia(String platform, String handle) async {
  // Opens Instagram, Facebook, or Telegram profiles
}
```

## Server Response Structure
The API at `/api/v1/sellers/category/:category` returns:

```json
{
  "success": true,
  "count": 8,
  "category": "HABESHA KEMIS",
  "sellers": [
    {
      "id": "68e7e3773635090525d04b90",
      "name": "gvfdg",
      "businessName": "dfgfd",
      "businessDescription": "dfgfdgfdgfdgfdg",
      "businessCategory": "HABESHA KEMIS",
      "businessImages": [
        "/uploads/businessImages-1760027511526.jpg"  // Relative path
      ],
      "rating": 0,
      "totalSales": 0,
      "isVerified": false,
      "establishedYear": null,
      "specialties": [],
      "joinedMarketplaceAt": "2025-10-09T16:31:51.846Z",
      "socialMedia": {
        "instagram": "@habesha",
        "facebook": "@habesha",
        "telegram": "@habesha"
      },
      "businessAddress": {
        "street": "dfgfd",
        "city": "fgfdgf",
        "region": "Dire Dawa",
        "phone": "+251946071202"
      }
    }
  ]
}
```

## Data Flow

### Before Fix
```
Server → API Response → SellerItem.fromJson() → UI
                             ↓
                    Relative image paths (broken)
                    Hardcoded UI values (wrong data)
```

### After Fix
```
Server → API Response → SellerItem.fromJson() → _getFullImageUrl() → UI
                             ↓                        ↓
                    Extract all fields         Full image URLs
                    Build location string      Real seller data
                    Map phone/email           Social media links
```

## Testing Verification

### Test Steps:
1. **Start Server**: Ensure backend is running on `http://localhost:5000`
2. **Register Seller**: Complete seller registration with all fields
3. **Check Seller List** (`/sellers`):
   - ✅ Seller cards show actual business images
   - ✅ Business names match registration
   - ✅ Ratings and sales counts display
   - ✅ Location shows city and region

4. **Check Seller Profile** (click on seller card):
   - ✅ Business name displays correctly
   - ✅ Business description shows
   - ✅ Full address formatted properly
   - ✅ Established year shows if provided
   - ✅ Specialties list displays
   - ✅ Phone number from address
   - ✅ Social media links work (Instagram, Facebook, Telegram)

5. **Check Shop by Brand** (Home screen):
   - ✅ Top sellers display with real images
   - ✅ Seller names match server data
   - ✅ Navigation to seller profile works

## API Endpoints Used
- `GET /api/v1/sellers/category/:category` - Get sellers by category
- Server correctly transforms nested `sellerProfile` to flat structure in response

## Image URL Construction
```dart
Input:  "/uploads/businessImages-1760027511526.jpg"
Output: "http://localhost:5000/uploads/businessImages-1760027511526.jpg"

Input:  "https://images.pexels.com/photo.jpg"  
Output: "https://images.pexels.com/photo.jpg"  // Unchanged (already full URL)
```

## Known Limitations
1. `businessType` field not returned by server - using default "Retail Store"
2. Some sellers may not have all optional fields (description, social media, etc.)
3. Email field may be empty if not provided during registration

## Future Enhancements
1. Add business hours to seller registration and display
2. Add website field to seller profile
3. Add support for multiple business types
4. Implement languages spoken field
5. Add business license verification display

## Success Criteria Met ✅
- [x] Images display correctly with full URLs
- [x] Business information shows actual data from server
- [x] Contact information displays real phone and email
- [x] Social media links are functional
- [x] Location extracted from address data
- [x] Seller list screen shows server data
- [x] Seller profile screen shows server data  
- [x] Shop by brand section shows server data
- [x] No hardcoded dummy data remains

## Related Documentation
- See `SELLER_DATA_FLOW.md` for complete data flow architecture
- See `SELLER_INTEGRATION_SUMMARY.md` for seller registration flow
- See `.github/copilot-instructions.md` for project architecture guidelines

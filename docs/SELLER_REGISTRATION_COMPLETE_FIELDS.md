# Seller Registration - Complete Field List

## Overview
This document lists ALL fields collected during the seller registration process and displayed in the review step. The registration now collects comprehensive information matching the complete seller profile schema.

## 📋 Complete Field Inventory

### Step 1: Account Information ✅
| Field | Required | Type | Notes |
|-------|----------|------|-------|
| Full Name | ✅ Yes | Text | Used for account display |
| Email Address | ✅ Yes | Email | Login credential, must be unique |
| Password | ✅ Yes | Password | Min 6 characters |
| Confirm Password | ✅ Yes | Password | Must match password |

**Displayed in Review**: Full Name, Email

---

### Step 2: Business Information ✅
| Field | Required | Type | Notes |
|-------|----------|------|-------|
| Business Name | ✅ Yes | Text | Shop/business display name |
| Business Category | ✅ Yes | Dropdown | HABESHA KEMIS, CHIFFON, LEATHER, JEWELLERY |
| Business Description | ✅ Yes | Textarea | What the business sells/does |
| Business License | ❌ Optional | Text | Registration/license number |
| Established Year | ❌ Optional | Number | Year business was founded |
| Specialties | ❌ Optional | Chips | Can add multiple specialty tags |

**Displayed in Review**: 
- ✅ Business Name
- ✅ Category  
- ✅ Description (multiline display)
- ✅ License Number (if provided)
- ✅ Established Year (if provided)
- ✅ Specialties (comma-separated, if provided)

---

### Step 3: Contact & Address ✅
| Field | Required | Type | Notes |
|-------|----------|------|-------|
| Phone Number | ✅ Yes | Tel | Business contact number |
| Street Address | ❌ Optional | Text | Physical address |
| City | ✅ Yes | Text | Business city |
| Region | ❌ Optional | Dropdown | Ethiopian regions (13 options) |

**Ethiopian Regions Available**:
- Addis Ababa
- Afar
- Amhara
- Benishangul-Gumuz
- Dire Dawa
- Gambela
- Harari
- Oromia
- Sidama
- Somali
- Southern Nations
- South West Ethiopia
- Tigray

**Displayed in Review**:
- ✅ Phone
- ✅ Street (if provided)
- ✅ City
- ✅ Region (if selected)

---

### Step 4: Social Media & Images ✅
| Field | Required | Type | Notes |
|-------|----------|------|-------|
| Instagram | ❌ Optional | Text | Instagram username or URL |
| Facebook | ❌ Optional | Text | Facebook page URL |
| Telegram | ❌ Optional | Text | Telegram username |
| Website | ❌ Optional | URL | Business website |
| Business Images | ❌ Optional | Images | Up to 6 photos, optimized to 1920x1920 |

**Image Features**:
- Camera or Gallery selection
- Platform-specific permissions (Android SDK 33+, iOS, Web)
- Cross-platform preview using Image.memory()
- Max 6 images
- Image optimization (1920x1920, 85% quality)
- Remove individual images

**Displayed in Review**:
- ✅ **Image Gallery** - Horizontal scrolling carousel (120x120px thumbnails)
- ✅ Instagram (with camera icon, if provided)
- ✅ Facebook (with Facebook icon, if provided)
- ✅ Telegram (with send icon, if provided)
- ✅ Website (with language icon, if provided)

---

### Step 5: Review & Business Hours ✅
| Field | Required | Type | Notes |
|-------|----------|------|-------|
| Include Business Hours | ❌ Optional | Toggle | Enable to set hours |
| Monday - Sunday | ❌ Optional | Time pairs | Open/Close times for each day |

**Business Hours Features**:
- Toggle to include/exclude
- Editable directly in review step
- 7 days with open/close times
- Default hours: 09:00 - 18:00 (M-Sat), Closed (Sun)
- Supports "Closed" for days off
- 24-hour format recommended (e.g., 09:00, 18:00)

**Displayed in Review**:
- ✅ **All information from Steps 1-4**
- ✅ **Business Hours** (with inline editing capability)
- ✅ Success message with call-to-action

---

## 📊 Database Schema Mapping

### Matches User Model: `server/models/User.js`

```javascript
{
  // Account (Step 1)
  name: String ✅
  email: String ✅
  password: String ✅ (hashed)
  role: 'seller' ✅ (automatically set)
  
  // Seller Profile
  sellerProfile: {
    // Business Info (Step 2)
    businessName: String ✅
    businessCategory: String ✅
    businessDescription: String ✅
    businessLicense: String ✅
    establishedYear: Number ✅
    specialties: [String] ✅
    
    // Contact & Address (Step 3)
    businessAddress: {
      street: String ✅
      city: String ✅
      region: String ✅
      phone: String ✅
    },
    
    // Images (Step 4)
    businessImages: [String] ✅ // File paths
    
    // Social Media (Step 4)
    socialMedia: {
      instagram: String ✅
      facebook: String ✅
      telegram: String ✅
    },
    website: String ✅ // NEW: Added support
    
    // Business Hours (Step 5)
    businessHours: {
      monday: {open: String, close: String} ✅
      tuesday: {open: String, close: String} ✅
      wednesday: {open: String, close: String} ✅
      thursday: {open: String, close: String} ✅
      friday: {open: String, close: String} ✅
      saturday: {open: String, close: String} ✅
      sunday: {open: String, close: String} ✅
    },
    
    // Auto-generated fields
    isVerified: false (default)
    joinedMarketplaceAt: Date.now()
    rating: 0 (default)
    totalSales: 0 (default)
    followers: [] (empty array)
    reports: [] (empty array)
  }
}
```

---

## 🎨 Review Step Layout

### Visual Structure

```
┌─────────────────────────────────────────────────────────┐
│  📖 Review Your Information                             │
│  Please review all details before completing...         │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  📷 Business Images                                     │
├─────────────────────────────────────────────────────────┤
│  [Image1] [Image2] [Image3] [Image4] [Image5] [Image6] │
│  ← → (horizontal scroll)                                │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  👤 Account Information                                 │
├─────────────────────────────────────────────────────────┤
│  Full Name:        John Doe                             │
│  Email:            john.doe@example.com                 │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  🏪 Business Information                                │
├─────────────────────────────────────────────────────────┤
│  Business Name:    John's Authentic Leather Shop        │
│  Category:         LEATHER                              │
│  License Number:   ETH-BL-2015-123456                   │
│  Established:      2015                                 │
│  Specialties:      Bags, Shoes, Belts, Wallets          │
│  Description:      We are a family-owned business       │
│                    specializing in handcrafted leather  │
│                    goods made from the finest Ethiopian │
│                    leather. Each piece is unique...     │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  📍 Contact & Address                                   │
├─────────────────────────────────────────────────────────┤
│  Phone:            +251 911 234567                      │
│  Street:           123 Merkato Street                   │
│  City:             Addis Ababa                          │
│  Region:           Addis Ababa                          │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  🔗 Social Media & Website                              │
├─────────────────────────────────────────────────────────┤
│  📷 Instagram:     @johnsleather                        │
│  👍 Facebook:      facebook.com/johnsleather            │
│  ✈️  Telegram:      @johnsleather_shop                  │
│  🌐 Website:       www.johnsleather.com                 │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  ⏰ Business Hours                                      │
├─────────────────────────────────────────────────────────┤
│  ☑️ Include Business Hours                              │
│  Let customers know when you're available               │
│  ─────────────────────────────────────────────────      │
│  Monday     [09:00] [18:00]                             │
│  Tuesday    [09:00] [18:00]                             │
│  Wednesday  [09:00] [18:00]                             │
│  Thursday   [09:00] [18:00]                             │
│  Friday     [09:00] [18:00]                             │
│  Saturday   [09:00] [18:00]                             │
│  Sunday     [Closed] [Closed]                           │
│  ℹ️ Use 24-hour format (e.g., 09:00) or "Closed"        │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│ ✅ Everything looks good! Click "Complete Registration" │
│    to join the Zemen marketplace.                       │
└─────────────────────────────────────────────────────────┘

[Back]              [Complete Registration →]
```

---

## ✨ Review Step Features

### 1. **Comprehensive Display**
- ✅ All fields from all steps shown
- ✅ Optional fields hide when empty
- ✅ Clean, organized sections with icons
- ✅ Professional card-based layout

### 2. **Visual Highlights**
- ✅ **Image Gallery**: Top prominence for visual impact
- ✅ **Section Icons**: Quick identification of content
- ✅ **Color-coded headers**: Subtle background for section titles
- ✅ **Success message**: Green highlight with checkmark

### 3. **Interactive Elements**
- ✅ **Business Hours Toggle**: Enable/disable in review
- ✅ **Editable Hours**: Modify times directly in review step
- ✅ **Back Navigation**: Can return to any previous step
- ✅ **Info Tooltips**: Help text for business hours format

### 4. **Smart Display Logic**
```dart
// Only shows fields that have values
if (_businessLicenseController.text.isNotEmpty) // Show license
if (_establishedYear != null) // Show year
if (_specialties.isNotEmpty) // Show specialties
if (_streetController.text.isNotEmpty) // Show street
if (_selectedRegion != null) // Show region
if (_instagramController.text.isNotEmpty) // Show Instagram
// ... etc
```

### 5. **Field Formatting**
- **Labels**: 120px fixed width, semi-bold, muted color
- **Values**: Flexible width, primary color, proper wrapping
- **Multiline**: Business description shows full text
- **Lists**: Specialties join with commas
- **Images**: 120x120px thumbnails with rounded corners

---

## 🔄 Data Flow

### Registration Submission
```dart
1. User fills Steps 1-4
2. User reviews in Step 5
3. User can edit business hours in Step 5
4. Click "Complete Registration"
5. Data preparation:
   - Account data: name, email, password
   - Seller profile: all business fields
   - Images: converted to MultipartFile
   - Business hours: only if toggle enabled
6. Submit via FormData (multipart/form-data)
7. Backend processes:
   - Creates user account
   - Hashes password
   - Stores seller profile
   - Saves business images to /uploads/
   - Returns success/error
8. Navigate to home/dashboard
```

---

## 📱 Cross-Platform Support

### All Fields Work On:
- ✅ **Web** (Chrome, Edge, Firefox, Safari)
- ✅ **Android** (API 21+, special handling for API 33+)
- ✅ **iOS** (iOS 11+)
- ✅ **Desktop** (Windows, macOS, Linux)

### Platform-Specific Handling:
- **Image Picker**: Platform-safe permission checks
- **Image Preview**: Image.memory() for cross-platform compatibility
- **File Upload**: XFile.readAsBytes() works everywhere
- **Form Controls**: Native Material Design on all platforms

---

## ✅ Validation Rules

### Step 1: Account
- Name: Not empty
- Email: Valid format + not empty
- Password: Min 6 characters
- Confirm: Must match password

### Step 2: Business
- Business Name: Not empty
- Category: Must select one
- Description: Not empty
- License: Optional (no validation)
- Year: Optional (numeric only)
- Specialties: Optional

### Step 3: Contact
- Phone: Not empty
- Street: Optional
- City: Not empty
- Region: Optional

### Step 4: Social/Images
- All optional
- Images: Max 6
- Image format: Optimized on upload

### Step 5: Review
- No validation (review only)
- Business hours: Optional
- All previous steps already validated

---

## 🎯 What's Included vs. User Model

| User Model Field | Collected? | Step | Notes |
|------------------|------------|------|-------|
| **Account** | | | |
| name | ✅ Yes | 1 | Full name |
| email | ✅ Yes | 1 | Login email |
| password | ✅ Yes | 1 | Hashed on backend |
| role | ✅ Auto | - | Set to 'seller' |
| **Business Info** | | | |
| businessName | ✅ Yes | 2 | Required |
| businessCategory | ✅ Yes | 2 | Dropdown |
| businessDescription | ✅ Yes | 2 | Textarea |
| businessLicense | ✅ Yes | 2 | Optional |
| establishedYear | ✅ Yes | 2 | Optional |
| specialties | ✅ Yes | 2 | Chips |
| **Address** | | | |
| street | ✅ Yes | 3 | Optional |
| city | ✅ Yes | 3 | Required |
| region | ✅ Yes | 3 | Optional |
| phone | ✅ Yes | 3 | Required |
| **Media** | | | |
| businessImages | ✅ Yes | 4 | Up to 6 |
| instagram | ✅ Yes | 4 | Optional |
| facebook | ✅ Yes | 4 | Optional |
| telegram | ✅ Yes | 4 | Optional |
| website | ✅ Yes | 4 | NEW - Optional |
| **Hours** | | | |
| businessHours | ✅ Yes | 5 | Optional toggle |
| **Auto-Generated** | | | |
| isVerified | ❌ No | - | Backend sets false |
| verificationDate | ❌ No | - | Admin approval |
| rating | ❌ No | - | Backend sets 0 |
| totalSales | ❌ No | - | Backend sets 0 |
| joinedMarketplaceAt | ❌ No | - | Backend sets now |
| followers | ❌ No | - | Empty array |
| reports | ❌ No | - | Empty array |

### Summary: 100% Coverage ✅
- **All user-enterable fields**: Collected
- **Auto-generated fields**: Handled by backend
- **Admin fields**: Set during verification process

---

## 🚀 Next Steps

### For Seller Dashboard
The collected information can be used to display:
1. **Profile Header**: Business name, category, rating
2. **About Section**: Description, established year, specialties
3. **Contact Card**: Phone, address, region
4. **Social Links**: Instagram, Facebook, Telegram, Website
5. **Hours Widget**: Business hours with open/closed status
6. **Photo Gallery**: Business images carousel
7. **Verification Badge**: isVerified status
8. **Stats**: Total sales, followers count

### For Seller List Screen
Display in seller cards:
1. Business images (first image as thumbnail)
2. Business name
3. Category badge
4. Rating stars
5. Location (city, region)
6. Verification badge

### For Editing
All fields can be edited in seller profile settings:
- Personal info (name, email)
- Business details
- Address & contact
- Social media
- Business hours
- Images (add/remove)

---

**Last Updated**: October 9, 2025  
**Status**: ✅ Complete - All Fields Implemented  
**Coverage**: 100% of User Model seller profile fields

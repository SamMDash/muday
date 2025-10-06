# Fix: "No Seller Available" Issue on Azure

## Problem Summary
The app shows "no seller available" on Azure Web Services even though sellers exist in MongoDB. The same code works fine locally.

## Root Cause
The seller API endpoint at `/api/v1/sellers/category/:category` was filtering sellers by:
```javascript
{
  role: 'seller',
  'sellerProfile.businessCategory': category.toUpperCase(),
  'sellerProfile.isVerified': true  // ← THIS WAS THE PROBLEM
}
```

When sellers are registered, the `isVerified` field defaults to `false` (or may not exist). This filter excluded all sellers from the results.

## Fixes Applied

### 1. ✅ Removed isVerified Filter (Quick Fix)
**File**: `server/routes/sellerRoutes.js`

Changed line 21-24 from:
```javascript
const sellers = await User.find({
  role: 'seller',
  'sellerProfile.businessCategory': category.toUpperCase(),
  'sellerProfile.isVerified': true // Excluded unverified sellers
})
```

To:
```javascript
const sellers = await User.find({
  role: 'seller',
  'sellerProfile.businessCategory': category.toUpperCase()
  // Removed isVerified filter to show all sellers
})
```

### 2. ✅ Added Debug Endpoint
**Endpoint**: `GET /api/v1/sellers/debug`

This endpoint helps troubleshoot database connection and seller data:

```bash
# Test it with:
curl https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/debug
```

Response includes:
- Database connection status
- Total users and sellers count
- Verified vs unverified sellers
- Breakdown by category
- Sample seller data

### 3. ✅ Created Verification Script
**File**: `server/scripts/verifySellers.js`

Run this script to set all sellers as verified:

```bash
cd server
node scripts/verifySellers.js
```

This will:
- Connect to MongoDB
- Show current seller status
- Update all sellers to verified
- Show category breakdown

## Deployment Steps

### Step 1: Deploy Updated Code to Azure

**Option A: Using Git Deploy**
```bash
# From your project root
git add .
git commit -m "Fix: Remove isVerified filter from seller route"
git push azure main
```

**Option B: Using VS Code Azure Extension**
1. Install "Azure App Service" extension
2. Right-click on `server` folder
3. Select "Deploy to Web App"
4. Select your app: `zemen`

**Option C: Using Azure CLI**
```bash
# Create a zip of the server folder
cd server
zip -r ../server.zip .

# Deploy
az webapp deployment source config-zip \
  --resource-group YourResourceGroup \
  --name zemen \
  --src ../server.zip
```

### Step 2: Verify Sellers in Database (Optional but Recommended)

Run the verification script locally:
```bash
cd server
node scripts/verifySellers.js
```

Or update directly in MongoDB Compass/Atlas:
```javascript
db.users.updateMany(
  { role: 'seller' },
  { 
    $set: { 
      'sellerProfile.isVerified': true,
      'sellerProfile.rating': 4.5,
      'sellerProfile.totalSales': 0
    } 
  }
)
```

### Step 3: Restart Azure Web App

```bash
# Using Azure CLI
az webapp restart --name zemen --resource-group YourResourceGroup

# Or in Azure Portal:
# Navigate to your Web App → Overview → Restart
```

### Step 4: Test the Endpoints

**Test Debug Endpoint:**
```bash
curl https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/debug
```

**Test Seller Category Endpoint:**
```bash
curl https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/category/LEATHER
```

**Test from Flutter App:**
The app should now show sellers in the marketplace navigation.

## Verification Checklist

- [ ] Code deployed to Azure
- [ ] Azure Web App restarted
- [ ] Debug endpoint returns sellers: `/api/v1/sellers/debug`
- [ ] Category endpoint returns sellers: `/api/v1/sellers/category/LEATHER`
- [ ] Flutter app shows sellers in marketplace
- [ ] No errors in Azure Application Insights logs

## Common Issues & Solutions

### Issue: Still showing "no seller available"

**Solution 1**: Check if sellers have the correct category
```javascript
// Categories must match exactly (case-sensitive in DB)
'HABESHA KEMIS'
'CHIFFON'
'LEATHER'
'JEWELLERY'
```

**Solution 2**: Verify MongoDB connection
```bash
# Check Azure Application Settings
# Ensure MONGO_URI is set correctly
```

**Solution 3**: Check seller data
```bash
# Use the debug endpoint
curl https://your-app.azurewebsites.net/api/v1/sellers/debug
```

### Issue: 404 on seller routes

**Solution**: Check `web.config` exists in server root:
```xml
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <system.webServer>
    <handlers>
      <add name="iisnode" path="index.js" verb="*" modules="iisnode"/>
    </handlers>
    <rewrite>
      <rules>
        <rule name="DynamicContent">
          <conditions>
            <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="True"/>
          </conditions>
          <action type="Rewrite" url="index.js"/>
        </rule>
      </rules>
    </rewrite>
  </system.webServer>
</configuration>
```

### Issue: MongoDB connection timeout

**Solution**: Whitelist Azure's outbound IPs in MongoDB Atlas:
1. Go to MongoDB Atlas
2. Network Access
3. Add IP Address
4. Add Azure's outbound IPs (or use 0.0.0.0/0 for testing)

## Future Improvements

### 1. Implement Proper Verification System
Add an admin panel to verify sellers manually:

```javascript
// Admin route to verify seller
router.put('/admin/sellers/:id/verify', auth, isAdmin, async (req, res) => {
  const seller = await User.findByIdAndUpdate(
    req.params.id,
    { 
      'sellerProfile.isVerified': true,
      'sellerProfile.verificationDate': new Date()
    },
    { new: true }
  );
  res.json({ success: true, seller });
});
```

### 2. Add Seller Onboarding Flow
- Require business information during registration
- Send verification request to admin
- Notify seller when verified

### 3. Show Unverified Badge
Instead of hiding unverified sellers, show them with a badge:
```javascript
// In frontend
if (!seller.isVerified) {
  return Badge(
    label: 'Pending Verification',
    color: Colors.orange,
  );
}
```

## Related Files Modified

1. ✅ `server/routes/sellerRoutes.js` - Removed isVerified filter, added debug endpoint
2. ✅ `server/scripts/verifySellers.js` - New verification script
3. ✅ `AZURE_DEPLOYMENT_GUIDE.md` - Comprehensive Azure deployment guide

## Testing

After deployment, test with these curl commands:

```bash
# 1. Health check
curl https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/health

# 2. Debug sellers
curl https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/debug

# 3. Get sellers by category
curl https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/category/LEATHER

# 4. Get sellers by category (HABESHA KEMIS - with space)
curl "https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/category/HABESHA%20KEMIS"
```

Expected response from category endpoint:
```json
{
  "success": true,
  "count": 5,
  "category": "LEATHER",
  "sellers": [
    {
      "id": "...",
      "name": "John Doe",
      "businessName": "Dalga Leather Works",
      "businessCategory": "LEATHER",
      "rating": 4.5,
      "isVerified": true
    }
  ]
}
```

---

**Fix Applied**: December 2024  
**Status**: ✅ Ready for deployment  
**Next Step**: Deploy to Azure and test

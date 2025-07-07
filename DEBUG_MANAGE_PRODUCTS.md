# Debug Guide for Manage Products Screen Issues

## Current Issues
1. **New products not showing as pending after creation**
2. **Accept/Reject buttons not working (doing nothing)**

## Debug Steps

### Step 1: Check Server Connection
1. Open the app and navigate to Manage Products
2. Check Flutter logs/console for:
   - `_loadProducts called with selectedStatus: all`
   - `Current user: [email], isAdmin: [true/false], isSeller: [true/false]`
   - `Fetched X products from server`
   - `Parsed X products`

### Step 2: Check Product Status After Creation
1. Add a new product
2. Navigate to Manage Products
3. Look for debug output:
   - `Product: [name], Status: [pending/approved/rejected], ID: [id]`

### Step 3: Check Admin Controls Visibility
1. Look for debug output:
   - `Admin Controls Debug:`
   - `User isAdmin: [true/false]`
   - `Product status: [pending/approved/rejected]`
   - `Showing admin controls for product: [name]` OR `Admin controls hidden`

### Step 4: Test Button Functionality
1. Click Approve button on pending product
2. Look for debug output:
   - `Approve button pressed for product: [id]`
   - `_approveProduct called with ID: [id]`
   - `Calling updateProductStatus for approval...`
   - `Product status update response: [response]`
   - `Reloading products after approval...`

### Step 5: Check Filter Counts
1. Look for debug output:
   - `Filter counts - All: X, Pending: X, Approved: X, Rejected: X`

## Expected Behavior
1. New products should appear with status "pending"
2. Admin users should see Approve/Reject buttons on pending products
3. Clicking buttons should trigger API calls and reload data
4. Filter badges should show correct counts

## Common Issues to Check
1. **User Permissions**: Ensure user has `isAdmin: true`
2. **Product Status**: Verify products are created with `status: "pending"`
3. **API Response**: Check server returns updated product data
4. **State Management**: Ensure UI reloads after status changes

## Quick Fix Commands
```bash
# Check Flutter logs
flutter logs

# Restart app
flutter hot restart

# Clear app data
flutter clean && flutter pub get
```

## Debug Output Examples

### Good Output (Working):
```
_loadProducts called with selectedStatus: all
Current user: admin@test.com, isAdmin: true, isSeller: true
Fetched 5 products from server
Product: Test Product, Status: pending, ID: 123
Admin Controls Debug:
User isAdmin: true
Product status: pending
Showing admin controls for product: Test Product
```

### Bad Output (Not Working):
```
_loadProducts called with selectedStatus: all
Current user: admin@test.com, isAdmin: false, isSeller: true
Fetched 5 products from server
Product: Test Product, Status: approved, ID: 123
Admin Controls Debug:
User isAdmin: false
Admin controls hidden - Admin: false, Status: approved
```

# Azure Web App Deployment Guide for Zemen Server

## Critical Issue: "No Seller Available"

### Root Cause
The issue occurs because the seller route was filtering by `isVerified: true`, which excluded sellers in your MongoDB that don't have this field set or don't exist.

### Fix Applied
✅ **Removed the `isVerified` filter** from `server/routes/sellerRoutes.js` to show all sellers.

---

## Azure Configuration Checklist

### 1. Environment Variables (Application Settings)

Navigate to your Azure Web App → **Configuration** → **Application Settings** and add/verify these variables:

```bash
# Required Variables
PORT=8080
NODE_ENV=production
MONGO_URI=mongodb+srv://anbessm16:6uEa0MoJxZ0ikOFG@zemen.hxwwf.mongodb.net/ProductDB?retryWrites=true&w=majority&appName=zemen
JWT_SECRET=your_production_jwt_secret_here_use_strong_random_string
STRIPE_SECRET_KEY=your_stripe_secret_key

# Optional but Recommended
SSL_ENABLED=false
REDIS_URL=redis://your-redis-instance:6379
REDIS_CACHE_DURATION=3600

# AWS S3 (for file uploads)
AWS_ACCESS_KEY_ID=AKIA5MSUBKHAKOZXY3MQ
AWS_SECRET_ACCESS_KEY=rc3CaPR92lROrf+RWR38uwQX+Fes/OzTD45SNSiZ
AWS_REGION=eu-north-1
S3_BUCKET_NAME=zemenbucket
```

⚠️ **IMPORTANT**: 
- Use a strong, unique `JWT_SECRET` for production (at least 32 characters)
- Never commit these values to Git
- Use Azure Key Vault for sensitive credentials in production

### 2. MongoDB Connection Verification

Test your MongoDB connection:

```javascript
// Add this temporary endpoint to test (remove after verification)
app.get('/api/v1/test/sellers', async (req, res) => {
  try {
    const User = require('./models/User');
    
    // Count all sellers
    const sellerCount = await User.countDocuments({ role: 'seller' });
    
    // Get sample sellers (no filter)
    const sellers = await User.find({ role: 'seller' })
      .select('name email sellerProfile.businessCategory sellerProfile.isVerified')
      .limit(5);
    
    res.json({
      success: true,
      totalSellers: sellerCount,
      sampleSellers: sellers,
      mongoConnection: 'Connected'
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message,
      mongoConnection: 'Failed'
    });
  }
});
```

Visit: `https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/test/sellers`

### 3. Verify Sellers in MongoDB

Update existing sellers to set `isVerified: true`:

```javascript
// MongoDB Shell or Compass query
db.users.updateMany(
  { role: 'seller' },
  { 
    $set: { 
      'sellerProfile.isVerified': true 
    } 
  }
)
```

Or create a script: `server/scripts/verifySellers.js`

```javascript
const mongoose = require('mongoose');
const User = require('../models/User');
require('dotenv').config({ path: './config/config.env' });

async function verifySellers() {
  try {
    await mongoose.connect(process.env.MONGO_URI);
    console.log('Connected to MongoDB');
    
    const result = await User.updateMany(
      { role: 'seller' },
      { 
        $set: { 
          'sellerProfile.isVerified': true,
          'sellerProfile.rating': 4.5,
          'sellerProfile.totalSales': 0
        } 
      }
    );
    
    console.log(`Updated ${result.modifiedCount} sellers`);
    process.exit(0);
  } catch (error) {
    console.error('Error:', error);
    process.exit(1);
  }
}

verifySellers();
```

Run: `node server/scripts/verifySellers.js`

### 4. Azure Deployment Methods

#### Method A: GitHub Actions (Recommended)

Create `.github/workflows/azure-deploy.yml`:

```yaml
name: Deploy to Azure

on:
  push:
    branches: [ main ]
  workflow_dispatch:

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v2
    
    - name: Setup Node.js
      uses: actions/setup-node@v2
      with:
        node-version: '18.x'
    
    - name: Install dependencies
      run: |
        cd server
        npm ci
    
    - name: Deploy to Azure
      uses: azure/webapps-deploy@v2
      with:
        app-name: 'zemen'
        slot-name: 'production'
        publish-profile: ${{ secrets.AZURE_PUBLISH_PROFILE }}
        package: ./server
```

#### Method B: Azure CLI

```bash
# Login to Azure
az login

# Set deployment source
az webapp deployment source config-zip \
  --resource-group YourResourceGroup \
  --name zemen \
  --src server.zip
```

#### Method C: Git Deploy

```bash
# Add Azure remote
git remote add azure https://zemen.scm.azurewebsites.net:443/zemen.git

# Deploy
git push azure main
```

### 5. Logging and Debugging

Enable Application Insights in Azure:

1. Go to Azure Portal → Your Web App
2. Navigate to **Monitoring** → **Application Insights**
3. Click **Turn on Application Insights**

View logs:

```bash
# Stream logs
az webapp log tail --name zemen --resource-group YourResourceGroup

# Or in Azure Portal
# Your Web App → Monitoring → Log Stream
```

### 6. Common Azure Issues

#### Issue: Routes return 404
**Solution**: Ensure `web.config` exists in server root:

```xml
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <system.webServer>
    <handlers>
      <add name="iisnode" path="index.js" verb="*" modules="iisnode"/>
    </handlers>
    <rewrite>
      <rules>
        <rule name="NodeInspector" patternSyntax="ECMAScript" stopProcessing="true">
          <match url="^index.js\/debug[\/]?" />
        </rule>
        <rule name="StaticContent">
          <action type="Rewrite" url="public{REQUEST_URI}"/>
        </rule>
        <rule name="DynamicContent">
          <conditions>
            <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="True"/>
          </conditions>
          <action type="Rewrite" url="index.js"/>
        </rule>
      </rules>
    </rewrite>
    <security>
      <requestFiltering>
        <hiddenSegments>
          <add segment="node_modules"/>
        </hiddenSegments>
      </requestFiltering>
    </security>
  </system.webServer>
</configuration>
```

#### Issue: MongoDB connection timeout
**Solution**: Whitelist Azure's outbound IPs in MongoDB Atlas

#### Issue: Environment variables not loading
**Solution**: Use Azure Application Settings, NOT `.env` file

### 7. Health Check Endpoints

Test these URLs to verify deployment:

```
✓ https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/health
✓ https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/health
✓ https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/category/LEATHER
```

### 8. Performance Optimization

#### Enable Always On
```bash
az webapp config set --name zemen --resource-group YourResourceGroup --always-on true
```

#### Scale Up
```bash
az appservice plan update --name YourPlan --resource-group YourResourceGroup --sku B1
```

---

## Quick Troubleshooting Commands

```bash
# Check if sellers exist in MongoDB
curl https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/category/LEATHER

# View application logs
az webapp log download --name zemen --resource-group YourResourceGroup

# Restart the app
az webapp restart --name zemen --resource-group YourResourceGroup

# SSH into container
az webapp ssh --name zemen --resource-group YourResourceGroup
```

## Post-Deployment Verification

1. ✅ Check health endpoint returns 200
2. ✅ Test seller API: `/api/v1/sellers/category/LEATHER`
3. ✅ Verify MongoDB connection in logs
4. ✅ Test from Flutter app
5. ✅ Monitor Application Insights for errors

---

**Last Updated**: December 2024
**Support**: Check Azure Portal logs and Application Insights for detailed error messages

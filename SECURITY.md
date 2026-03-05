# Security Policy & Best Practices

## 🔒 Security Improvements Implemented (Phase 1 - March 2026)

### Critical Security Fixes

#### 1. **OAuth Credentials Management**
**Issue:** Previously, Google OAuth client IDs were hardcoded in source code as default values, exposing them to potential abuse.

**Fix:** All OAuth credentials now require explicit configuration via `--dart-define` flags at build time.

**Location:** `lib/app/config/config.dart`

**Implementation:**
```dart
// Before (INSECURE - credentials exposed):
static const String googleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue: '981941409293-xxx.apps.googleusercontent.com', // ❌ Exposed
);

// After (SECURE - no defaults):
static const String googleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue: '', // ✅ Empty - must be provided at build time
);
```

**Usage:**
```bash
# Development build
flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=your-dev-id

# Production build
flutter build apk --release \
  --dart-define=GOOGLE_WEB_CLIENT_ID=your-production-id \
  --dart-define=GOOGLE_ANDROID_CLIENT_ID=your-android-id \
  --dart-define=GOOGLE_IOS_CLIENT_ID=your-ios-id
```

#### 2. **Environment Variables Protection**
**Fix:** Added `.env`, `.env.local`, and `.env.*.local` to `.gitignore` to prevent accidental credential commits.

**Template:** Use `.env.example` as a template for local development configuration (never commit actual credentials).

#### 3. **Code Quality & Logging Security**
**Fix:** Removed `avoid_print: ignore` from `analysis_options.yaml` to enforce proper logging practices and prevent accidental debugging output in production.

**Next Step:** Replace all `debugPrint()` calls with structured logging using the Logger service.

---

## 🛡️ Security Best Practices

### For Developers

#### **Never Commit Secrets**
- ❌ Don't hardcode API keys, OAuth credentials, or passwords
- ❌ Don't commit `.env` files
- ✅ Use `.env.example` as templates
- ✅ Use `--dart-define` for builds
- ✅ Store secrets in CI/CD secret management

#### **Build Configuration**

**Local Development:**
```bash
# Option 1: Use --dart-define
flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=dev-id

# Option 2: Create a local .env file (gitignored)
cp .env.example .env
# Edit .env with your dev credentials
# Then use in your IDE/terminal
```

**Production Builds:**
```bash
flutter build apk --release \
  --dart-define=GOOGLE_WEB_CLIENT_ID=$GOOGLE_WEB_CLIENT_ID \
  --dart-define=GOOGLE_ANDROID_CLIENT_ID=$GOOGLE_ANDROID_CLIENT_ID \
  --dart-define=GOOGLE_IOS_CLIENT_ID=$GOOGLE_IOS_CLIENT_ID \
  --dart-define=API_BASE_URL=$API_BASE_URL \
  --dart-define=ENVIRONMENT=production
```

#### **CI/CD Integration**

**GitHub Actions Example:**
```yaml
- name: Build Release APK
  env:
    GOOGLE_WEB_CLIENT_ID: ${{ secrets.GOOGLE_WEB_CLIENT_ID }}
    GOOGLE_ANDROID_CLIENT_ID: ${{ secrets.GOOGLE_ANDROID_CLIENT_ID }}
  run: |
    flutter build apk --release \
      --dart-define=GOOGLE_WEB_CLIENT_ID=$GOOGLE_WEB_CLIENT_ID \
      --dart-define=GOOGLE_ANDROID_CLIENT_ID=$GOOGLE_ANDROID_CLIENT_ID
```

Store your secrets in:
- **GitHub:** Settings > Secrets and variables > Actions
- **GitLab:** Settings > CI/CD > Variables
- **CircleCI:** Project Settings > Environment Variables

#### **Credential Validation**

The app validates OAuth configuration at runtime:
```dart
if (!OAuthConfig.isConfigured) {
  // Credentials not properly configured
  logger.error('OAuth credentials not configured');
}
```

---

## 🔐 Additional Security Measures (Planned)

### Phase 1 Remaining Tasks
- [ ] Implement input validation for all API responses (XSS prevention)
- [ ] Encrypt sensitive data in SharedPreferences using `flutter_secure_storage`
- [ ] Add HTTPS enforcement in API layer
- [ ] Implement structured logging with severity levels

### Phase 2 Security Features
- [ ] Implement email verification flow
- [ ] Add two-factor authentication (2FA)
- [ ] Implement rate limiting for API requests
- [ ] Add CSRF token protection
- [ ] Secure payment method tokenization with encryption

### Phase 3 Advanced Security
- [ ] Security audit of all features
- [ ] Penetration testing
- [ ] OWASP Mobile Top 10 compliance review
- [ ] Implement certificate pinning for API requests

---

## 📋 Security Checklist for Features

When adding new features, ensure:
- [ ] No hardcoded credentials or API keys
- [ ] Input validation on all user inputs
- [ ] Proper error handling (don't expose stack traces to users)
- [ ] Authentication/authorization checks where needed
- [ ] Sensitive data encrypted at rest
- [ ] HTTPS for all API communication
- [ ] Proper session management
- [ ] No logging of sensitive data (passwords, tokens, PII)

---

## 🚨 Reporting Security Issues

If you discover a security vulnerability, please:
1. **DO NOT** create a public GitHub issue
2. Email security concerns to: [security@zemen-app.com](mailto:security@zemen-app.com)
3. Include detailed steps to reproduce
4. Allow 48 hours for initial response

---

## 📚 Security Resources

- [OWASP Mobile Security Testing Guide](https://github.com/OWASP/owasp-mstg)
- [Flutter Security Best Practices](https://docs.flutter.dev/security/security)
- [Google Cloud OAuth 2.0 Best Practices](https://developers.google.com/identity/protocols/oauth2/best-practices)
- [Firebase Security Rules](https://firebase.google.com/docs/rules)

---

**Last Updated:** March 5, 2026  
**Security Audit Status:** Phase 1 Complete - Credentials Secured  
**Next Review:** After Phase 1 completion (all critical security fixes applied)

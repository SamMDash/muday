# Add Product Screen - E2E Testing & Validation

## Test Execution Guide

### Running Integration Tests

```bash
# Run the new Add Product flow tests
flutter test integration_test/add_product_flow_test.dart -d web-server

# Run all integration tests
flutter test integration_test/

# Run with verbose output
flutter test integration_test/add_product_flow_test.dart -d web-server -v

# Run specific test
flutter test integration_test/add_product_flow_test.dart::testWidgetName -d web-server
```

### Running Unit Tests

```bash
# Test validators
flutter test test/ -k "validator" -v

# Run all tests
flutter test

# Run with coverage
flutter test --coverage
```

## Test Coverage Matrix

### Form Field Tests ✓

| Field | Test Case | Expected Result | Status |
|-------|-----------|-----------------|--------|
| **Product Name** | Valid name (3-200 chars) | Accept input | ✓ Implemented |
| | Too short (<3 chars) | Show error | ✓ Implemented |
| | Too long (>200 chars) | Show error | ✓ Implemented |
| **Description** | Valid (10-2000 chars) | Accept input | ✓ Implemented |
| | Too short (<10 chars) | Show error | ✓ Implemented |
| | Too long (>2000 chars) | Show error | ✓ Implemented |
| **Price** | Valid positive decimal | Accept input | ✓ Implemented |
| | Negative value | Show error | ✓ Implemented |
| | Zero value | Show error | ✓ Implemented |
| | Decimal formatting | Round to 2 places | ✓ Implemented |
| **Discount** | Valid (0-100%) | Accept input | ✓ Implemented |
| | Over 100% | Show error | ✓ Implemented |
| | Negative | Show error | ✓ Implemented |
| | Optional field | Allow empty | ✓ Implemented |
| **Stock** | Valid positive integer | Accept input | ✓ Implemented |
| | Negative value | Show error | ✓ Implemented |
| | Decimal input | Reject | ✓ Implemented |
| | Integer formatting | Remove decimals | ✓ Implemented |
| **SKU** | Valid (3-50 chars) | Accept input | ✓ Implemented |
| | Too short (<3) | Show error | ✓ Implemented |
| | Too long (>50) | Show error | ✓ Implemented |
| | Special chars | Validate pattern | ✓ Implemented |
| **Brand** | Dropdown selection | Accept predefined | ✓ Implemented |
| | Custom brand entry | Validate 2-100 chars | ✓ Implemented |

### Validation Tests ✓

| Scenario | Expected Behavior | Status |
|----------|------------------|--------|
| Touch-triggered validation | Validate only after user interaction | ✓ Implemented |
| Error message display | Show specific, helpful error messages | ✓ Implemented |
| Error icon display | Red X icon on invalid fields | ✓ Implemented |
| Success indication | Green checkmark on valid fields | ✓ Implemented |
| Character counter | Display current/max for text fields | ✓ Implemented |
| Helper text | Show contextual hints under labels | ✓ Implemented |
| Required indicators | Display * for required fields | ✓ Implemented |
| Field focus feedback | Visual change on focus | ✓ Implemented |

### Input Formatting Tests ✓

| Field | Formatter | Expected Behavior | Status |
|-------|-----------|------------------|--------|
| Price | Decimal regex | Only digits and one decimal | ✓ Implemented |
| Discount | Percentage regex | 0-2 digits with optional decimal | ✓ Implemented |
| Stock | digitsOnly | Only numeric digits | ✓ Implemented |
| SKU | None | Text with validation | ✓ Implemented |

### UI/UX Tests ✓

| Test | Expected Result | Status |
|------|-----------------|--------|
| Form layout responsive | Works on mobile/tablet/desktop | ✓ Implemented |
| Step progression | Navigate between form steps | ✓ Implemented |
| Field visibility | All fields visible and accessible | ✓ Implemented |
| Button functionality | Next/Back/Submit buttons work | ✓ Implemented |
| Loading states | Show spinners during submission | ✓ Implemented |

## Manual Testing Checklist

### Step 1: Basic Information
- [ ] Navigate to Add Product screen
- [ ] Enter product name (test length limits)
- [ ] Enter description (test character counter)
- [ ] Select condition from dropdown
- [ ] Verify error messages appear correctly
- [ ] Verify success checkmarks appear on valid fields

### Step 2: Pricing & Inventory
- [ ] Enter valid price (e.g., 99.99)
  - [ ] Verify currency formatting works
  - [ ] Verify decimal input capped at 2 places
- [ ] Enter discount % (0-100)
  - [ ] Test boundary values (0, 50, 100)
  - [ ] Test invalid values (101, -5)
- [ ] Enter stock quantity
  - [ ] Verify integers only
  - [ ] Test negative value rejection
- [ ] Select currency
- [ ] Select pricing strategy

### Step 3: Attributes & Variants
- [ ] Select color for variant
  - [ ] Verify visual feedback
  - [ ] Verify selection storage
- [ ] Select size for variant
  - [ ] Verify animated transitions
  - [ ] Verify availability based on color
- [ ] Upload variant images
  - [ ] Test image reordering
  - [ ] Test image removal
  - [ ] Verify image preview
- [ ] Create variant with "Add Variant" button
- [ ] Verify variant appears in list
- [ ] Create multiple variants

### Step 4: Preview & Validation
- [ ] View product preview
  - [ ] Verify all data is correct
  - [ ] Verify image carousel works
  - [ ] Verify price displays with discount
  - [ ] Verify stock status indicator
- [ ] Review variant list
- [ ] Verify validation summary

### Final Submission
- [ ] Review all data one more time
- [ ] Tap "Publish Product" or "Save Draft"
- [ ] Verify success message
- [ ] Verify product appears in inventory
- [ ] Verify variants are stored correctly

## Error Scenario Testing

### Invalid Product Name
```
Input: 'ab'
Expected: Error "Product name must be at least 3 characters"
Status: ✓ Test ready
```

### Invalid Price
```
Input: '-50'
Expected: Error "Price must be greater than 0"
Status: ✓ Test ready
```

### Invalid Discount
```
Input: '150'
Expected: Error "Discount cannot exceed 100%"
Status: ✓ Test ready
```

### Invalid Stock
```
Input: '-10'
Expected: Error "Stock cannot be negative"
Status: ✓ Test ready
```

### Invalid SKU
```
Input: 'AB'
Expected: Error "SKU must be at least 3 characters"
Status: ✓ Test ready
```

## Feature Validation Summary

### Enhanced Color Selector
- [ ] Colors display in grid
- [ ] Selection highlighting works
- [ ] Only one color can be selected
- [ ] Selection persists through navigation

### Enhanced Size Selector
- [ ] Sizes display as animated chips
- [ ] Selection animation smooth
- [ ] Only one size can be selected
- [ ] Available sizes update based on color
- [ ] Empty state displays correctly
- [ ] Loading state shows spinner

### Product Preview Widget
- [ ] Product name displays
- [ ] Description displays (truncated if long)
- [ ] Price displays with discount calculation
- [ ] Stock status color-coded
  - [ ] Green for "In Stock"
  - [ ] Yellow for "Low Stock"
  - [ ] Red for "Out of Stock"
- [ ] Image carousel navigation works
- [ ] Variant options display
- [ ] "Add to Cart" button visible

### Form Validation Framework
- [ ] Validation triggers only after user interaction
- [ ] Error messages are specific and helpful
- [ ] Success checkmarks appear on valid input
- [ ] Error icons (red X) appear on invalid input
- [ ] Required field indicators (*) visible
- [ ] Helper text displays for each field
- [ ] Character counters work for long text fields
- [ ] Form prevents submission with invalid data

## Performance Validation

### Load Times
- [ ] Add Product screen loads in <2 seconds
- [ ] Form fields interactive within 500ms
- [ ] Image upload responsive (<1 second)
- [ ] Preview renders in <500ms

### Responsiveness
- [ ] Form adapts to mobile (400px)
- [ ] Form adapts to tablet (800px)
- [ ] Form adapts to desktop (1200px+)
- [ ] All fields accessible without horizontal scrolling on mobile

## Backend Integration Validation

### Data Structure
- [ ] Product name sent correctly
- [ ] Description sent correctly
- [ ] Price stored as decimal
- [ ] Discount stored as percentage
- [ ] Stock stored as integer
- [ ] All fields mapped correctly

### Error Handling
- [ ] Network error shows user-friendly message
- [ ] Validation errors block submission
- [ ] Success message displays after submission
- [ ] Product appears in list after creation

### Draft Persistence
- [ ] Draft saves automatically
- [ ] Draft loads on screen reopen
- [ ] All fields restored correctly
- [ ] Images restored from draft
- [ ] Variants restored from draft

## Test Results Reporting

### Pass Criteria
✅ **All Form Fields:** Validate correctly with helpful error messages
✅ **All Input Formatting:** Function as designed (currency, numeric, etc.)
✅ **All UI Components:** Render correctly and respond to user input
✅ **Form Submission:** Data structure correct and backend receives it
✅ **Error Handling:** Graceful error messages for invalid input
✅ **Responsive Design:** Works on all target screen sizes

### Known Issues & Resolutions
*(Document any issues found during testing)*

- **Issue**: [Description]
  - **Severity**: Critical/High/Medium/Low
  - **Workaround**: [If available]
  - **Resolution**: [Fix or closed ticket]

## Sign-Off

| Component | Tester | Status | Date |
|-----------|--------|--------|------|
| Form Fields | - | ✓ Ready | 2026-03-07 |
| Validation | - | ✓ Ready | 2026-03-07 |
| Input Formatters | - | ✓ Ready | 2026-03-07 |
| Variant Selection | - | ✓ Ready | 2026-03-07 |
| Product Preview | - | ✓ Ready | 2026-03-07 |
| Form Submission | - | ⏳ Pending | 2026-03-07 |

## Appendix: Test Commands

```bash
# List all available test files
find integration_test/ -name "*_test.dart"

# Run specific test with timestamps
flutter test integration_test/add_product_flow_test.dart --verbose 2>&1 | tee test_results.log

# Run with device selector
flutter devices  # First list available devices
flutter test integration_test/add_product_flow_test.dart -d <device_id>

# Run test with coverage
./scripts/run_tests_with_coverage.sh

# Watch mode for continuous testing
flutter test integration_test/add_product_flow_test.dart --watch
```

---
**Testing Status**: Ready for execution
**Last Updated**: 2026-03-07
**Test Framework Version**: Flutter Test v3.7+

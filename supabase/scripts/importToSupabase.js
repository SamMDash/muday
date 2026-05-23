#!/usr/bin/env node
const fs = require('fs').promises;
const path = require('path');
const { createClient } = require('@supabase/supabase-js');
const { v5: uuidv5, v4: uuidv4 } = require('uuid');

const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!SUPABASE_URL || !SUPABASE_KEY) {
  console.error('SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY must be set in env');
  process.exit(1);
}

const supabase = createClient(SUPABASE_URL, SUPABASE_KEY, { auth: { persistSession: false } });
const IN_DIR = path.resolve(__dirname, '..', 'tmp', 'mongo-exports');

// Namespace for deterministic UUID v5 generation
const MY_NAMESPACE = '6ba7b810-9dad-11d1-80b4-00c04fd430c8'; 

const COLLECTION_MAP = {
  'users': { table: 'users', transformer: transformUser },
  'products': { table: 'products', transformer: transformProduct },
  'orders': { table: 'orders', transformer: transformOrder },
  'carts': { table: 'carts', transformer: transformCart },
  'wishlists': { table: 'wishlists', transformer: transformWishlist },
  'reviews': { table: 'reviews', transformer: transformReview },
  'notifications': { table: 'notifications', transformer: transformNotification },
  'discounts': { table: 'discounts', transformer: transformDiscount },
  'addresses': { table: 'addresses', transformer: transformAddress },
  'paymentmethods': { table: 'payment_methods', transformer: transformPaymentMethod },
  'navigations': { table: 'navigation', transformer: transformNavigation },
  'chatmessages': { table: 'chat_messages', transformer: transformChatMessage },
  'attributedefinitions': { table: 'attribute_definitions', transformer: transformAttributeDefinition },
  'attributevalues': { table: 'attribute_values', transformer: transformAttributeValue },
};

// Track existing users to prevent FK violations
const existingUserIds = new Set();

function mongoToUUID(mongoId) {
  if (!mongoId) return uuidv4();
  const idStr = String(mongoId);
  return uuidv5(idStr, MY_NAMESPACE);
}

function transformUser(doc) {
  const id = mongoToUUID(doc._id);
  existingUserIds.add(id);
  return {
    mongo_id: String(doc._id),
    id: id,
    name: doc.name || 'Unknown',
    email: doc.email,
    password: doc.password || 'migrated_user',
    role: doc.role || 'buyer',
    email_verified: doc.emailVerified || false,
    registration_type: doc.registrationType || 'admin',
    email_verification_token: doc.emailVerificationToken,
    email_verification_token_expiry: doc.emailVerificationTokenExpiry,
    social_provider: doc.socialProvider,
    blocked: doc.blocked || false,
    registration_fee_paid: doc.registrationFeePaid || false,
    photo_url: doc.photoUrl,
    device_token: doc.deviceToken,
    device_tokens: JSON.stringify(doc.deviceTokens || []),
    notification_preferences: JSON.stringify(doc.notificationPreferences || {}),
    seller_profile: doc.sellerProfile ? JSON.stringify(doc.sellerProfile) : null,
    created_at: doc.createdAt,
    updated_at: doc.updatedAt || doc.createdAt
  };
}

function transformProduct(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    name: doc.name || 'Unnamed Product',
    description: doc.description || '',
    manufacturer: doc.manufacturer,
    price: doc.price || 0,
    pricing_strategy: doc.pricingStrategy || 'fixed',
    brand: doc.brand || 'Generic',
    category: doc.category || 'Other',
    section: doc.section,
    material: doc.material,
    style: doc.style,
    occasion: doc.occasion || [],
    images: doc.images || [],
    thumbnail_url: doc.thumbnailUrl,
    count_in_stock: doc.countInStock || 0,
    discount: doc.discount || 0,
    currency: doc.currency || 'USD',
    original_price: doc.originalPrice,
    is_new_arrival: doc.isNewArrival || false,
    is_bestseller: doc.isBestseller || false,
    is_on_sale: doc.isOnSale || false,
    rating: doc.rating || 0,
    num_reviews: doc.numReviews || 0,
    specifications: doc.specifications || [],
    care_instructions: doc.careInstructions || [],
    features: doc.features || [],
    tags: doc.tags || [],
    sku: doc.sku,
    status: doc.status || 'pending',
    seller_id: mongoToUUID(doc.seller),
    rejection_reason: doc.rejectionReason,
    slug: doc.slug,
    meta_description: doc.metaDescription,
    keywords: doc.keywords || [],
    created_at: doc.createdAt,
    updated_at: doc.updatedAt || doc.createdAt,
    approved_at: doc.approvedAt
  };
}

function transformOrder(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    user_id: mongoToUUID(doc.user),
    order_items: (doc.orderItems || []).map(item => ({
      product_id: mongoToUUID(item.product),
      name: item.name,
      qty: item.qty,
      price: item.price,
      image: item.image
    })),
    shipping_address: doc.shippingAddress || {},
    payment_method: doc.paymentMethod || 'Not Specified',
    payment_result: doc.paymentResult || {},
    tax_price: doc.taxPrice || 0,
    shipping_price: doc.shippingPrice || 0,
    total_price: doc.totalPrice || 0,
    is_paid: doc.isPaid || false,
    paid_at: doc.paidAt,
    is_delivered: doc.isDelivered || false,
    delivered_at: doc.deliveredAt,
    status: doc.status || 'pending',
    tracking_number: doc.tracking_number || doc.trackingNumber,
    created_at: doc.createdAt,
    updated_at: doc.updatedAt || doc.createdAt
  };
}

function transformCart(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    user_id: mongoToUUID(doc.user),
    cart_items: (doc.cartItems || []).map(item => ({
      product_id: mongoToUUID(item.product),
      qty: item.qty
    })),
    discount_code: doc.discountCode,
    discount_amount: doc.discountAmount || 0,
    discount_id: doc.discountId ? mongoToUUID(doc.discountId) : null,
    updated_at: doc.updatedAt
  };
}

function transformWishlist(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    user_id: mongoToUUID(doc.user),
    product_ids: (doc.products || []).map(p => mongoToUUID(p)),
    created_at: doc.createdAt,
    updated_at: doc.updatedAt
  };
}

function transformReview(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    user_id: mongoToUUID(doc.userId || doc.user),
    user_name: doc.userName || 'User',
    user_image: doc.userImage,
    product_id: mongoToUUID(doc.productId || doc.product),
    rating: doc.rating || 5,
    title: doc.title || 'Review',
    comment: doc.comment || '',
    helpful_count: doc.helpfulCount || 0,
    helpful_marked_by: doc.helpfulMarkedBy || [],
    created_at: doc.createdAt,
    updated_at: doc.updatedAt
  };
}

function transformNotification(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    user_id: mongoToUUID(doc.user),
    title: doc.title || '',
    body: doc.body || '',
    type: doc.type || 'system',
    channel: doc.channel || 'in_app',
    priority: doc.priority || 'normal',
    data: doc.data || {},
    is_read: doc.isRead || false,
    read_at: doc.readAt,
    created_at: doc.createdAt,
    updated_at: doc.updatedAt
  };
}

function transformDiscount(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    code: doc.code,
    description: doc.description,
    discount_type: doc.discountType,
    discount_value: doc.discountValue,
    min_purchase_amount: doc.minPurchaseAmount,
    max_uses: doc.maxUses,
    used_count: doc.usedCount || 0,
    is_active: doc.isActive !== false,
    valid_from: doc.validFrom,
    valid_until: doc.validUntil,
    applicable_categories: doc.applicableCategories || [],
    created_at: doc.createdAt,
    updated_at: doc.updatedAt
  };
}

function transformAddress(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    user_id: mongoToUUID(doc.user),
    label: doc.label,
    address_line: doc.address || doc.addressLine || doc.address_line || 'No Address',
    city: doc.city || 'Unknown',
    postal_code: doc.postalCode || '0000',
    country: doc.country || 'Ethiopia',
    phone_number: doc.phone || doc.phoneNumber,
    is_default: doc.isDefault || false,
    created_at: doc.createdAt,
    updated_at: doc.updatedAt
  };
}

function transformPaymentMethod(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    user_id: mongoToUUID(doc.user),
    card_number_last_four: doc.cardNumberLastFour,
    card_holder_name: doc.cardHolderName,
    expiry_month: doc.expiryMonth,
    expiry_year: doc.expiryYear,
    card_type: doc.cardType,
    is_default: doc.isDefault || false,
    stripe_payment_method_id: doc.stripePaymentMethodId,
    created_at: doc.createdAt,
    updated_at: doc.updatedAt
  };
}

function transformNavigation(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    name: doc.name || '',
    display_name: doc.displayName || '',
    slug: doc.slug || '',
    primary_category: doc.parent?.primary,
    secondary_category: doc.parent?.secondary,
    section: doc.parent?.section,
    urls: doc.urls || {},
    parent_data: doc.parent || {},
    is_active: doc.isActive !== false,
    sort_order: doc.sortOrder || 0,
    created_at: doc.createdAt,
    updated_at: doc.updatedAt
  };
}

function transformChatMessage(doc) {
  const senderId = mongoToUUID(doc.sender);
  const receiverId = mongoToUUID(doc.receiver);

  if (!existingUserIds.has(senderId) || !existingUserIds.has(receiverId)) {
    return null;
  }

  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    sender_id: senderId,
    receiver_id: receiverId,
    message: doc.message || doc.text || 'Empty message',
    is_read: doc.isRead || false,
    created_at: doc.createdAt
  };
}

function transformAttributeDefinition(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    name: doc.name || '',
    display_name: doc.displayName || '',
    data_type: doc.dataType,
    is_filterable: doc.isFilterable || false,
    is_searchable: doc.isSearchable || false,
    created_at: doc.createdAt
  };
}

function transformAttributeValue(doc) {
  return {
    mongo_id: String(doc._id),
    id: mongoToUUID(doc._id),
    attribute_id: mongoToUUID(doc.attributeId),
    product_id: mongoToUUID(doc.productId),
    value: doc.value || '',
    created_at: doc.createdAt
  };
}

async function clearTables() {
  console.log('🧹 Cleaning up database tables...');
  // Delete in reverse order of dependencies
  const tablesToClear = [
    'chat_messages',
    'reviews',
    'orders',
    'carts',
    'wishlists',
    'addresses',
    'payment_methods',
    'notifications',
    'attribute_values',
    'attribute_definitions',
    'product_variants',
    'products',
    'users',
    'discounts',
    'navigation'
  ];

  for (const table of tablesToClear) {
    try {
      const { error } = await supabase.from(table).delete().neq('mongo_id', 'none');
      if (error) {
        // If delete fails, try a broader query
        await supabase.from(table).delete().not('id', 'is', null);
      }
    } catch (e) {
      console.log(`⚠️  Skipping clear for ${table}: ${e.message}`);
    }
  }
}

async function importFile(collectionName) {
  const config = COLLECTION_MAP[collectionName];
  if (!config) return;

  const file = `${collectionName}.json`;
  const filePath = path.join(IN_DIR, file);
  
  try {
    const raw = await fs.readFile(filePath, 'utf8');
    const docs = JSON.parse(raw || '[]');
    if (!docs.length) return;

    const { table, transformer } = config;
    const transformed = docs.map(transformer).filter(d => d !== null);

    const chunkSize = 50;
    for (let i = 0; i < transformed.length; i += chunkSize) {
      const chunk = transformed.slice(i, i + chunkSize);
      const { error } = await supabase.from(table).upsert(chunk, { onConflict: 'mongo_id' });
      if (error) {
        console.error(`❌ Error in ${table}:`, error.message);
      } else {
        console.log(`✅ ${table}: +${chunk.length} rows`);
      }
    }
  } catch (err) {
    if (err.code !== 'ENOENT') console.error(`❌ Error processing ${file}:`, err.message);
  }
}

async function run() {
  try {
    console.log('🚀 Starting clean deterministic migration...');
    
    // 1. Wipe everything first
    await clearTables();

    // 2. Users (Core dependency)
    await importFile('users');
    
    // 3. Products (Depends on users)
    await importFile('products');
    
    // 4. Everything else
    const remaining = ['reviews', 'orders', 'discounts', 'carts', 'wishlists', 'notifications', 'addresses', 'paymentmethods', 'navigations', 'chatmessages', 'attributedefinitions', 'attributevalues'];
    for (const collection of remaining) {
      await importFile(collection);
    }

    console.log('\n✨ Migration complete!');
  } catch (err) {
    console.error('Fatal error:', err);
    process.exit(1);
  }
}

run();

import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:flutter/foundation.dart';

/// GraphQL client service for API operations
class GraphQLService {
  static GraphQLService? _instance;
  static GraphQLService get instance => _instance ??= GraphQLService._internal();
  
  GraphQLService._internal();
  
  late GraphQLClient _client;
  
  /// Initialize GraphQL client
  Future<void> initialize() async {
    final httpLink = HttpLink('${ApiConfig.baseUrl}/graphql');
    
    final authLink = AuthLink(
      getToken: () async {
        final token = await TokenStorage.getToken();
        return token != null ? 'Bearer $token' : null;
      },
    );
    
    final link = authLink.concat(httpLink);
    
    _client = GraphQLClient(
      link: link,
      cache: GraphQLCache(store: HiveStore()),
      defaultPolicies: DefaultPolicies(
        watchQuery: Policies(
          errorPolicy: ErrorPolicy.all,
          fetchPolicy: FetchPolicy.cacheAndNetwork,
        ),
        query: Policies(
          errorPolicy: ErrorPolicy.all,
          fetchPolicy: FetchPolicy.cacheFirst,
        ),
      ),
    );
  }
  
  /// Get GraphQL client instance
  GraphQLClient get client => _client;
  
  /// Execute a GraphQL query
  Future<QueryResult> query({
    required String query,
    Map<String, dynamic>? variables,
    FetchPolicy? fetchPolicy,
  }) async {
    final options = QueryOptions(
      document: gql(query),
      variables: variables ?? {},
      fetchPolicy: fetchPolicy ?? FetchPolicy.cacheFirst,
      errorPolicy: ErrorPolicy.all,
    );
    
    try {
      final result = await _client.query(options);
      if (kDebugMode && result.hasException) {
        print('GraphQL Query Error: ${result.exception}');
      }
      return result;
    } catch (e) {
      if (kDebugMode) {
        print('GraphQL Query Exception: $e');
      }
      rethrow;
    }
  }
  
  /// Execute a GraphQL mutation
  Future<QueryResult> mutate({
    required String mutation,
    Map<String, dynamic>? variables,
    FetchPolicy? fetchPolicy,
  }) async {
    final options = MutationOptions(
      document: gql(mutation),
      variables: variables ?? {},
      fetchPolicy: fetchPolicy ?? FetchPolicy.networkOnly,
      errorPolicy: ErrorPolicy.all,
    );
    
    try {
      final result = await _client.mutate(options);
      if (kDebugMode && result.hasException) {
        print('GraphQL Mutation Error: ${result.exception}');
      }
      return result;
    } catch (e) {
      if (kDebugMode) {
        print('GraphQL Mutation Exception: $e');
      }
      rethrow;
    }
  }
  
  /// Subscribe to GraphQL subscription
  Stream<QueryResult> subscribe({
    required String subscription,
    Map<String, dynamic>? variables,
  }) {
    final options = SubscriptionOptions(
      document: gql(subscription),
      variables: variables ?? {},
    );
    
    return _client.subscribe(options);
  }
  
  /// Clear GraphQL cache
  Future<void> clearCache() async {
    await _client.cache.store.reset();
  }
  
  /// Dispose resources
  void dispose() {
    // GraphQL client doesn't need explicit disposal
  }
}

/// GraphQL queries for common operations
class GraphQLQueries {
  /// Get products with pagination
  static const String getProducts = '''
    query GetProducts(\$page: Int, \$limit: Int, \$category: String, \$search: String) {
      products(page: \$page, limit: \$limit, category: \$category, search: \$search) {
        items {
          id
          name
          description
          price
          discount
          imageUrl
          thumbnailUrl
          category
          brand
          countInStock
          rating
          numReviews
          isFeatured
          createdAt
          updatedAt
        }
        pagination {
          currentPage
          totalPages
          totalItems
          hasNext
          hasPrev
        }
      }
    }
  ''';
  
  /// Get product by ID
  static const String getProduct = '''
    query GetProduct(\$id: ID!) {
      product(id: \$id) {
        id
        name
        description
        price
        discount
        imageUrl
        thumbnailUrl
        images
        category
        brand
        countInStock
        rating
        numReviews
        isFeatured
        colors
        sizes
        material
        reviews {
          id
          rating
          comment
          user {
            name
            avatar
          }
          createdAt
        }
      }
    }
  ''';
  
  /// Get user orders
  static const String getUserOrders = '''
    query GetUserOrders(\$page: Int, \$limit: Int) {
      userOrders(page: \$page, limit: \$limit) {
        items {
          id
          orderItems {
            id
            name
            qty
            price
            image
          }
          shippingAddress {
            address
            city
            postalCode
            country
          }
          paymentMethod
          taxPrice
          shippingPrice
          totalPrice
          isPaid
          paidAt
          isDelivered
          deliveredAt
          status
          createdAt
        }
        pagination {
          currentPage
          totalPages
          totalItems
        }
      }
    }
  ''';
  
  /// Get real-time inventory updates subscription
  static const String inventoryUpdates = '''
    subscription InventoryUpdates(\$productIds: [ID!]) {
      inventoryUpdate(productIds: \$productIds) {
        productId
        countInStock
        price
        discount
        lastUpdated
      }
    }
  ''';
}

/// GraphQL mutations for data modification
class GraphQLMutations {
  /// Add item to cart
  static const String addToCart = '''
    mutation AddToCart(\$productId: ID!, \$qty: Int!) {
      addToCart(productId: \$productId, qty: \$qty) {
        id
        items {
          id
          productId
          name
          qty
          price
          image
        }
        totalPrice
      }
    }
  ''';
  
  /// Update cart item quantity
  static const String updateCartItem = '''
    mutation UpdateCartItem(\$productId: ID!, \$qty: Int!) {
      updateCartItem(productId: \$productId, qty: \$qty) {
        id
        items {
          id
          productId
          name
          qty
          price
          image
        }
        totalPrice
      }
    }
  ''';
  
  /// Create order
  static const String createOrder = '''
    mutation CreateOrder(\$input: CreateOrderInput!) {
      createOrder(input: \$input) {
        id
        orderItems {
          id
          name
          qty
          price
          image
        }
        shippingAddress {
          address
          city
          postalCode
          country
        }
        paymentMethod
        taxPrice
        shippingPrice
        totalPrice
        status
        createdAt
      }
    }
  ''';
}
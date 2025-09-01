import 'package:flutter/material.dart';

class LocalizationService {
  static const Map<String, Map<String, String>> _localizedStrings = {
    'en': {
      // App general
      'app_name': 'Zemen',
      'welcome': 'Welcome',
      'continue': 'Continue',
      'cancel': 'Cancel',
      'save': 'Save',
      'done': 'Done',
      'yes': 'Yes',
      'no': 'No',
      'ok': 'OK',
      'error': 'Error',
      'success': 'Success',
      'loading': 'Loading...',
      
      // Navigation
      'home': 'Home',
      'shop': 'Shop',
      'cart': 'Cart',
      'wishlist': 'Wishlist',
      'profile': 'Profile',
      'search': 'Search',
      'categories': 'Categories',
      'orders': 'Orders',
      'settings': 'Settings',
      
      // Authentication
      'login': 'Log In',
      'register': 'Sign Up',
      'logout': 'Log Out',
      'email': 'Email',
      'password': 'Password',
      'forgot_password': 'Forgot Password?',
      'create_account': 'Create Account',
      'sign_in_with_google': 'Sign in with Google',
      
      // Shopping
      'add_to_cart': 'Add to Cart',
      'add_to_wishlist': 'Add to Wishlist',
      'remove_from_cart': 'Remove from Cart',
      'remove_from_wishlist': 'Remove from Wishlist',
      'checkout': 'Checkout',
      'total': 'Total',
      'subtotal': 'Subtotal',
      'tax': 'Tax',
      'shipping': 'Shipping',
      'discount': 'Discount',
      'apply_discount': 'Apply Discount',
      'discount_code': 'Discount Code',
      'enter_discount_code': 'Enter discount code',
      
      // Product
      'price': 'Price',
      'description': 'Description',
      'reviews': 'Reviews',
      'rating': 'Rating',
      'size': 'Size',
      'color': 'Color',
      'quantity': 'Quantity',
      'in_stock': 'In Stock',
      'out_of_stock': 'Out of Stock',
      
      // Orders
      'order_history': 'Order History',
      'track_order': 'Track Order',
      'order_details': 'Order Details',
      'order_placed': 'Order Placed',
      'order_confirmed': 'Order Confirmed',
      'processing': 'Processing',
      'shipped': 'Shipped',
      'delivered': 'Delivered',
      'cancelled': 'Cancelled',
      
      // Help & Support
      'help_center': 'Help Center',
      'faq': 'Frequently Asked Questions',
      'customer_support': 'Customer Support',
      'contact_us': 'Contact Us',
      'terms_of_service': 'Terms of Service',
      'privacy_policy': 'Privacy Policy',
      'live_chat': 'Live Chat',
      
      // Settings
      'language': 'Language',
      'currency': 'Currency',
      'notifications': 'Notifications',
      'account_info': 'Account Information',
      'shipping_address': 'Shipping Address',
      'payment_methods': 'Payment Methods',
      
      // Messages
      'added_to_cart': 'Added to cart',
      'removed_from_cart': 'Removed from cart',
      'added_to_wishlist': 'Added to wishlist',
      'removed_from_wishlist': 'Removed from wishlist',
      'order_placed_success': 'Your order has been placed successfully!',
      'payment_failed': 'Payment failed. Please try again.',
      'network_error': 'Network error. Please check your connection.',
    },
    
    'es': {
      // App general
      'app_name': 'Zemen',
      'welcome': 'Bienvenido',
      'continue': 'Continuar',
      'cancel': 'Cancelar',
      'save': 'Guardar',
      'done': 'Hecho',
      'yes': 'Sí',
      'no': 'No',
      'ok': 'OK',
      'error': 'Error',
      'success': 'Éxito',
      'loading': 'Cargando...',
      
      // Navigation
      'home': 'Inicio',
      'shop': 'Tienda',
      'cart': 'Carrito',
      'wishlist': 'Lista de Deseos',
      'profile': 'Perfil',
      'search': 'Buscar',
      'categories': 'Categorías',
      'orders': 'Pedidos',
      'settings': 'Configuración',
      
      // Authentication
      'login': 'Iniciar Sesión',
      'register': 'Registrarse',
      'logout': 'Cerrar Sesión',
      'email': 'Correo Electrónico',
      'password': 'Contraseña',
      'forgot_password': '¿Olvidaste tu contraseña?',
      'create_account': 'Crear Cuenta',
      'sign_in_with_google': 'Iniciar sesión con Google',
      
      // Shopping
      'add_to_cart': 'Añadir al Carrito',
      'add_to_wishlist': 'Añadir a Lista de Deseos',
      'remove_from_cart': 'Eliminar del Carrito',
      'remove_from_wishlist': 'Eliminar de Lista de Deseos',
      'checkout': 'Finalizar Compra',
      'total': 'Total',
      'subtotal': 'Subtotal',
      'tax': 'Impuesto',
      'shipping': 'Envío',
      'discount': 'Descuento',
      'apply_discount': 'Aplicar Descuento',
      'discount_code': 'Código de Descuento',
      'enter_discount_code': 'Ingresa código de descuento',
      
      // Product
      'price': 'Precio',
      'description': 'Descripción',
      'reviews': 'Reseñas',
      'rating': 'Calificación',
      'size': 'Talla',
      'color': 'Color',
      'quantity': 'Cantidad',
      'in_stock': 'En Stock',
      'out_of_stock': 'Agotado',
      
      // Orders
      'order_history': 'Historial de Pedidos',
      'track_order': 'Rastrear Pedido',
      'order_details': 'Detalles del Pedido',
      'order_placed': 'Pedido Realizado',
      'order_confirmed': 'Pedido Confirmado',
      'processing': 'Procesando',
      'shipped': 'Enviado',
      'delivered': 'Entregado',
      'cancelled': 'Cancelado',
      
      // Help & Support
      'help_center': 'Centro de Ayuda',
      'faq': 'Preguntas Frecuentes',
      'customer_support': 'Atención al Cliente',
      'contact_us': 'Contáctanos',
      'terms_of_service': 'Términos de Servicio',
      'privacy_policy': 'Política de Privacidad',
      'live_chat': 'Chat en Vivo',
      
      // Settings
      'language': 'Idioma',
      'currency': 'Moneda',
      'notifications': 'Notificaciones',
      'account_info': 'Información de la Cuenta',
      'shipping_address': 'Dirección de Envío',
      'payment_methods': 'Métodos de Pago',
      
      // Messages
      'added_to_cart': 'Añadido al carrito',
      'removed_from_cart': 'Eliminado del carrito',
      'added_to_wishlist': 'Añadido a lista de deseos',
      'removed_from_wishlist': 'Eliminado de lista de deseos',
      'order_placed_success': '¡Tu pedido se ha realizado exitosamente!',
      'payment_failed': 'Pago fallido. Por favor, inténtalo de nuevo.',
      'network_error': 'Error de red. Verifica tu conexión.',
    },
    
    'fr': {
      // App general
      'app_name': 'Zemen',
      'welcome': 'Bienvenue',
      'continue': 'Continuer',
      'cancel': 'Annuler',
      'save': 'Sauvegarder',
      'done': 'Terminé',
      'yes': 'Oui',
      'no': 'Non',
      'ok': 'OK',
      'error': 'Erreur',
      'success': 'Succès',
      'loading': 'Chargement...',
      
      // Navigation
      'home': 'Accueil',
      'shop': 'Boutique',
      'cart': 'Panier',
      'wishlist': 'Liste de Souhaits',
      'profile': 'Profil',
      'search': 'Rechercher',
      'categories': 'Catégories',
      'orders': 'Commandes',
      'settings': 'Paramètres',
      
      // Authentication
      'login': 'Se Connecter',
      'register': 'S\'inscrire',
      'logout': 'Se Déconnecter',
      'email': 'Email',
      'password': 'Mot de Passe',
      'forgot_password': 'Mot de passe oublié?',
      'create_account': 'Créer un Compte',
      'sign_in_with_google': 'Se connecter avec Google',
      
      // Shopping
      'add_to_cart': 'Ajouter au Panier',
      'add_to_wishlist': 'Ajouter à la Liste de Souhaits',
      'remove_from_cart': 'Retirer du Panier',
      'remove_from_wishlist': 'Retirer de la Liste de Souhaits',
      'checkout': 'Passer Commande',
      'total': 'Total',
      'subtotal': 'Sous-total',
      'tax': 'Taxe',
      'shipping': 'Expédition',
      'discount': 'Remise',
      'apply_discount': 'Appliquer la Remise',
      'discount_code': 'Code de Remise',
      'enter_discount_code': 'Entrez le code de remise',
      
      // Product
      'price': 'Prix',
      'description': 'Description',
      'reviews': 'Avis',
      'rating': 'Note',
      'size': 'Taille',
      'color': 'Couleur',
      'quantity': 'Quantité',
      'in_stock': 'En Stock',
      'out_of_stock': 'Rupture de Stock',
      
      // Orders
      'order_history': 'Historique des Commandes',
      'track_order': 'Suivre la Commande',
      'order_details': 'Détails de la Commande',
      'order_placed': 'Commande Passée',
      'order_confirmed': 'Commande Confirmée',
      'processing': 'Traitement',
      'shipped': 'Expédiée',
      'delivered': 'Livrée',
      'cancelled': 'Annulée',
      
      // Help & Support
      'help_center': 'Centre d\'Aide',
      'faq': 'Questions Fréquentes',
      'customer_support': 'Support Client',
      'contact_us': 'Nous Contacter',
      'terms_of_service': 'Conditions de Service',
      'privacy_policy': 'Politique de Confidentialité',
      'live_chat': 'Chat en Direct',
      
      // Settings
      'language': 'Langue',
      'currency': 'Devise',
      'notifications': 'Notifications',
      'account_info': 'Informations du Compte',
      'shipping_address': 'Adresse de Livraison',
      'payment_methods': 'Méthodes de Paiement',
      
      // Messages
      'added_to_cart': 'Ajouté au panier',
      'removed_from_cart': 'Retiré du panier',
      'added_to_wishlist': 'Ajouté à la liste de souhaits',
      'removed_from_wishlist': 'Retiré de la liste de souhaits',
      'order_placed_success': 'Votre commande a été passée avec succès!',
      'payment_failed': 'Paiement échoué. Veuillez réessayer.',
      'network_error': 'Erreur réseau. Vérifiez votre connexion.',
    },
  };

  static String translate(String key, [String locale = 'en']) {
    final translations = _localizedStrings[locale];
    if (translations == null) {
      return _localizedStrings['en']![key] ?? key;
    }
    return translations[key] ?? _localizedStrings['en']![key] ?? key;
  }

  static List<Locale> get supportedLocales => [
    const Locale('en', 'US'),
    const Locale('es', 'ES'),
    const Locale('fr', 'FR'),
  ];

  static List<String> get supportedLanguageCodes => ['en', 'es', 'fr'];
  
  static Map<String, String> get languageNames => {
    'en': 'English',
    'es': 'Español',
    'fr': 'Français',
  };
}
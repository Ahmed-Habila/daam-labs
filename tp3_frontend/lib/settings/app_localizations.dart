import 'package:flutter/material.dart';

class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('fr')];
  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  String text(String key, [Map<String, Object?> values = const {}]) {
    final translation = (locale.languageCode == 'fr' ? _french : _english)[key];
    var result = translation ?? _english[key] ?? key;
    for (final entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', '${entry.value}');
    }
    return result;
  }

  static const _english = <String, String>{
    'settings': 'Settings',
    'language': 'Language',
    'english': 'English',
    'french': 'French',
    'appearance': 'Appearance',
    'darkMode': 'Dark mode',
    'darkModeDescription': 'Use a dark color theme',
    'settingsSaveError': 'Could not save your settings.',
    'welcomeBack': 'Welcome back',
    'createAccountTitle': 'Create your account',
    'registerSubtitle': 'Register to browse and order medicines.',
    'loginSubtitle': 'Sign in to continue to your pharmacy.',
    'fullName': 'Full name',
    'email': 'Email',
    'password': 'Password',
    'enterName': 'Enter your name',
    'validEmail': 'Enter a valid email address',
    'enterPassword': 'Enter your password',
    'passwordLength': 'Use at least 8 characters',
    'createAccount': 'Create account',
    'signIn': 'Sign in',
    'alreadyHaveAccount': 'Already have an account? Sign in',
    'newHere': 'New here? Create an account',
    'medicines': 'Medicines',
    'orderHistory': 'Order history',
    'shoppingCart': 'Shopping cart',
    'signOut': 'Sign out',
    'helloName': 'Hello, {name}',
    'signedInAs': 'Signed in as {role} · Account ID: {id}',
    'searchMedicines': 'Search medicines',
    'searchHint': 'Search by name or description',
    'clearSearch': 'Clear search',
    'tryAgain': 'Try again',
    'noMedicines': 'No medicines are available right now.',
    'noSearchResults': 'No medicines match your search.',
    'price': 'Price',
    'available': 'Available: {quantity}',
    'viewDetails': 'View details',
    'medicineDetails': 'Medicine details',
    'description': 'Description',
    'noDescriptionAvailable': 'No description available.',
    'availableQuantity': 'Available quantity',
    'addToCart': 'Add to cart',
    'outOfStock': 'Out of stock',
    'stockLimitReached': 'Stock limit reached',
    'addedToCart': '{name} added to cart (quantity {quantity}).',
    'productManagement': 'Product management',
    'deleteProductQuestion': 'Delete product?',
    'removeProductQuestion': 'Remove {name} from the product list?',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'addProduct': 'Add product',
    'noProducts': 'No products yet. Add your first product.',
    'editProduct': 'Edit product',
    'productName': 'Name',
    'productDescription': 'Description',
    'enterProductName': 'Enter a product name',
    'validPrice': 'Enter a valid non-negative price',
    'validQuantity': 'Enter a non-negative whole number',
    'saveChanges': 'Save changes',
    'productAdded': 'Product added.',
    'productUpdated': 'Product updated.',
    'productDeleted': 'Product deleted.',
    'editName': 'Edit {name}',
    'deleteName': 'Delete {name}',
    'noDescription': 'No description',
    'cartEmpty': 'Your cart is empty.',
    'orderPlaced': 'Order placed successfully. Reference: {id}',
    'total': 'Total: \${amount}',
    'placeOrder': 'Place order',
    'eachPrice': '\${price} each',
    'removeFromCart': 'Remove {name} from cart',
    'decreaseQuantity': 'Decrease {name} quantity',
    'increaseQuantity': 'Increase {name} quantity',
    'subtotal': 'Subtotal: \${amount}',
    'dateUnavailable': 'Date unavailable',
    'noOrders': 'You have no orders yet.',
    'orderNumber': 'Order {id}',
    'orderQuantityPrice': '{quantity} × \${price}',
    'searchSaveError': 'Could not securely save your search.',
    'profile': 'My profile',
    'changeProfilePhoto': 'Change profile photo',
    'profileName': 'Name',
    'newPassword': 'New password (optional)',
    'newPasswordHint': 'Leave blank to keep your current password',
    'profileAddress': 'Address',
    'selectAddressOnMap': 'Select address on map',
    'saveProfile': 'Save profile',
    'profileSaved': 'Profile updated.',
    'profileImageSaved': 'Profile photo updated.',
    'enterProfileName': 'Enter your name',
    'profilePasswordLength': 'Password must be at least 8 characters',
    'searchAddress': 'Search for an address',
    'searchAddressHint': 'Street, city, or place',
    'locationNotFound': 'No matching address was found.',
    'locationSearchError': 'Could not look up that address. Try again.',
    'mapTapHint': 'Search for a place or tap the map to choose a location.',
    'useSelectedLocation': 'Use this location',
    'selectLocationFirst': 'Choose a location on the map first.',
    'imageTooLarge': 'Choose an image smaller than 5 MB.',
    'imagePickerError': 'Could not open the image picker.',
  };

  static const _french = <String, String>{
    'settings': 'Paramètres',
    'language': 'Langue',
    'english': 'Anglais',
    'french': 'Français',
    'appearance': 'Apparence',
    'darkMode': 'Mode sombre',
    'darkModeDescription': 'Utiliser un thème sombre',
    'settingsSaveError': 'Impossible d’enregistrer vos paramètres.',
    'welcomeBack': 'Bon retour',
    'createAccountTitle': 'Créer votre compte',
    'registerSubtitle':
        'Inscrivez-vous pour consulter et commander des médicaments.',
    'loginSubtitle': 'Connectez-vous pour accéder à votre pharmacie.',
    'fullName': 'Nom complet',
    'email': 'E-mail',
    'password': 'Mot de passe',
    'enterName': 'Saisissez votre nom',
    'validEmail': 'Saisissez une adresse e-mail valide',
    'enterPassword': 'Saisissez votre mot de passe',
    'passwordLength': 'Utilisez au moins 8 caractères',
    'createAccount': 'Créer un compte',
    'signIn': 'Se connecter',
    'alreadyHaveAccount': 'Vous avez déjà un compte ? Connectez-vous',
    'newHere': 'Nouveau ? Créez un compte',
    'medicines': 'Médicaments',
    'orderHistory': 'Historique des commandes',
    'shoppingCart': 'Panier',
    'signOut': 'Se déconnecter',
    'helloName': 'Bonjour, {name}',
    'signedInAs': 'Connecté en tant que {role} · ID du compte : {id}',
    'searchMedicines': 'Rechercher des médicaments',
    'searchHint': 'Rechercher par nom ou description',
    'clearSearch': 'Effacer la recherche',
    'tryAgain': 'Réessayer',
    'noMedicines': 'Aucun médicament n’est disponible pour le moment.',
    'noSearchResults': 'Aucun médicament ne correspond à votre recherche.',
    'price': 'Prix',
    'available': 'Disponible : {quantity}',
    'viewDetails': 'Voir les détails',
    'medicineDetails': 'Détails du médicament',
    'description': 'Description',
    'noDescriptionAvailable': 'Aucune description disponible.',
    'availableQuantity': 'Quantité disponible',
    'addToCart': 'Ajouter au panier',
    'outOfStock': 'Rupture de stock',
    'stockLimitReached': 'Limite de stock atteinte',
    'addedToCart': '{name} ajouté au panier (quantité {quantity}).',
    'productManagement': 'Gestion des produits',
    'deleteProductQuestion': 'Supprimer le produit ?',
    'removeProductQuestion': 'Retirer {name} de la liste des produits ?',
    'cancel': 'Annuler',
    'delete': 'Supprimer',
    'addProduct': 'Ajouter un produit',
    'noProducts': 'Aucun produit. Ajoutez votre premier produit.',
    'editProduct': 'Modifier le produit',
    'productName': 'Nom',
    'productDescription': 'Description',
    'enterProductName': 'Saisissez le nom du produit',
    'validPrice': 'Saisissez un prix positif ou nul valide',
    'validQuantity': 'Saisissez un nombre entier positif ou nul',
    'saveChanges': 'Enregistrer',
    'productAdded': 'Produit ajouté.',
    'productUpdated': 'Produit modifié.',
    'productDeleted': 'Produit supprimé.',
    'editName': 'Modifier {name}',
    'deleteName': 'Supprimer {name}',
    'noDescription': 'Aucune description',
    'cartEmpty': 'Votre panier est vide.',
    'orderPlaced': 'Commande passée. Référence : {id}',
    'total': 'Total : \${amount}',
    'placeOrder': 'Passer la commande',
    'eachPrice': '\${price} l’unité',
    'removeFromCart': 'Retirer {name} du panier',
    'decreaseQuantity': 'Diminuer la quantité de {name}',
    'increaseQuantity': 'Augmenter la quantité de {name}',
    'subtotal': 'Sous-total : \${amount}',
    'dateUnavailable': 'Date indisponible',
    'noOrders': 'Vous n’avez pas encore de commande.',
    'orderNumber': 'Commande {id}',
    'orderQuantityPrice': '{quantity} × \${price}',
    'searchSaveError':
        'Impossible d’enregistrer votre recherche de façon sécurisée.',
    'profile': 'Mon profil',
    'changeProfilePhoto': 'Modifier la photo de profil',
    'profileName': 'Nom',
    'newPassword': 'Nouveau mot de passe (facultatif)',
    'newPasswordHint': 'Laissez vide pour conserver le mot de passe actuel',
    'profileAddress': 'Adresse',
    'selectAddressOnMap': 'Choisir une adresse sur la carte',
    'saveProfile': 'Enregistrer le profil',
    'profileSaved': 'Profil modifié.',
    'profileImageSaved': 'Photo de profil modifiée.',
    'enterProfileName': 'Saisissez votre nom',
    'profilePasswordLength':
        'Le mot de passe doit contenir au moins 8 caractères',
    'searchAddress': 'Rechercher une adresse',
    'searchAddressHint': 'Rue, ville ou lieu',
    'locationNotFound': 'Aucune adresse correspondante.',
    'locationSearchError': 'Impossible de rechercher cette adresse. Réessayez.',
    'mapTapHint':
        'Recherchez un lieu ou touchez la carte pour choisir un emplacement.',
    'useSelectedLocation': 'Utiliser cet emplacement',
    'selectLocationFirst': 'Choisissez d’abord un emplacement sur la carte.',
    'imageTooLarge': 'Choisissez une image de moins de 5 Mo.',
    'imagePickerError': 'Impossible d’ouvrir le sélecteur d’images.',
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any(
      (supported) => supported.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

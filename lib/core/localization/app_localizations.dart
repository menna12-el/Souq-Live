import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  Map<String, String> _localizedStrings = {};

  static final Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'appName': 'Souq Live',
      'login': 'Login',
      'logout': 'Logout',
      'email': 'Email Address',
      'password': 'Password',
      'warehouse': 'Warehouse',
      'cashier': 'Cashier',
      'owner': 'Owner',
      'dashboard': 'Dashboard',
      'products': 'Products',
      'sales': 'Sales',
      'cart': 'Cart',
      'checkout': 'Checkout',
      'settings': 'Settings',
      'search': 'Search',
      'scan': 'Scan',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'add': 'Add',
      'remove': 'Remove',
      'quantity': 'Quantity',
      'price': 'Price',
      'total': 'Total',
      'discount': 'Discount',
      'profit': 'Profit',
      'revenue': 'Revenue',
      'cost': 'Cost',
      'expenses': 'Expenses',
      'stock': 'Stock',
      'lowStock': 'Low Stock',
      'receipt': 'Receipt',
      'payment': 'Payment',
      'cash': 'Cash',
      'card': 'Card',
      'today': 'Today',
      'monthly': 'Monthly',
      'alerts': 'Alerts',
      'error': 'Error',
      'retry': 'Retry',
      'noData': 'No Data Available',
      'loading': 'Loading...',
      'insufficientStock': 'Insufficient Stock',
      'unknownBarcode': 'Unknown Barcode',
      'networkError': 'Network connection issue',
      'permissionDenied': 'Permission Denied',
      'username': 'Username',
      'welcomeBack': 'Welcome Back',
      'enterDetails': 'Enter your credentials to continue',
    },
    'ar': {
      'appName': 'سوق لايف',
      'login': 'تسجيل الدخول',
      'logout': 'تسجيل الخروج',
      'email': 'البريد الإلكتروني',
      'password': 'كلمة المرور',
      'warehouse': 'المستودع',
      'cashier': 'أمين الصندوق',
      'owner': 'المالك',
      'dashboard': 'لوحة التحكم',
      'products': 'المنتجات',
      'sales': 'المبيعات',
      'cart': 'السلة',
      'checkout': 'الدفع والسداد',
      'settings': 'الإعدادات',
      'search': 'بحث',
      'scan': 'مسح الباركود',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'delete': 'حذف',
      'edit': 'تعديل',
      'add': 'إضافة',
      'remove': 'إزالة',
      'quantity': 'الكمية',
      'price': 'السعر',
      'total': 'الإجمالي',
      'discount': 'الخصم',
      'profit': 'الربح',
      'revenue': 'الإيرادات',
      'cost': 'التكلفة',
      'expenses': 'المصروفات',
      'stock': 'المخزون',
      'lowStock': 'مخزون منخفض',
      'receipt': 'الفاتورة',
      'payment': 'طريقة الدفع',
      'cash': 'نقدي',
      'card': 'بطاقة',
      'today': 'اليوم',
      'monthly': 'التقرير الشهري',
      'alerts': 'التنبيهات',
      'error': 'خطأ',
      'retry': 'إعادة المحاولة',
      'noData': 'لا توجد بيانات',
      'loading': 'جاري التحميل...',
      'insufficientStock': 'كمية المخزون غير كافية',
      'unknownBarcode': 'باركود غير معروف',
      'networkError': 'فشل الاتصال بالشبكة',
      'permissionDenied': 'غير مصرح لك بالوصول',
      'username': 'اسم المستخدم',
      'welcomeBack': 'مرحباً بك مجدداً',
      'enterDetails': 'أدخل بيانات الاعتماد للمتابعة',
    }
  };

  Future<bool> load() async {
    try {
      final jsonString = await rootBundle.loadString('assets/lang/${locale.languageCode}.json');
      final jsonMap = json.decode(jsonString) as Map<String, dynamic>;
      _localizedStrings = jsonMap.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      // Fallback if file not found or failed to load
      _localizedStrings = _fallbackTranslations[locale.languageCode] ?? _fallbackTranslations['en']!;
    }
    return true;
  }

  String translate(String key) {
    return _localizedStrings[key] ?? key;
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ar'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    AppLocalizations localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

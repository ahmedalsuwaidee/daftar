import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar'), Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'حصّالة'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navReports.
  ///
  /// In ar, this message translates to:
  /// **'التقارير'**
  String get navReports;

  /// No description provided for @navWallet.
  ///
  /// In ar, this message translates to:
  /// **'المحفظة'**
  String get navWallet;

  /// No description provided for @navDebts.
  ///
  /// In ar, this message translates to:
  /// **'الديون'**
  String get navDebts;

  /// No description provided for @navPurchases.
  ///
  /// In ar, this message translates to:
  /// **'المشتريات'**
  String get navPurchases;

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get yesterday;

  /// No description provided for @todaySpending.
  ///
  /// In ar, this message translates to:
  /// **'مصروف اليوم'**
  String get todaySpending;

  /// No description provided for @monthSpending.
  ///
  /// In ar, this message translates to:
  /// **'مصروف الشهر'**
  String get monthSpending;

  /// No description provided for @carryOverHint.
  ///
  /// In ar, this message translates to:
  /// **'ما تبقى من الشهر السابق يُضاف تلقائياً'**
  String get carryOverHint;

  /// No description provided for @remainingFromSalary.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي من الراتب'**
  String get remainingFromSalary;

  /// No description provided for @recentExpenses.
  ///
  /// In ar, this message translates to:
  /// **'أحدث المصاريف'**
  String get recentExpenses;

  /// No description provided for @seeAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get seeAll;

  /// No description provided for @allExpenses.
  ///
  /// In ar, this message translates to:
  /// **'كل المصاريف'**
  String get allExpenses;

  /// No description provided for @noExpensesYet.
  ///
  /// In ar, this message translates to:
  /// **'صفحة جديدة نظيفة'**
  String get noExpensesYet;

  /// No description provided for @noExpensesHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب المبلغ واختر الصنف، وخلصت'**
  String get noExpensesHint;

  /// No description provided for @quickAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة سريعة'**
  String get quickAdd;

  /// No description provided for @addExpense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get addExpense;

  /// No description provided for @newExpense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف جديد'**
  String get newExpense;

  /// No description provided for @editExpense.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المصروف'**
  String get editExpense;

  /// No description provided for @amount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get amount;

  /// No description provided for @category.
  ///
  /// In ar, this message translates to:
  /// **'الصنف'**
  String get category;

  /// No description provided for @noteOptional.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة (اختياري)'**
  String get noteOptional;

  /// No description provided for @date.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get date;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @undo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get undo;

  /// No description provided for @expenseSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ المصروف'**
  String get expenseSaved;

  /// No description provided for @deleted.
  ///
  /// In ar, this message translates to:
  /// **'تم الحذف'**
  String get deleted;

  /// No description provided for @pickCategoryToSave.
  ///
  /// In ar, this message translates to:
  /// **'أدخل المبلغ واختر الصنف'**
  String get pickCategoryToSave;

  /// No description provided for @enterAmountFirst.
  ///
  /// In ar, this message translates to:
  /// **'أدخل المبلغ أولاً'**
  String get enterAmountFirst;

  /// No description provided for @last7Days.
  ///
  /// In ar, this message translates to:
  /// **'آخر 7 أيام'**
  String get last7Days;

  /// No description provided for @distribution.
  ///
  /// In ar, this message translates to:
  /// **'التوزيع'**
  String get distribution;

  /// No description provided for @dragToReorder.
  ///
  /// In ar, this message translates to:
  /// **'اسحب ☰ لترتيب الأنواع، والرسم يتبع الترتيب. اضغط مطولاً للتعديل.'**
  String get dragToReorder;

  /// No description provided for @change.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get change;

  /// No description provided for @thisWeek.
  ///
  /// In ar, this message translates to:
  /// **'هذا الأسبوع'**
  String get thisWeek;

  /// No description provided for @currencyIqd.
  ///
  /// In ar, this message translates to:
  /// **'دينار عراقي'**
  String get currencyIqd;

  /// No description provided for @currencyUsd.
  ///
  /// In ar, this message translates to:
  /// **'دولار أمريكي'**
  String get currencyUsd;

  /// No description provided for @currencyIqdSymbol.
  ///
  /// In ar, this message translates to:
  /// **'د.ع'**
  String get currencyIqdSymbol;

  /// No description provided for @currencyUsdSymbol.
  ///
  /// In ar, this message translates to:
  /// **'\$'**
  String get currencyUsdSymbol;

  /// No description provided for @categories.
  ///
  /// In ar, this message translates to:
  /// **'الأصناف'**
  String get categories;

  /// No description provided for @addCategory.
  ///
  /// In ar, this message translates to:
  /// **'صنف جديد'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الصنف'**
  String get editCategory;

  /// No description provided for @categoryName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الصنف'**
  String get categoryName;

  /// No description provided for @emoji.
  ///
  /// In ar, this message translates to:
  /// **'الإيموجي'**
  String get emoji;

  /// No description provided for @emojiHint.
  ///
  /// In ar, this message translates to:
  /// **'اختر أو اكتب إيموجي'**
  String get emojiHint;

  /// No description provided for @color.
  ///
  /// In ar, this message translates to:
  /// **'اللون'**
  String get color;

  /// No description provided for @deleteCategoryConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذا الصنف؟ ستبقى المصاريف السابقة محفوظة.'**
  String get deleteCategoryConfirm;

  /// No description provided for @catFood.
  ///
  /// In ar, this message translates to:
  /// **'طعام'**
  String get catFood;

  /// No description provided for @catFuel.
  ///
  /// In ar, this message translates to:
  /// **'بنزين'**
  String get catFuel;

  /// No description provided for @catGenerator.
  ///
  /// In ar, this message translates to:
  /// **'مولّدة'**
  String get catGenerator;

  /// No description provided for @catInternet.
  ///
  /// In ar, this message translates to:
  /// **'إنترنت'**
  String get catInternet;

  /// No description provided for @catTopup.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة شحن'**
  String get catTopup;

  /// No description provided for @catBills.
  ///
  /// In ar, this message translates to:
  /// **'فواتير'**
  String get catBills;

  /// No description provided for @catInstallments.
  ///
  /// In ar, this message translates to:
  /// **'أقساط'**
  String get catInstallments;

  /// No description provided for @catOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get catOther;

  /// No description provided for @byCategory.
  ///
  /// In ar, this message translates to:
  /// **'حسب الصنف'**
  String get byCategory;

  /// No description provided for @dailySpending.
  ///
  /// In ar, this message translates to:
  /// **'المصروف اليومي'**
  String get dailySpending;

  /// No description provided for @total.
  ///
  /// In ar, this message translates to:
  /// **'المجموع'**
  String get total;

  /// No description provided for @noDataForMonth.
  ///
  /// In ar, this message translates to:
  /// **'شهر خفيف على جيبك'**
  String get noDataForMonth;

  /// No description provided for @dailyAverage.
  ///
  /// In ar, this message translates to:
  /// **'المعدل اليومي'**
  String get dailyAverage;

  /// No description provided for @topCategory.
  ///
  /// In ar, this message translates to:
  /// **'الصنف الأعلى'**
  String get topCategory;

  /// No description provided for @salaries.
  ///
  /// In ar, this message translates to:
  /// **'الرواتب'**
  String get salaries;

  /// No description provided for @savingsVault.
  ///
  /// In ar, this message translates to:
  /// **'الادخار'**
  String get savingsVault;

  /// No description provided for @addSalary.
  ///
  /// In ar, this message translates to:
  /// **'إضافة راتب'**
  String get addSalary;

  /// No description provided for @editSalary.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الراتب'**
  String get editSalary;

  /// No description provided for @salaryTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاسم (اختياري)'**
  String get salaryTitle;

  /// No description provided for @income.
  ///
  /// In ar, this message translates to:
  /// **'الدخل'**
  String get income;

  /// No description provided for @expenses.
  ///
  /// In ar, this message translates to:
  /// **'المصاريف'**
  String get expenses;

  /// No description provided for @savedToVault.
  ///
  /// In ar, this message translates to:
  /// **'إلى الادخار'**
  String get savedToVault;

  /// No description provided for @remaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get remaining;

  /// No description provided for @inDinar.
  ///
  /// In ar, this message translates to:
  /// **'بالدينار العراقي'**
  String get inDinar;

  /// No description provided for @inDollar.
  ///
  /// In ar, this message translates to:
  /// **'بالدولار الأمريكي'**
  String get inDollar;

  /// No description provided for @noSalaries.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار راتب هذا الشهر'**
  String get noSalaries;

  /// No description provided for @vaultBalance.
  ///
  /// In ar, this message translates to:
  /// **'رصيد الادخار'**
  String get vaultBalance;

  /// No description provided for @deposit.
  ///
  /// In ar, this message translates to:
  /// **'إيداع'**
  String get deposit;

  /// No description provided for @withdraw.
  ///
  /// In ar, this message translates to:
  /// **'سحب'**
  String get withdraw;

  /// No description provided for @deductFromSalary.
  ///
  /// In ar, this message translates to:
  /// **'الخصم من راتب الشهر'**
  String get deductFromSalary;

  /// No description provided for @returnToSalary.
  ///
  /// In ar, this message translates to:
  /// **'الإرجاع إلى رصيد الشهر'**
  String get returnToSalary;

  /// No description provided for @noSavingsYet.
  ///
  /// In ar, this message translates to:
  /// **'الحصّالة تنتظر أول دينار'**
  String get noSavingsYet;

  /// No description provided for @notEnoughInVault.
  ///
  /// In ar, this message translates to:
  /// **'رصيد الادخار غير كافٍ'**
  String get notEnoughInVault;

  /// No description provided for @history.
  ///
  /// In ar, this message translates to:
  /// **'السجل'**
  String get history;

  /// No description provided for @fromSalary.
  ///
  /// In ar, this message translates to:
  /// **'من الراتب'**
  String get fromSalary;

  /// No description provided for @toSalary.
  ///
  /// In ar, this message translates to:
  /// **'إلى الراتب'**
  String get toSalary;

  /// No description provided for @netBalance.
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get netBalance;

  /// No description provided for @people.
  ///
  /// In ar, this message translates to:
  /// **'الأشخاص'**
  String get people;

  /// No description provided for @totalPurchases.
  ///
  /// In ar, this message translates to:
  /// **'مجموع المشتريات'**
  String get totalPurchases;

  /// No description provided for @call.
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get call;

  /// No description provided for @owedToMe.
  ///
  /// In ar, this message translates to:
  /// **'ديون لي'**
  String get owedToMe;

  /// No description provided for @iOwe.
  ///
  /// In ar, this message translates to:
  /// **'ديون عليّ'**
  String get iOwe;

  /// No description provided for @all.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get all;

  /// No description provided for @addPerson.
  ///
  /// In ar, this message translates to:
  /// **'إضافة شخص'**
  String get addPerson;

  /// No description provided for @editPerson.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الشخص'**
  String get editPerson;

  /// No description provided for @personName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get personName;

  /// No description provided for @phoneOptional.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف (اختياري)'**
  String get phoneOptional;

  /// No description provided for @noPeopleYet.
  ///
  /// In ar, this message translates to:
  /// **'لا أحد هنا بعد، وهذا جميل'**
  String get noPeopleYet;

  /// No description provided for @noDebtsHint.
  ///
  /// In ar, this message translates to:
  /// **'أضف شخصاً لتسجيل الديون بينكما'**
  String get noDebtsHint;

  /// No description provided for @noPurchasesHint.
  ///
  /// In ar, this message translates to:
  /// **'أضف شخصاً لتسجيل مشترياته'**
  String get noPurchasesHint;

  /// No description provided for @debtLent.
  ///
  /// In ar, this message translates to:
  /// **'أقرضتُه'**
  String get debtLent;

  /// No description provided for @debtBorrowed.
  ///
  /// In ar, this message translates to:
  /// **'اقترضتُ منه'**
  String get debtBorrowed;

  /// No description provided for @debtTheyRepaid.
  ///
  /// In ar, this message translates to:
  /// **'سدّد لي'**
  String get debtTheyRepaid;

  /// No description provided for @debtIRepaid.
  ///
  /// In ar, this message translates to:
  /// **'سدّدتُ له'**
  String get debtIRepaid;

  /// No description provided for @settled.
  ///
  /// In ar, this message translates to:
  /// **'لا ديون'**
  String get settled;

  /// No description provided for @owesYou.
  ///
  /// In ar, this message translates to:
  /// **'مدين لك'**
  String get owesYou;

  /// No description provided for @youOwe.
  ///
  /// In ar, this message translates to:
  /// **'أنت مدين له'**
  String get youOwe;

  /// No description provided for @deletePerson.
  ///
  /// In ar, this message translates to:
  /// **'حذف الشخص'**
  String get deletePerson;

  /// No description provided for @deletePersonConfirm.
  ///
  /// In ar, this message translates to:
  /// **'سيُحذف هذا الشخص وجميع سجلاته. هل أنت متأكد؟'**
  String get deletePersonConfirm;

  /// No description provided for @noEntries.
  ///
  /// In ar, this message translates to:
  /// **'صفحة نظيفة'**
  String get noEntries;

  /// No description provided for @addPurchase.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مشتريات'**
  String get addPurchase;

  /// No description provided for @editPurchase.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المشتريات'**
  String get editPurchase;

  /// No description provided for @itemName.
  ///
  /// In ar, this message translates to:
  /// **'ماذا اشترى؟'**
  String get itemName;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @defaultCurrency.
  ///
  /// In ar, this message translates to:
  /// **'العملة الافتراضية'**
  String get defaultCurrency;

  /// No description provided for @theme.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'تلقائي'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @manageCategories.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الأصناف'**
  String get manageCategories;

  /// No description provided for @about.
  ///
  /// In ar, this message translates to:
  /// **'حول التطبيق'**
  String get about;

  /// No description provided for @aboutText.
  ///
  /// In ar, this message translates to:
  /// **'حصّالة — مصاريفك وادخارك واستثماراتك في مكان واحد.'**
  String get aboutText;

  /// No description provided for @required.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب'**
  String get required;

  /// No description provided for @invalidAmount.
  ///
  /// In ar, this message translates to:
  /// **'مبلغ غير صحيح'**
  String get invalidAmount;

  /// No description provided for @balance.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد'**
  String get balance;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @currency.
  ///
  /// In ar, this message translates to:
  /// **'العملة'**
  String get currency;

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get comingSoon;

  /// No description provided for @fingerprintLock.
  ///
  /// In ar, this message translates to:
  /// **'قفل بالبصمة'**
  String get fingerprintLock;

  /// No description provided for @cloudSync.
  ///
  /// In ar, this message translates to:
  /// **'المزامنة السحابية'**
  String get cloudSync;

  /// No description provided for @splashTagline.
  ///
  /// In ar, this message translates to:
  /// **'مصاريفك · ادخارك · استثماراتك'**
  String get splashTagline;

  /// No description provided for @goodMorning.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير'**
  String get goodMorning;

  /// No description provided for @goodEvening.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير'**
  String get goodEvening;

  /// No description provided for @investments.
  ///
  /// In ar, this message translates to:
  /// **'الاستثمار'**
  String get investments;

  /// No description provided for @addInvestment.
  ///
  /// In ar, this message translates to:
  /// **'استثمار جديد'**
  String get addInvestment;

  /// No description provided for @editInvestment.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الاستثمار'**
  String get editInvestment;

  /// No description provided for @investmentType.
  ///
  /// In ar, this message translates to:
  /// **'نوع الاستثمار'**
  String get investmentType;

  /// No description provided for @addInvestmentType.
  ///
  /// In ar, this message translates to:
  /// **'نوع جديد'**
  String get addInvestmentType;

  /// No description provided for @editInvestmentType.
  ///
  /// In ar, this message translates to:
  /// **'تعديل النوع'**
  String get editInvestmentType;

  /// No description provided for @typeName.
  ///
  /// In ar, this message translates to:
  /// **'اسم النوع'**
  String get typeName;

  /// No description provided for @quantityOptional.
  ///
  /// In ar, this message translates to:
  /// **'الكمية (اختياري)'**
  String get quantityOptional;

  /// No description provided for @unitOptional.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة، مثل غرام (اختياري)'**
  String get unitOptional;

  /// No description provided for @noInvestments.
  ///
  /// In ar, this message translates to:
  /// **'ازرع أول استثمار'**
  String get noInvestments;

  /// No description provided for @noInvestmentsHint.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الذهب والفضة وغيرها، وحدّد هل المبلغ من القاصة أو من الراتب.'**
  String get noInvestmentsHint;

  /// No description provided for @totalInvested.
  ///
  /// In ar, this message translates to:
  /// **'مجموع الاستثمارات'**
  String get totalInvested;

  /// No description provided for @deleteInvestmentTypeConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذا النوع؟ إذا كانت عليه استثمارات سيُخفى فقط.'**
  String get deleteInvestmentTypeConfirm;

  /// No description provided for @invGold.
  ///
  /// In ar, this message translates to:
  /// **'ذهب'**
  String get invGold;

  /// No description provided for @invSilver.
  ///
  /// In ar, this message translates to:
  /// **'فضة'**
  String get invSilver;

  /// No description provided for @invDollar.
  ///
  /// In ar, this message translates to:
  /// **'دولار'**
  String get invDollar;

  /// No description provided for @invStocks.
  ///
  /// In ar, this message translates to:
  /// **'أسهم'**
  String get invStocks;

  /// No description provided for @invCrypto.
  ///
  /// In ar, this message translates to:
  /// **'عملات رقمية'**
  String get invCrypto;

  /// No description provided for @invRealestate.
  ///
  /// In ar, this message translates to:
  /// **'عقار'**
  String get invRealestate;

  /// No description provided for @invBusiness.
  ///
  /// In ar, this message translates to:
  /// **'مشروع'**
  String get invBusiness;

  /// No description provided for @fundSource.
  ///
  /// In ar, this message translates to:
  /// **'من أين المبلغ؟'**
  String get fundSource;

  /// No description provided for @fundDestination.
  ///
  /// In ar, this message translates to:
  /// **'أين يذهب المبلغ؟'**
  String get fundDestination;

  /// No description provided for @sourceNone.
  ///
  /// In ar, this message translates to:
  /// **'لا شيء'**
  String get sourceNone;

  /// No description provided for @sourceVault.
  ///
  /// In ar, this message translates to:
  /// **'القاصة'**
  String get sourceVault;

  /// No description provided for @sourceSalary.
  ///
  /// In ar, this message translates to:
  /// **'الراتب'**
  String get sourceSalary;

  /// No description provided for @fromVault.
  ///
  /// In ar, this message translates to:
  /// **'من القاصة'**
  String get fromVault;

  /// No description provided for @toVault.
  ///
  /// In ar, this message translates to:
  /// **'إلى القاصة'**
  String get toVault;

  /// No description provided for @sourceNoneHint.
  ///
  /// In ar, this message translates to:
  /// **'لن يؤثر على الراتب ولا على القاصة.'**
  String get sourceNoneHint;

  /// No description provided for @sourceVaultOutHint.
  ///
  /// In ar, this message translates to:
  /// **'سيُخصم المبلغ من رصيد القاصة.'**
  String get sourceVaultOutHint;

  /// No description provided for @sourceSalaryOutHint.
  ///
  /// In ar, this message translates to:
  /// **'سيُخصم المبلغ من متبقي راتب هذا الشهر.'**
  String get sourceSalaryOutHint;

  /// No description provided for @sourceVaultInHint.
  ///
  /// In ar, this message translates to:
  /// **'سيُضاف المبلغ إلى رصيد القاصة.'**
  String get sourceVaultInHint;

  /// No description provided for @sourceSalaryInHint.
  ///
  /// In ar, this message translates to:
  /// **'سيُضاف المبلغ إلى متبقي راتب هذا الشهر.'**
  String get sourceSalaryInHint;

  /// No description provided for @whatsapp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsapp;

  /// No description provided for @cannotOpen.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح التطبيق'**
  String get cannotOpen;

  /// No description provided for @debtLentDesc.
  ///
  /// In ar, this message translates to:
  /// **'أعطيته مبلغاً ديناً'**
  String get debtLentDesc;

  /// No description provided for @debtBorrowedDesc.
  ///
  /// In ar, this message translates to:
  /// **'أخذت منه مبلغاً ديناً'**
  String get debtBorrowedDesc;

  /// No description provided for @debtTheyRepaidDesc.
  ///
  /// In ar, this message translates to:
  /// **'أرجع لي جزءاً من الدين'**
  String get debtTheyRepaidDesc;

  /// No description provided for @debtIRepaidDesc.
  ///
  /// In ar, this message translates to:
  /// **'أرجعت له جزءاً من الدين'**
  String get debtIRepaidDesc;

  /// No description provided for @netDebts.
  ///
  /// In ar, this message translates to:
  /// **'صافي الديون'**
  String get netDebts;

  /// No description provided for @chooseCategory.
  ///
  /// In ar, this message translates to:
  /// **'اختر الصنف'**
  String get chooseCategory;

  /// No description provided for @confirmAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get confirmAdd;

  /// No description provided for @tapCategoryHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على أي صنف لعرض مصاريفه وتعديلها أو حذفها.'**
  String get tapCategoryHint;

  /// No description provided for @monthExpenses.
  ///
  /// In ar, this message translates to:
  /// **'مصاريف الشهر'**
  String get monthExpenses;

  /// No description provided for @cumulativeSpending.
  ///
  /// In ar, this message translates to:
  /// **'الصرف خلال الشهر'**
  String get cumulativeSpending;

  /// No description provided for @lastMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر الماضي'**
  String get lastMonth;

  /// No description provided for @thisMonth.
  ///
  /// In ar, this message translates to:
  /// **'هذا الشهر'**
  String get thisMonth;

  /// No description provided for @deleteInvestmentConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذا الاستثمار؟'**
  String get deleteInvestmentConfirm;

  /// No description provided for @investmentSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الاستثمار'**
  String get investmentSaved;

  /// No description provided for @byType.
  ///
  /// In ar, this message translates to:
  /// **'حسب النوع'**
  String get byType;

  /// No description provided for @records.
  ///
  /// In ar, this message translates to:
  /// **'السجل'**
  String get records;

  /// No description provided for @debtsAndInvestments.
  ///
  /// In ar, this message translates to:
  /// **'ديون واستثمارات'**
  String get debtsAndInvestments;

  /// No description provided for @addPhone.
  ///
  /// In ar, this message translates to:
  /// **'أضف رقم الهاتف للاتصال أو واتساب'**
  String get addPhone;

  /// No description provided for @whatToRecord.
  ///
  /// In ar, this message translates to:
  /// **'ماذا تريد أن تسجّل؟'**
  String get whatToRecord;

  /// No description provided for @fontLabel.
  ///
  /// In ar, this message translates to:
  /// **'الخط'**
  String get fontLabel;

  /// No description provided for @actionExpense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get actionExpense;

  /// No description provided for @actionSalary.
  ///
  /// In ar, this message translates to:
  /// **'راتب'**
  String get actionSalary;

  /// No description provided for @actionSave.
  ///
  /// In ar, this message translates to:
  /// **'ادخار'**
  String get actionSave;

  /// No description provided for @actionInvest.
  ///
  /// In ar, this message translates to:
  /// **'استثمار'**
  String get actionInvest;

  /// No description provided for @budgetUsed.
  ///
  /// In ar, this message translates to:
  /// **'من الراتب'**
  String get budgetUsed;

  /// No description provided for @repeatExpense.
  ///
  /// In ar, this message translates to:
  /// **'تكرار اليوم'**
  String get repeatExpense;

  /// No description provided for @expenseRepeated.
  ///
  /// In ar, this message translates to:
  /// **'تم تكرار المصروف'**
  String get expenseRepeated;

  /// No description provided for @deleteExpense.
  ///
  /// In ar, this message translates to:
  /// **'حذف المصروف'**
  String get deleteExpense;

  /// No description provided for @deleteMonthExpenses.
  ///
  /// In ar, this message translates to:
  /// **'حذف مصاريف الشهر'**
  String get deleteMonthExpenses;

  /// No description provided for @monthExpensesDeleted.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف مصاريف الشهر'**
  String get monthExpensesDeleted;

  /// No description provided for @more.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get more;

  /// No description provided for @clear.
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get clear;

  /// No description provided for @swipeHint.
  ///
  /// In ar, this message translates to:
  /// **'اسحب أي مصروف لتعديله أو حذفه، أو اضغط عليه مطولاً لمزيد من الخيارات.'**
  String get swipeHint;

  /// No description provided for @appLock.
  ///
  /// In ar, this message translates to:
  /// **'قفل التطبيق'**
  String get appLock;

  /// No description provided for @appLockSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'Face ID أو البصمة عند فتح التطبيق'**
  String get appLockSubtitle;

  /// No description provided for @unlock.
  ///
  /// In ar, this message translates to:
  /// **'فتح القفل'**
  String get unlock;

  /// No description provided for @lockedTitle.
  ///
  /// In ar, this message translates to:
  /// **'حصّالة مقفلة'**
  String get lockedTitle;

  /// No description provided for @unlockReason.
  ///
  /// In ar, this message translates to:
  /// **'افتح حصّالة للمتابعة'**
  String get unlockReason;

  /// No description provided for @biometricUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'القفل الحيوي غير متاح على هذا الجهاز. فعّل Face ID أو البصمة من إعدادات الجهاز أولاً.'**
  String get biometricUnavailable;

  /// No description provided for @backup.
  ///
  /// In ar, this message translates to:
  /// **'النسخ الاحتياطي'**
  String get backup;

  /// No description provided for @exportBackup.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة احتياطية'**
  String get exportBackup;

  /// No description provided for @importBackup.
  ///
  /// In ar, this message translates to:
  /// **'استعادة نسخة احتياطية'**
  String get importBackup;

  /// No description provided for @backupFooter.
  ///
  /// In ar, this message translates to:
  /// **'احفظ ملف النسخة في iCloud أو Google Drive أو أرسله لنفسك، واستعده عند تغيير الهاتف.'**
  String get backupFooter;

  /// No description provided for @importConfirm.
  ///
  /// In ar, this message translates to:
  /// **'ستُستبدل كل البيانات الحالية بمحتوى النسخة الاحتياطية. هل تريد المتابعة؟'**
  String get importConfirm;

  /// No description provided for @restore.
  ///
  /// In ar, this message translates to:
  /// **'استعادة'**
  String get restore;

  /// No description provided for @backupImported.
  ///
  /// In ar, this message translates to:
  /// **'تمت استعادة البيانات بنجاح'**
  String get backupImported;

  /// No description provided for @backupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الملف ليس نسخة احتياطية صالحة من حصّالة'**
  String get backupInvalid;

  /// No description provided for @dataSection.
  ///
  /// In ar, this message translates to:
  /// **'البيانات'**
  String get dataSection;

  /// No description provided for @security.
  ///
  /// In ar, this message translates to:
  /// **'الأمان'**
  String get security;

  /// No description provided for @general.
  ///
  /// In ar, this message translates to:
  /// **'عام'**
  String get general;

  /// No description provided for @version.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار'**
  String get version;

  /// No description provided for @todayExpenses.
  ///
  /// In ar, this message translates to:
  /// **'مصاريف اليوم'**
  String get todayExpenses;

  /// No description provided for @addNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get addNote;

  /// No description provided for @typeAmountThenCategory.
  ///
  /// In ar, this message translates to:
  /// **'اكتب المبلغ ثم اختر الصنف'**
  String get typeAmountThenCategory;

  /// No description provided for @addSalaryToSeeRemaining.
  ///
  /// In ar, this message translates to:
  /// **'أضف راتبك لترى المتبقي'**
  String get addSalaryToSeeRemaining;

  /// No description provided for @noExpensesToday.
  ///
  /// In ar, this message translates to:
  /// **'لا مصاريف اليوم بعد'**
  String get noExpensesToday;

  /// No description provided for @noExpensesTodayHint.
  ///
  /// In ar, this message translates to:
  /// **'يوم هادئ، محفظتك مرتاحة'**
  String get noExpensesTodayHint;

  /// No description provided for @investmentsEntryHint.
  ///
  /// In ar, this message translates to:
  /// **'الذهب والفضة والأسهم وغيرها'**
  String get investmentsEntryHint;

  /// No description provided for @purchasesEntryHint.
  ///
  /// In ar, this message translates to:
  /// **'أغراض تشتريها لغيرك'**
  String get purchasesEntryHint;

  /// No description provided for @noDataHint.
  ///
  /// In ar, this message translates to:
  /// **'شهر نظيف تماماً، استمر!'**
  String get noDataHint;

  /// No description provided for @noEntriesHint.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بأول سجل من الزر في الأعلى'**
  String get noEntriesHint;

  /// No description provided for @noSalariesHint.
  ///
  /// In ar, this message translates to:
  /// **'أضف راتبك ليبدأ العدّ'**
  String get noSalariesHint;

  /// No description provided for @noSavingsHint.
  ///
  /// In ar, this message translates to:
  /// **'كل دينار تدّخره اليوم يفرحك غداً'**
  String get noSavingsHint;

  /// No description provided for @moodGreat.
  ///
  /// In ar, this message translates to:
  /// **'ممتاز'**
  String get moodGreat;

  /// No description provided for @moodGood.
  ///
  /// In ar, this message translates to:
  /// **'جيد'**
  String get moodGood;

  /// No description provided for @moodCareful.
  ///
  /// In ar, this message translates to:
  /// **'انتبه'**
  String get moodCareful;

  /// No description provided for @moodAlmostOut.
  ///
  /// In ar, this message translates to:
  /// **'قارب النفاد'**
  String get moodAlmostOut;

  /// No description provided for @moodNegative.
  ///
  /// In ar, this message translates to:
  /// **'بالسالب'**
  String get moodNegative;

  /// No description provided for @incomeSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الدخل'**
  String get incomeSaved;

  /// No description provided for @depositSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم الإيداع في الحصّالة'**
  String get depositSaved;

  /// No description provided for @withdrawSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم السحب من الحصّالة'**
  String get withdrawSaved;

  /// No description provided for @debtSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم التسجيل'**
  String get debtSaved;

  /// No description provided for @purchaseSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ المشترى'**
  String get purchaseSaved;

  /// No description provided for @personSaved.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة الشخص'**
  String get personSaved;

  /// No description provided for @categorySaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الصنف'**
  String get categorySaved;

  /// No description provided for @changesSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ التعديل'**
  String get changesSaved;

  /// No description provided for @leftAfterExpense.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي بعد هذا المصروف: {amount}'**
  String leftAfterExpense(String amount);

  /// No description provided for @perDayLeft.
  ///
  /// In ar, this message translates to:
  /// **'المتاح باليوم: {amount}'**
  String perDayLeft(String amount);

  /// No description provided for @salaryNumbered.
  ///
  /// In ar, this message translates to:
  /// **'راتب {n}'**
  String salaryNumbered(String n);

  /// No description provided for @carriedFrom.
  ///
  /// In ar, this message translates to:
  /// **'متبقي من {month}'**
  String carriedFrom(String month);

  /// No description provided for @salaryOfMonth.
  ///
  /// In ar, this message translates to:
  /// **'راتب شهر {month}'**
  String salaryOfMonth(String month);

  /// No description provided for @debtReminder.
  ///
  /// In ar, this message translates to:
  /// **'مرحباً {name}، تذكير بسيط بخصوص المبلغ: {amount}. شكراً لك 🌷'**
  String debtReminder(String name, String amount);

  /// No description provided for @deleteMonthConfirm.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف جميع مصاريف {month} (عددها {count}). يمكنك التراجع مباشرةً بعد الحذف.'**
  String deleteMonthConfirm(String month, int count);

  /// No description provided for @expensesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد مصاريف} =1{مصروف واحد} =2{مصروفان} few{{count} مصاريف} other{{count} مصروفاً}}'**
  String expensesCount(int count);

  /// No description provided for @purchasesCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد مشتريات} =1{غرض واحد} =2{غرضان} few{{count} أغراض} other{{count} غرضاً}}'**
  String purchasesCount(int count);

  /// No description provided for @vsLastMonth.
  ///
  /// In ar, this message translates to:
  /// **'{percent} مقارنةً بالشهر الماضي'**
  String vsLastMonth(String percent);

  /// No description provided for @percentOfTotal.
  ///
  /// In ar, this message translates to:
  /// **'{percent}% من المجموع'**
  String percentOfTotal(String percent);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

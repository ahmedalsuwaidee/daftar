// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'حصّالة';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navReports => 'التقارير';

  @override
  String get navWallet => 'المحفظة';

  @override
  String get navDebts => 'الديون';

  @override
  String get navPurchases => 'المشتريات';

  @override
  String get settings => 'الإعدادات';

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String get todaySpending => 'مصروف اليوم';

  @override
  String get monthSpending => 'مصروف الشهر';

  @override
  String get carryOverHint => 'ما تبقى من الشهر السابق يُضاف تلقائياً';

  @override
  String get remainingFromSalary => 'المتبقي من الراتب';

  @override
  String get recentExpenses => 'أحدث المصاريف';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get allExpenses => 'كل المصاريف';

  @override
  String get noExpensesYet => 'صفحة جديدة نظيفة';

  @override
  String get noExpensesHint => 'اكتب المبلغ واختر الصنف، وخلصت';

  @override
  String get quickAdd => 'إضافة سريعة';

  @override
  String get addExpense => 'مصروف';

  @override
  String get newExpense => 'مصروف جديد';

  @override
  String get editExpense => 'تعديل المصروف';

  @override
  String get amount => 'المبلغ';

  @override
  String get category => 'الصنف';

  @override
  String get noteOptional => 'ملاحظة (اختياري)';

  @override
  String get date => 'التاريخ';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get undo => 'تراجع';

  @override
  String get expenseSaved => 'تم حفظ المصروف';

  @override
  String get deleted => 'تم الحذف';

  @override
  String get pickCategoryToSave => 'أدخل المبلغ واختر الصنف';

  @override
  String get enterAmountFirst => 'أدخل المبلغ أولاً';

  @override
  String get last7Days => 'آخر 7 أيام';

  @override
  String get distribution => 'التوزيع';

  @override
  String get dragToReorder => 'اسحب ☰ لترتيب الأنواع، والرسم يتبع الترتيب. اضغط مطولاً للتعديل.';

  @override
  String get change => 'تغيير';

  @override
  String get thisWeek => 'هذا الأسبوع';

  @override
  String get currencyIqd => 'دينار عراقي';

  @override
  String get currencyUsd => 'دولار أمريكي';

  @override
  String get currencyIqdSymbol => 'د.ع';

  @override
  String get currencyUsdSymbol => '\$';

  @override
  String get categories => 'الأصناف';

  @override
  String get addCategory => 'صنف جديد';

  @override
  String get editCategory => 'تعديل الصنف';

  @override
  String get categoryName => 'اسم الصنف';

  @override
  String get emoji => 'الإيموجي';

  @override
  String get emojiHint => 'اختر أو اكتب إيموجي';

  @override
  String get color => 'اللون';

  @override
  String get deleteCategoryConfirm => 'هل تريد حذف هذا الصنف؟ ستبقى المصاريف السابقة محفوظة.';

  @override
  String get catFood => 'طعام';

  @override
  String get catFuel => 'بنزين';

  @override
  String get catGenerator => 'مولّدة';

  @override
  String get catInternet => 'إنترنت';

  @override
  String get catTopup => 'بطاقة شحن';

  @override
  String get catBills => 'فواتير';

  @override
  String get catInstallments => 'أقساط';

  @override
  String get catOther => 'أخرى';

  @override
  String get byCategory => 'حسب الصنف';

  @override
  String get dailySpending => 'المصروف اليومي';

  @override
  String get total => 'المجموع';

  @override
  String get noDataForMonth => 'شهر خفيف على جيبك';

  @override
  String get dailyAverage => 'المعدل اليومي';

  @override
  String get topCategory => 'الصنف الأعلى';

  @override
  String get salaries => 'الرواتب';

  @override
  String get savingsVault => 'الادخار';

  @override
  String get addSalary => 'إضافة راتب';

  @override
  String get editSalary => 'تعديل الراتب';

  @override
  String get salaryTitle => 'الاسم (اختياري)';

  @override
  String get income => 'الدخل';

  @override
  String get expenses => 'المصاريف';

  @override
  String get savedToVault => 'إلى الادخار';

  @override
  String get remaining => 'المتبقي';

  @override
  String get inDinar => 'بالدينار العراقي';

  @override
  String get inDollar => 'بالدولار الأمريكي';

  @override
  String get noSalaries => 'بانتظار راتب هذا الشهر';

  @override
  String get vaultBalance => 'رصيد الادخار';

  @override
  String get deposit => 'إيداع';

  @override
  String get withdraw => 'سحب';

  @override
  String get deductFromSalary => 'الخصم من راتب الشهر';

  @override
  String get returnToSalary => 'الإرجاع إلى رصيد الشهر';

  @override
  String get noSavingsYet => 'الحصّالة تنتظر أول دينار';

  @override
  String get notEnoughInVault => 'رصيد الادخار غير كافٍ';

  @override
  String get history => 'السجل';

  @override
  String get fromSalary => 'من الراتب';

  @override
  String get toSalary => 'إلى الراتب';

  @override
  String get netBalance => 'الصافي';

  @override
  String get people => 'الأشخاص';

  @override
  String get totalPurchases => 'مجموع المشتريات';

  @override
  String get call => 'اتصال';

  @override
  String get owedToMe => 'ديون لي';

  @override
  String get iOwe => 'ديون عليّ';

  @override
  String get all => 'الكل';

  @override
  String get addPerson => 'إضافة شخص';

  @override
  String get editPerson => 'تعديل الشخص';

  @override
  String get personName => 'الاسم';

  @override
  String get phoneOptional => 'رقم الهاتف (اختياري)';

  @override
  String get noPeopleYet => 'لا أحد هنا بعد، وهذا جميل';

  @override
  String get noDebtsHint => 'أضف شخصاً لتسجيل الديون بينكما';

  @override
  String get noPurchasesHint => 'أضف شخصاً لتسجيل مشترياته';

  @override
  String get debtLent => 'أقرضتُه';

  @override
  String get debtBorrowed => 'اقترضتُ منه';

  @override
  String get debtTheyRepaid => 'سدّد لي';

  @override
  String get debtIRepaid => 'سدّدتُ له';

  @override
  String get settled => 'لا ديون';

  @override
  String get owesYou => 'مدين لك';

  @override
  String get youOwe => 'أنت مدين له';

  @override
  String get deletePerson => 'حذف الشخص';

  @override
  String get deletePersonConfirm => 'سيُحذف هذا الشخص وجميع سجلاته. هل أنت متأكد؟';

  @override
  String get noEntries => 'صفحة نظيفة';

  @override
  String get addPurchase => 'إضافة مشتريات';

  @override
  String get editPurchase => 'تعديل المشتريات';

  @override
  String get itemName => 'ماذا اشترى؟';

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get defaultCurrency => 'العملة الافتراضية';

  @override
  String get theme => 'المظهر';

  @override
  String get themeSystem => 'تلقائي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get manageCategories => 'إدارة الأصناف';

  @override
  String get about => 'حول التطبيق';

  @override
  String get aboutText => 'حصّالة — مصاريفك وادخارك واستثماراتك في مكان واحد.';

  @override
  String get required => 'مطلوب';

  @override
  String get invalidAmount => 'مبلغ غير صحيح';

  @override
  String get balance => 'الرصيد';

  @override
  String get confirm => 'تأكيد';

  @override
  String get currency => 'العملة';

  @override
  String get comingSoon => 'قريباً';

  @override
  String get fingerprintLock => 'قفل بالبصمة';

  @override
  String get cloudSync => 'المزامنة السحابية';

  @override
  String get splashTagline => 'مصاريفك · ادخارك · استثماراتك';

  @override
  String get goodMorning => 'صباح الخير';

  @override
  String get goodEvening => 'مساء الخير';

  @override
  String get investments => 'الاستثمار';

  @override
  String get addInvestment => 'استثمار جديد';

  @override
  String get editInvestment => 'تعديل الاستثمار';

  @override
  String get investmentType => 'نوع الاستثمار';

  @override
  String get addInvestmentType => 'نوع جديد';

  @override
  String get editInvestmentType => 'تعديل النوع';

  @override
  String get typeName => 'اسم النوع';

  @override
  String get quantityOptional => 'الكمية (اختياري)';

  @override
  String get unitOptional => 'الوحدة، مثل غرام (اختياري)';

  @override
  String get noInvestments => 'ازرع أول استثمار';

  @override
  String get noInvestmentsHint => 'سجّل الذهب والفضة وغيرها، وحدّد هل المبلغ من القاصة أو من الراتب.';

  @override
  String get totalInvested => 'مجموع الاستثمارات';

  @override
  String get deleteInvestmentTypeConfirm => 'هل تريد حذف هذا النوع؟ إذا كانت عليه استثمارات سيُخفى فقط.';

  @override
  String get invGold => 'ذهب';

  @override
  String get invSilver => 'فضة';

  @override
  String get invDollar => 'دولار';

  @override
  String get invStocks => 'أسهم';

  @override
  String get invCrypto => 'عملات رقمية';

  @override
  String get invRealestate => 'عقار';

  @override
  String get invBusiness => 'مشروع';

  @override
  String get fundSource => 'من أين المبلغ؟';

  @override
  String get fundDestination => 'أين يذهب المبلغ؟';

  @override
  String get sourceNone => 'لا شيء';

  @override
  String get sourceVault => 'القاصة';

  @override
  String get sourceSalary => 'الراتب';

  @override
  String get fromVault => 'من القاصة';

  @override
  String get toVault => 'إلى القاصة';

  @override
  String get sourceNoneHint => 'لن يؤثر على الراتب ولا على القاصة.';

  @override
  String get sourceVaultOutHint => 'سيُخصم المبلغ من رصيد القاصة.';

  @override
  String get sourceSalaryOutHint => 'سيُخصم المبلغ من متبقي راتب هذا الشهر.';

  @override
  String get sourceVaultInHint => 'سيُضاف المبلغ إلى رصيد القاصة.';

  @override
  String get sourceSalaryInHint => 'سيُضاف المبلغ إلى متبقي راتب هذا الشهر.';

  @override
  String get whatsapp => 'واتساب';

  @override
  String get cannotOpen => 'تعذّر فتح التطبيق';

  @override
  String get debtLentDesc => 'أعطيته مبلغاً ديناً';

  @override
  String get debtBorrowedDesc => 'أخذت منه مبلغاً ديناً';

  @override
  String get debtTheyRepaidDesc => 'أرجع لي جزءاً من الدين';

  @override
  String get debtIRepaidDesc => 'أرجعت له جزءاً من الدين';

  @override
  String get netDebts => 'صافي الديون';

  @override
  String get chooseCategory => 'اختر الصنف';

  @override
  String get confirmAdd => 'إضافة';

  @override
  String get tapCategoryHint => 'اضغط على أي صنف لعرض مصاريفه وتعديلها أو حذفها.';

  @override
  String get monthExpenses => 'مصاريف الشهر';

  @override
  String get cumulativeSpending => 'الصرف خلال الشهر';

  @override
  String get lastMonth => 'الشهر الماضي';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get deleteInvestmentConfirm => 'هل تريد حذف هذا الاستثمار؟';

  @override
  String get investmentSaved => 'تم حفظ الاستثمار';

  @override
  String get byType => 'حسب النوع';

  @override
  String get records => 'السجل';

  @override
  String get debtsAndInvestments => 'ديون واستثمارات';

  @override
  String get addPhone => 'أضف رقم الهاتف للاتصال أو واتساب';

  @override
  String get whatToRecord => 'ماذا تريد أن تسجّل؟';

  @override
  String get fontLabel => 'الخط';

  @override
  String get actionExpense => 'مصروف';

  @override
  String get actionSalary => 'راتب';

  @override
  String get actionSave => 'ادخار';

  @override
  String get actionInvest => 'استثمار';

  @override
  String get budgetUsed => 'من الراتب';

  @override
  String get repeatExpense => 'تكرار اليوم';

  @override
  String get expenseRepeated => 'تم تكرار المصروف';

  @override
  String get deleteExpense => 'حذف المصروف';

  @override
  String get deleteMonthExpenses => 'حذف مصاريف الشهر';

  @override
  String get monthExpensesDeleted => 'تم حذف مصاريف الشهر';

  @override
  String get more => 'المزيد';

  @override
  String get clear => 'مسح';

  @override
  String get swipeHint => 'اسحب أي مصروف لتعديله أو حذفه، أو اضغط عليه مطولاً لمزيد من الخيارات.';

  @override
  String get appLock => 'قفل التطبيق';

  @override
  String get appLockSubtitle => 'Face ID أو البصمة عند فتح التطبيق';

  @override
  String get unlock => 'فتح القفل';

  @override
  String get lockedTitle => 'حصّالة مقفلة';

  @override
  String get unlockReason => 'افتح حصّالة للمتابعة';

  @override
  String get biometricUnavailable =>
      'القفل الحيوي غير متاح على هذا الجهاز. فعّل Face ID أو البصمة من إعدادات الجهاز أولاً.';

  @override
  String get backup => 'النسخ الاحتياطي';

  @override
  String get exportBackup => 'تصدير نسخة احتياطية';

  @override
  String get importBackup => 'استعادة نسخة احتياطية';

  @override
  String get backupFooter => 'احفظ ملف النسخة في iCloud أو Google Drive أو أرسله لنفسك، واستعده عند تغيير الهاتف.';

  @override
  String get importConfirm => 'ستُستبدل كل البيانات الحالية بمحتوى النسخة الاحتياطية. هل تريد المتابعة؟';

  @override
  String get restore => 'استعادة';

  @override
  String get backupImported => 'تمت استعادة البيانات بنجاح';

  @override
  String get backupInvalid => 'الملف ليس نسخة احتياطية صالحة من حصّالة';

  @override
  String get dataSection => 'البيانات';

  @override
  String get security => 'الأمان';

  @override
  String get general => 'عام';

  @override
  String get version => 'الإصدار';

  @override
  String get todayExpenses => 'مصاريف اليوم';

  @override
  String get addNote => 'ملاحظة';

  @override
  String get typeAmountThenCategory => 'اكتب المبلغ ثم اختر الصنف';

  @override
  String get addSalaryToSeeRemaining => 'أضف راتبك لترى المتبقي';

  @override
  String get noExpensesToday => 'لا مصاريف اليوم بعد';

  @override
  String get noExpensesTodayHint => 'يوم هادئ، محفظتك مرتاحة';

  @override
  String get investmentsEntryHint => 'الذهب والفضة والأسهم وغيرها';

  @override
  String get purchasesEntryHint => 'أغراض تشتريها لغيرك';

  @override
  String get noDataHint => 'شهر نظيف تماماً، استمر!';

  @override
  String get noEntriesHint => 'ابدأ بأول سجل من الزر في الأعلى';

  @override
  String get noSalariesHint => 'أضف راتبك ليبدأ العدّ';

  @override
  String get noSavingsHint => 'كل دينار تدّخره اليوم يفرحك غداً';

  @override
  String get moodGreat => 'ممتاز';

  @override
  String get moodGood => 'جيد';

  @override
  String get moodCareful => 'انتبه';

  @override
  String get moodAlmostOut => 'قارب النفاد';

  @override
  String get moodNegative => 'بالسالب';

  @override
  String get incomeSaved => 'تم حفظ الدخل';

  @override
  String get depositSaved => 'تم الإيداع في الحصّالة';

  @override
  String get withdrawSaved => 'تم السحب من الحصّالة';

  @override
  String get debtSaved => 'تم التسجيل';

  @override
  String get purchaseSaved => 'تم حفظ المشترى';

  @override
  String get personSaved => 'تمت إضافة الشخص';

  @override
  String get categorySaved => 'تم حفظ الصنف';

  @override
  String get changesSaved => 'تم حفظ التعديل';

  @override
  String leftAfterExpense(String amount) {
    return 'المتبقي بعد هذا المصروف: $amount';
  }

  @override
  String perDayLeft(String amount) {
    return 'المتاح باليوم: $amount';
  }

  @override
  String salaryNumbered(String n) {
    return 'راتب $n';
  }

  @override
  String carriedFrom(String month) {
    return 'متبقي من $month';
  }

  @override
  String salaryOfMonth(String month) {
    return 'راتب شهر $month';
  }

  @override
  String debtReminder(String name, String amount) {
    return 'مرحباً $name، تذكير بسيط بخصوص المبلغ: $amount. شكراً لك 🌷';
  }

  @override
  String deleteMonthConfirm(String month, int count) {
    return 'سيتم حذف جميع مصاريف $month (عددها $count). يمكنك التراجع مباشرةً بعد الحذف.';
  }

  @override
  String expensesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروفاً',
      few: '$count مصاريف',
      two: 'مصروفان',
      one: 'مصروف واحد',
      zero: 'لا توجد مصاريف',
    );
    return '$_temp0';
  }

  @override
  String purchasesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count غرضاً',
      few: '$count أغراض',
      two: 'غرضان',
      one: 'غرض واحد',
      zero: 'لا توجد مشتريات',
    );
    return '$_temp0';
  }

  @override
  String vsLastMonth(String percent) {
    return '$percent مقارنةً بالشهر الماضي';
  }

  @override
  String percentOfTotal(String percent) {
    return '$percent% من المجموع';
  }
}

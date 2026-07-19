/// Data models mirroring the server API (see the web repo's lib/types.ts).
library;

double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;
int _i(dynamic v) => (v as num?)?.toInt() ?? 0;

class Person {
  final int id;
  final String name;
  const Person({required this.id, required this.name});
  factory Person.fromJson(Map<String, dynamic> j) =>
      Person(id: _i(j['id']), name: j['name'] as String? ?? '');
}

class Settings {
  final String mode; // 'solo' | 'household'
  final String framework;
  final double needsPct;
  final double wantsPct;
  final double savingsPct;
  final bool onboarded;
  final double surpriseAlertPct;
  final bool tourSeen;
  final List<Person> persons;

  const Settings({
    required this.mode,
    required this.framework,
    required this.needsPct,
    required this.wantsPct,
    required this.savingsPct,
    required this.onboarded,
    required this.surpriseAlertPct,
    required this.tourSeen,
    required this.persons,
  });

  bool get isHousehold => mode == 'household';

  String personName(int id) =>
      persons.where((p) => p.id == id).map((p) => p.name).firstOrNull ??
      'Person $id';

  String ownerLabel(String? tag) => switch (tag) {
        'p1' => personName(1),
        'p2' => personName(2),
        'joint' => 'Joint',
        _ => '',
      };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        mode: j['mode'] as String? ?? 'solo',
        framework: j['framework'] as String? ?? '50/30/20',
        needsPct: _d(j['needs_pct']),
        wantsPct: _d(j['wants_pct']),
        savingsPct: _d(j['savings_pct']),
        onboarded: j['onboarded'] == true,
        surpriseAlertPct: _d(j['surprise_alert_pct']),
        tourSeen: j['tour_seen'] == true,
        persons: [
          for (final p in (j['persons'] as List? ?? [])) Person.fromJson(p),
        ],
      );
}

class Category {
  final int id;
  final String bucket; // 'needs' | 'wants' | 'savings'
  final String name;
  final String icon;
  final String? ownerTag;
  final bool isBuffer;
  final String? investType;
  final bool archived;

  const Category({
    required this.id,
    required this.bucket,
    required this.name,
    required this.icon,
    this.ownerTag,
    this.isBuffer = false,
    this.investType,
    this.archived = false,
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: _i(j['id']),
        bucket: j['bucket'] as String,
        name: j['name'] as String,
        icon: j['icon'] as String? ?? 'category',
        ownerTag: j['owner_tag'] as String?,
        isBuffer: j['is_buffer'] == true,
        investType: j['invest_type'] as String?,
        archived: j['archived'] == true,
      );
}

class AutoItem {
  final int id;
  final String name;
  final double amount;
  const AutoItem({required this.id, required this.name, required this.amount});
}

class CategoryMonth extends Category {
  final double planned;
  final double autoPlanned;
  final double actual;
  final double tentativeTotal;
  final double totalPlanned;
  final List<AutoItem> instalmentItems;
  final List<AutoItem> recurringItems;

  const CategoryMonth({
    required super.id,
    required super.bucket,
    required super.name,
    required super.icon,
    super.ownerTag,
    super.isBuffer,
    super.investType,
    super.archived,
    required this.planned,
    required this.autoPlanned,
    required this.actual,
    required this.tentativeTotal,
    required this.totalPlanned,
    required this.instalmentItems,
    required this.recurringItems,
  });

  factory CategoryMonth.fromJson(Map<String, dynamic> j) => CategoryMonth(
        id: _i(j['id']),
        bucket: j['bucket'] as String,
        name: j['name'] as String,
        icon: j['icon'] as String? ?? 'category',
        ownerTag: j['owner_tag'] as String?,
        isBuffer: j['is_buffer'] == true,
        investType: j['invest_type'] as String?,
        archived: j['archived'] == true,
        planned: _d(j['planned']),
        autoPlanned: _d(j['auto_planned']),
        actual: _d(j['actual']),
        tentativeTotal: _d(j['tentative_total']),
        totalPlanned: _d(j['total_planned']),
        instalmentItems: [
          for (final x in (j['instalment_items'] as List? ?? []))
            AutoItem(id: _i(x['id']), name: x['name'], amount: _d(x['monthly'])),
        ],
        recurringItems: [
          for (final x in (j['recurring_items'] as List? ?? []))
            AutoItem(id: _i(x['id']), name: x['name'], amount: _d(x['amount'])),
        ],
      );
}

class BucketSummary {
  final String bucket;
  final double planned;
  final double actual;
  final double targetPct;
  final double plannedPctOfIncome;
  final double actualPctOfIncome;

  const BucketSummary({
    required this.bucket,
    required this.planned,
    required this.actual,
    required this.targetPct,
    required this.plannedPctOfIncome,
    required this.actualPctOfIncome,
  });

  factory BucketSummary.fromJson(Map<String, dynamic> j) => BucketSummary(
        bucket: j['bucket'] as String,
        planned: _d(j['planned']),
        actual: _d(j['actual']),
        targetPct: _d(j['target_pct']),
        plannedPctOfIncome: _d(j['planned_pct_of_income']),
        actualPctOfIncome: _d(j['actual_pct_of_income']),
      );
}

class IncomeSource {
  final int id;
  final String month;
  final int personId;
  final String name;
  final double amount;

  const IncomeSource({
    required this.id,
    required this.month,
    required this.personId,
    required this.name,
    required this.amount,
  });

  factory IncomeSource.fromJson(Map<String, dynamic> j) => IncomeSource(
        id: _i(j['id']),
        month: j['month'] as String,
        personId: _i(j['person_id']),
        name: j['name'] as String,
        amount: _d(j['amount']),
      );
}

class Expense {
  final int id;
  final String month;
  final int categoryId;
  final String name;
  final double amount;
  final String? spentOn;
  final String? ownerTag;
  final bool tentative;
  final bool surprise;
  final String? note;
  final String createdAt;

  const Expense({
    required this.id,
    required this.month,
    required this.categoryId,
    required this.name,
    required this.amount,
    this.spentOn,
    this.ownerTag,
    this.tentative = false,
    this.surprise = false,
    this.note,
    this.createdAt = '',
  });

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: _i(j['id']),
        month: j['month'] as String,
        categoryId: _i(j['category_id']),
        name: j['name'] as String,
        amount: _d(j['amount']),
        spentOn: j['spent_on'] as String?,
        ownerTag: j['owner_tag'] as String?,
        tentative: j['tentative'] == true,
        surprise: j['surprise'] == true,
        note: j['note'] as String?,
        createdAt: j['created_at'] as String? ?? '',
      );
}

class Instalment {
  final int id;
  final String name;
  final String icon;
  final int categoryId;
  final double total;
  final int months;
  final String startMonth;
  final String? ownerTag;
  final double monthly;
  final int paidCount;
  final bool active;
  final String endMonth;

  const Instalment({
    required this.id,
    required this.name,
    required this.icon,
    required this.categoryId,
    required this.total,
    required this.months,
    required this.startMonth,
    this.ownerTag,
    required this.monthly,
    required this.paidCount,
    required this.active,
    required this.endMonth,
  });

  factory Instalment.fromJson(Map<String, dynamic> j) => Instalment(
        id: _i(j['id']),
        name: j['name'] as String,
        icon: j['icon'] as String? ?? 'credit_card',
        categoryId: _i(j['category_id']),
        total: _d(j['total']),
        months: _i(j['months']),
        startMonth: j['start_month'] as String,
        ownerTag: j['owner_tag'] as String?,
        monthly: _d(j['monthly']),
        paidCount: _i(j['paid_count']),
        active: j['active'] == true,
        endMonth: j['end_month'] as String? ?? '',
      );
}

class Recurring {
  final int id;
  final String name;
  final String icon;
  final int categoryId;
  final double amount;
  final String schedule;
  final List<int> dueMonths;
  final String? ownerTag;

  const Recurring({
    required this.id,
    required this.name,
    required this.icon,
    required this.categoryId,
    required this.amount,
    required this.schedule,
    required this.dueMonths,
    this.ownerTag,
  });

  factory Recurring.fromJson(Map<String, dynamic> j) => Recurring(
        id: _i(j['id']),
        name: j['name'] as String,
        icon: j['icon'] as String? ?? 'event_repeat',
        categoryId: _i(j['category_id']),
        amount: _d(j['amount']),
        schedule: j['schedule'] as String,
        dueMonths: [for (final m in (j['due_months'] as List? ?? [])) _i(m)],
        ownerTag: j['owner_tag'] as String?,
      );
}

class MonthBundle {
  final String month;
  final Settings settings;
  final List<IncomeSource> incomes;
  final double totalIncome;
  final Map<int, double> incomeByPerson;
  final List<CategoryMonth> categories;
  final List<BucketSummary> buckets;
  final List<Instalment> instalments;
  final List<Expense> tentative;
  final List<Expense> expenses;
  final double unallocated;
  final bool closed;

  const MonthBundle({
    required this.month,
    required this.settings,
    required this.incomes,
    required this.totalIncome,
    required this.incomeByPerson,
    required this.categories,
    required this.buckets,
    required this.instalments,
    required this.tentative,
    required this.expenses,
    required this.unallocated,
    required this.closed,
  });

  BucketSummary bucket(String name) =>
      buckets.firstWhere((b) => b.bucket == name);

  CategoryMonth? category(int id) =>
      categories.where((c) => c.id == id).firstOrNull;

  factory MonthBundle.fromJson(Map<String, dynamic> j) => MonthBundle(
        month: j['month'] as String,
        settings: Settings.fromJson(j['settings']),
        incomes: [
          for (final x in (j['incomes'] as List? ?? [])) IncomeSource.fromJson(x),
        ],
        totalIncome: _d(j['total_income']),
        incomeByPerson: {
          for (final e in (j['income_by_person'] as Map? ?? {}).entries)
            int.parse(e.key as String): _d(e.value),
        },
        categories: [
          for (final x in (j['categories'] as List? ?? []))
            CategoryMonth.fromJson(x),
        ],
        buckets: [
          for (final x in (j['buckets'] as List? ?? [])) BucketSummary.fromJson(x),
        ],
        instalments: [
          for (final x in (j['instalments'] as List? ?? [])) Instalment.fromJson(x),
        ],
        tentative: [
          for (final x in (j['tentative'] as List? ?? [])) Expense.fromJson(x),
        ],
        expenses: [
          for (final x in (j['expenses'] as List? ?? [])) Expense.fromJson(x),
        ],
        unallocated: _d(j['unallocated']),
        closed: j['closed'] == true,
      );
}

class SurpriseSuggestion {
  final int categoryId;
  final String categoryName;
  final String bucket;
  final double remaining;
  final double take;

  const SurpriseSuggestion({
    required this.categoryId,
    required this.categoryName,
    required this.bucket,
    required this.remaining,
    required this.take,
  });

  factory SurpriseSuggestion.fromJson(Map<String, dynamic> j) =>
      SurpriseSuggestion(
        categoryId: _i(j['category_id']),
        categoryName: j['category_name'] as String,
        bucket: j['bucket'] as String,
        remaining: _d(j['remaining']),
        take: _d(j['take']),
      );
}

class SurprisePreview {
  final int categoryId;
  final String bucket;
  final double amount;
  final double bucketPlanned;
  final double bucketActualBefore;
  final double bucketActualAfter;
  final double overflow;
  final List<SurpriseSuggestion> suggestions;

  const SurprisePreview({
    required this.categoryId,
    required this.bucket,
    required this.amount,
    required this.bucketPlanned,
    required this.bucketActualBefore,
    required this.bucketActualAfter,
    required this.overflow,
    required this.suggestions,
  });

  factory SurprisePreview.fromJson(Map<String, dynamic> j) => SurprisePreview(
        categoryId: _i(j['category_id']),
        bucket: j['bucket'] as String,
        amount: _d(j['amount']),
        bucketPlanned: _d(j['bucket_planned']),
        bucketActualBefore: _d(j['bucket_actual_before']),
        bucketActualAfter: _d(j['bucket_actual_after']),
        overflow: _d(j['overflow']),
        suggestions: [
          for (final s in (j['suggestions'] as List? ?? []))
            SurpriseSuggestion.fromJson(s),
        ],
      );
}

class YearMonthSummary {
  final String month;
  final double income;
  final double planned;
  final double actual;
  final bool closed;
  final List<BucketSummary> buckets;

  const YearMonthSummary({
    required this.month,
    required this.income,
    required this.planned,
    required this.actual,
    required this.closed,
    required this.buckets,
  });

  factory YearMonthSummary.fromJson(Map<String, dynamic> j) => YearMonthSummary(
        month: j['month'] as String,
        income: _d(j['income']),
        planned: _d(j['planned']),
        actual: _d(j['actual']),
        closed: j['closed'] == true,
        buckets: [
          for (final x in (j['buckets'] as List? ?? [])) BucketSummary.fromJson(x),
        ],
      );
}

class UnspentItem {
  final int categoryId;
  final String name;
  final String bucket;
  final double unspent;

  const UnspentItem({
    required this.categoryId,
    required this.name,
    required this.bucket,
    required this.unspent,
  });

  factory UnspentItem.fromJson(Map<String, dynamic> j) => UnspentItem(
        categoryId: _i(j['category_id']),
        name: j['name'] as String,
        bucket: j['bucket'] as String,
        unspent: _d(j['unspent']),
      );
}

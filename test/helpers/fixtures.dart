import 'package:finance_planner_mobile/models/models.dart';

/// A realistic July-2026 household bundle mirroring the web app's E2E data.
MonthBundle fixtureBundle({String month = '2026-07'}) =>
    MonthBundle.fromJson({
      'month': month,
      'settings': {
        'mode': 'household',
        'framework': '50/30/20',
        'needs_pct': 50,
        'wants_pct': 30,
        'savings_pct': 20,
        'onboarded': true,
        'surprise_alert_pct': 5,
        'tour_seen': true,
        'persons': [
          {'id': 1, 'name': 'Guppy'},
          {'id': 2, 'name': 'Chappy'},
        ],
      },
      'incomes': [
        {'id': 1, 'month': month, 'person_id': 1, 'name': 'Main Job', 'amount': 2800},
        {'id': 2, 'month': month, 'person_id': 2, 'name': 'Main Job', 'amount': 2400},
        {'id': 3, 'month': month, 'person_id': 2, 'name': 'Side Income', 'amount': 220},
      ],
      'total_income': 5420,
      'income_by_person': {'1': 2800.0, '2': 2620.0},
      'categories': [
        {
          'id': 1, 'bucket': 'needs', 'name': 'Rent', 'icon': 'home',
          'owner_tag': 'joint', 'is_buffer': false, 'invest_type': null,
          'archived': false, 'sort': 0, 'planned': 1400.0, 'auto_planned': 0.0,
          'actual': 1400.0, 'tentative_total': 0.0, 'total_planned': 1400.0,
          'instalment_items': [], 'recurring_items': [],
        },
        {
          'id': 8, 'bucket': 'needs', 'name': 'Groceries', 'icon': 'shopping_cart',
          'owner_tag': null, 'is_buffer': false, 'invest_type': null,
          'archived': false, 'sort': 7, 'planned': 550.0, 'auto_planned': 0.0,
          'actual': 123.45, 'tentative_total': 0.0, 'total_planned': 550.0,
          'instalment_items': [], 'recurring_items': [],
        },
        {
          'id': 5, 'bucket': 'needs', 'name': 'Rundfunkbeitrag', 'icon': 'radio',
          'owner_tag': null, 'is_buffer': false, 'invest_type': null,
          'archived': false, 'sort': 4, 'planned': 0.0, 'auto_planned': 55.08,
          'actual': 0.0, 'tentative_total': 0.0, 'total_planned': 55.08,
          'instalment_items': [],
          'recurring_items': [
            {'id': 1, 'name': 'Rundfunkbeitrag', 'amount': 55.08},
          ],
        },
        {
          'id': 15, 'bucket': 'wants', 'name': 'Leisure', 'icon': 'sports_esports',
          'owner_tag': null, 'is_buffer': false, 'invest_type': null,
          'archived': false, 'sort': 0, 'planned': 200.0, 'auto_planned': 0.0,
          'actual': 40.0, 'tentative_total': 0.0, 'total_planned': 200.0,
          'instalment_items': [], 'recurring_items': [],
        },
        {
          'id': 18, 'bucket': 'wants', 'name': 'Travel', 'icon': 'flight',
          'owner_tag': null, 'is_buffer': false, 'invest_type': null,
          'archived': false, 'sort': 3, 'planned': 300.0, 'auto_planned': 300.0,
          'actual': 0.0, 'tentative_total': 85.0, 'total_planned': 600.0,
          'instalment_items': [
            {'id': 1, 'name': 'Faroe Islands Trip', 'monthly': 300.0},
          ],
          'recurring_items': [],
        },
        {
          'id': 22, 'bucket': 'savings', 'name': 'Savings', 'icon': 'savings',
          'owner_tag': null, 'is_buffer': false, 'invest_type': null,
          'archived': false, 'sort': 0, 'planned': 700.0, 'auto_planned': 0.0,
          'actual': 700.0, 'tentative_total': 0.0, 'total_planned': 700.0,
          'instalment_items': [], 'recurring_items': [],
        },
        {
          'id': 23, 'bucket': 'savings', 'name': 'Investments', 'icon': 'trending_up',
          'owner_tag': null, 'is_buffer': false, 'invest_type': 'stocks',
          'archived': false, 'sort': 1, 'planned': 0.0, 'auto_planned': 0.0,
          'actual': 0.0, 'tentative_total': 0.0, 'total_planned': 0.0,
          'instalment_items': [], 'recurring_items': [],
        },
        {
          'id': 24, 'bucket': 'savings', 'name': 'Emergency Buffer', 'icon': 'shield',
          'owner_tag': null, 'is_buffer': true, 'invest_type': null,
          'archived': false, 'sort': 2, 'planned': 150.0, 'auto_planned': 0.0,
          'actual': 0.0, 'tentative_total': 0.0, 'total_planned': 150.0,
          'instalment_items': [], 'recurring_items': [],
        },
      ],
      'buckets': [
        {
          'bucket': 'needs', 'planned': 2005.08, 'actual': 1523.45,
          'target_pct': 50, 'planned_pct_of_income': 37.0,
          'actual_pct_of_income': 28.1,
        },
        {
          'bucket': 'wants', 'planned': 800.0, 'actual': 40.0,
          'target_pct': 30, 'planned_pct_of_income': 14.8,
          'actual_pct_of_income': 0.7,
        },
        {
          'bucket': 'savings', 'planned': 850.0, 'actual': 700.0,
          'target_pct': 20, 'planned_pct_of_income': 15.7,
          'actual_pct_of_income': 12.9,
        },
      ],
      'instalments': [
        {
          'id': 1, 'name': 'Faroe Islands Trip', 'icon': 'flight',
          'category_id': 18, 'total': 900, 'months': 3,
          'start_month': '2026-07', 'owner_tag': null, 'monthly': 300.0,
          'paid_count': 1, 'active': true, 'end_month': '2026-09',
        },
      ],
      'tentative': [
        {
          'id': 9, 'month': month, 'category_id': 18, 'name': 'Concert Tickets',
          'amount': 85.0, 'spent_on': null, 'owner_tag': null, 'tentative': true,
          'surprise': false, 'note': null, 'created_at': '2026-07-10 10:00:00',
        },
      ],
      'expenses': [
        {
          'id': 11, 'month': month, 'category_id': 14, 'name': 'Beanie Vet Emergency',
          'amount': 185.0, 'spent_on': null, 'owner_tag': 'joint', 'tentative': false,
          'surprise': true, 'note': null, 'created_at': '2026-07-15 09:00:00',
        },
        {
          'id': 10, 'month': month, 'category_id': 1, 'name': 'July Rent',
          'amount': 1400.0, 'spent_on': '2026-07-01', 'owner_tag': 'joint',
          'tentative': false, 'surprise': false, 'note': null,
          'created_at': '2026-07-01 08:00:00',
        },
        {
          'id': 9, 'month': month, 'category_id': 18, 'name': 'Concert Tickets',
          'amount': 85.0, 'spent_on': null, 'owner_tag': null, 'tentative': true,
          'surprise': false, 'note': null, 'created_at': '2026-07-10 10:00:00',
        },
        {
          'id': 8, 'month': month, 'category_id': 8, 'name': 'Rewe Big Shop',
          'amount': 123.45, 'spent_on': null, 'owner_tag': 'joint',
          'tentative': false, 'surprise': false, 'note': null,
          'created_at': '2026-07-05 18:30:00',
        },
      ],
      'unallocated': 1764.92,
      'closed': false,
    });

SurprisePreview fixtureSurprisePreview() => SurprisePreview.fromJson({
      'category_id': 8,
      'bucket': 'needs',
      'amount': 185.0,
      'bucket_planned': 2005.08,
      'bucket_actual_before': 1523.45,
      'bucket_actual_after': 1708.45,
      'overflow': 0.0,
      'suggestions': [
        {
          'category_id': 24, 'category_name': 'Emergency Buffer',
          'bucket': 'savings', 'remaining': 150.0, 'take': 150.0,
        },
        {
          'category_id': 15, 'category_name': 'Leisure',
          'bucket': 'wants', 'remaining': 160.0, 'take': 35.0,
        },
      ],
    });

List<YearMonthSummary> fixtureYear(int year) => [
      for (var m = 1; m <= 12; m++)
        YearMonthSummary.fromJson({
          'month': '$year-${m.toString().padLeft(2, '0')}',
          'income': m <= 7 ? 5420.0 : 0.0,
          'planned': m <= 7 ? 3655.08 : 0.0,
          'actual': m <= 7 ? 2263.45 : 0.0,
          'closed': m < 7,
          'buckets': [
            {
              'bucket': 'needs', 'planned': 2005.08,
              'actual': m <= 7 ? 1523.45 : 0.0, 'target_pct': 50,
              'planned_pct_of_income': 37.0, 'actual_pct_of_income': 28.1,
            },
            {
              'bucket': 'wants', 'planned': 800.0,
              'actual': m <= 7 ? 40.0 : 0.0, 'target_pct': 30,
              'planned_pct_of_income': 14.8, 'actual_pct_of_income': 0.7,
            },
            {
              'bucket': 'savings', 'planned': 850.0,
              'actual': m <= 7 ? 700.0 : 0.0, 'target_pct': 20,
              'planned_pct_of_income': 15.7, 'actual_pct_of_income': 12.9,
            },
          ],
        }),
    ];

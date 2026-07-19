import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'settings/account_identity_card.dart';
import 'settings/category_manager.dart';
import 'settings/framework_card.dart';
import 'settings/impact_alerts_row.dart';
import 'tour.dart';

/// Settings tab: identity, budgeting framework, configuration rows and sign-out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = state.settings;
    if (settings == null) {
      return const Center(
        child: CircularProgressIndicator(color: FH.navy, strokeWidth: 3),
      );
    }
    return RefreshIndicator(
      onRefresh: () => context.read<AppState>().refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          _sectionLabel('Account Identity'),
          AccountIdentityCard(settings: settings),
          const SizedBox(height: 28),
          _sectionLabel('Budgeting Framework'),
          FrameworkCard(settings: settings),
          const SizedBox(height: 28),
          _sectionLabel('Configuration'),
          FHCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                CategoryManagerRow(settings: settings),
                const Divider(height: 1, color: FH.line),
                ImpactAlertsRow(settings: settings),
                const Divider(height: 1, color: FH.line),
                _AppTourRow(),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _SignOutButton(),
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                const Text(
                  'Fiscal Harmony • v1.0 (mobile)',
                  style: TextStyle(fontSize: 12, color: FH.faint),
                ),
                const SizedBox(height: 4),
                Text(
                  context.read<AppState>().api.baseUrl,
                  style: const TextStyle(fontSize: 11, color: FH.faint),
                ),
              ],
            ),
          ),
          if (state.loading) ...[
            const SizedBox(height: 8),
            const Center(
              child: Text('Syncing…',
                  style: TextStyle(fontSize: 12, color: FH.faint)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Text(text.toUpperCase(), style: FH.labelCaps),
      );
}

class _AppTourRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => showHelpTour(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.help_outline, size: 22, color: FH.muted),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'App Tour',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
            const Text('Replay the intro',
                style: TextStyle(fontSize: 12, color: FH.faint)),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 20, color: FH.faint),
          ],
        ),
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FHCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => context.read<AppState>().logout(),
        borderRadius: BorderRadius.circular(FH.radiusCard),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.logout, size: 22, color: FH.error),
              SizedBox(width: 12),
              Text(
                'Sign Out',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: FH.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

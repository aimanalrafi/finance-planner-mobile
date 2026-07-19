import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/icon_map.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'frameworks.dart';

const List<({String id, String label, IconData icon, Color tone})> _buckets = [
  (
    id: 'needs',
    label: 'Needs',
    icon: Icons.account_balance_outlined,
    tone: FH.navy
  ),
  (
    id: 'wants',
    label: 'Wants',
    icon: Icons.storefront_outlined,
    tone: FH.emerald
  ),
  (
    id: 'savings',
    label: 'Savings',
    icon: Icons.savings_outlined,
    tone: FH.amber
  ),
];

/// Configuration row that opens the full category-management sheet.
class CategoryManagerRow extends StatelessWidget {
  final Settings settings;
  const CategoryManagerRow({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => showFHSheet(
        context,
        title: 'Categories',
        builder: (_) => _CategoryManagerBody(settings: settings),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.category_outlined, size: 22, color: FH.navySoft),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Category Management',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.chevron_right, size: 22, color: FH.faint),
          ],
        ),
      ),
    );
  }
}

class _CategoryManagerBody extends StatefulWidget {
  final Settings settings;
  const _CategoryManagerBody({required this.settings});

  @override
  State<_CategoryManagerBody> createState() => _CategoryManagerBodyState();
}

class _CategoryManagerBodyState extends State<_CategoryManagerBody> {
  List<Category> _cats = [];
  bool _loading = true;
  String? _error;
  String? _note;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cats = await context
          .read<AppState>()
          .api
          .categories(includeArchived: true);
      if (!mounted) return;
      setState(() {
        _cats = cats;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load categories';
        _loading = false;
      });
    }
  }

  /// Reloads the sheet's list and refreshes global state after a mutation.
  Future<void> _reload() async {
    await _load();
    if (mounted) await context.read<AppState>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _cats.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: FH.navy, strokeWidth: 3),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_note != null) ...[
          _NoteBanner(_note!, onClose: () => setState(() => _note = null)),
          const SizedBox(height: 12),
        ],
        if (_error != null) ...[
          ErrorBanner(_error!),
          const SizedBox(height: 12),
        ],
        for (final b in _buckets) ...[
          _bucketSection(b),
          const SizedBox(height: 20),
        ],
      ],
    );
  }

  Widget _bucketSection(
      ({String id, String label, IconData icon, Color tone}) b) {
    final rows = _cats.where((c) => c.bucket == b.id).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(b.icon, size: 20, color: b.tone),
            const SizedBox(width: 8),
            Text(
              b.label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 6),
            Text('(${rows.length})',
                style: const TextStyle(fontSize: 14, color: FH.faint)),
          ],
        ),
        const SizedBox(height: 10),
        for (final c in rows) ...[
          _CategoryRow(
            cat: c,
            settings: widget.settings,
            onEdit: () => _openEdit(c),
            onArchiveToggle: () => _toggleArchive(c),
            onDelete: () => _delete(c),
          ),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _openAdd(b.id),
            style: TextButton.styleFrom(
              foregroundColor: FH.emeraldDeep,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add category',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  Future<void> _openEdit(Category c) async {
    final saved = await showFHSheet<bool>(
      context,
      title: 'Edit category',
      builder: (_) => _CategoryEditSheet(cat: c, settings: widget.settings),
    );
    if (saved == true) await _reload();
  }

  Future<void> _openAdd(String bucket) async {
    final added = await showFHSheet<bool>(
      context,
      title: 'New category',
      builder: (_) => _AddCategorySheet(bucket: bucket),
    );
    if (added == true) await _reload();
  }

  Future<void> _toggleArchive(Category c) async {
    try {
      await context
          .read<AppState>()
          .api
          .updateCategory(c.id, {'archived': !c.archived});
      await _reload();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not update category');
    }
  }

  Future<void> _delete(Category c) async {
    try {
      final res = await context.read<AppState>().api.deleteCategory(c.id);
      if (mounted && res['archived'] == true) {
        setState(() => _note =
            '"${c.name}" has history, so it was archived instead of deleted.');
      }
      await _reload();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not delete category');
    }
  }
}

class _CategoryRow extends StatelessWidget {
  final Category cat;
  final Settings settings;
  final VoidCallback onEdit;
  final VoidCallback onArchiveToggle;
  final VoidCallback onDelete;

  const _CategoryRow({
    required this.cat,
    required this.settings,
    required this.onEdit,
    required this.onArchiveToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final owner = settings.isHousehold ? settings.ownerLabel(cat.ownerTag) : '';
    return Opacity(
      opacity: cat.archived ? 0.55 : 1,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(FH.radiusField),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(FH.radiusField),
            border: Border.all(color: FH.line),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: FH.lav,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(iconFor(cat.icon), size: 20, color: FH.navySoft),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            cat.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (cat.archived) ...[
                          const SizedBox(width: 8),
                          const FHChip('Archived',
                              bg: FH.slateSurface, fg: FH.faint),
                        ],
                      ],
                    ),
                    if (owner.isNotEmpty || cat.investType != null) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        children: [
                          if (owner.isNotEmpty) FHChip(owner),
                          if (cat.investType != null)
                            FHChip(cat.investType!,
                                bg: FH.cream, fg: FH.amber),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20, color: FH.muted),
                onSelected: (v) {
                  if (v == 'archive') onArchiveToggle();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(cat.archived ? 'Unarchive' : 'Archive'),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: TextStyle(color: FH.error)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteBanner extends StatelessWidget {
  final String message;
  final VoidCallback onClose;
  const _NoteBanner(this.message, {required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: FH.cream,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: FH.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: FH.amber),
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: const Icon(Icons.close, size: 16, color: FH.amber),
          ),
        ],
      ),
    );
  }
}

/// Add form — the server assigns a default icon; only bucket + name are sent.
class _AddCategorySheet extends StatefulWidget {
  final String bucket;
  const _AddCategorySheet({required this.bucket});

  @override
  State<_AddCategorySheet> createState() => _AddCategorySheetState();
}

class _AddCategorySheetState extends State<_AddCategorySheet> {
  final _name = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().api.addCategory({
        'bucket': widget.bucket,
        'name': _name.text.trim(),
      });
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not add category');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('CATEGORY NAME', style: FH.labelCaps),
        const SizedBox(height: 6),
        TextField(
          controller: _name,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Groceries'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          ErrorBanner(_error!),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _add,
          child: Text(_busy ? 'Adding…' : 'Add category'),
        ),
      ],
    );
  }
}

class _CategoryEditSheet extends StatefulWidget {
  final Category cat;
  final Settings settings;
  const _CategoryEditSheet({required this.cat, required this.settings});

  @override
  State<_CategoryEditSheet> createState() => _CategoryEditSheetState();
}

class _CategoryEditSheetState extends State<_CategoryEditSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.cat.name);
  late String _icon = widget.cat.icon;
  late String _bucket = widget.cat.bucket;
  late String? _owner = widget.cat.ownerTag;
  late String? _invest = widget.cat.investType;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().api.updateCategory(widget.cat.id, {
        'name': _name.text.trim(),
        'icon': _icon,
        'bucket': _bucket,
        'owner_tag': widget.settings.isHousehold ? _owner : null,
        'invest_type': _bucket == 'savings' ? _invest : null,
      });
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not save category');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(hintText: 'Category name'),
        ),
        const SizedBox(height: 20),
        Text('ICON', style: FH.labelCaps),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final ic in pickableIcons)
              GestureDetector(
                onTap: () => setState(() => _icon = ic),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _icon == ic ? FH.navy : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: _icon == ic ? FH.navy : FH.line),
                  ),
                  child: Icon(
                    iconFor(ic),
                    size: 20,
                    color: _icon == ic ? FH.mintStrong : FH.muted,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('BUCKET', style: FH.labelCaps),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final b in _buckets) ...[
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _bucket = b.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _bucket == b.id ? FH.lav : Colors.white,
                      borderRadius: BorderRadius.circular(FH.radiusField),
                      border: Border.all(
                        color: _bucket == b.id ? FH.navy : FH.line,
                      ),
                    ),
                    child: Text(
                      b.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _bucket == b.id ? FH.ink : FH.muted,
                      ),
                    ),
                  ),
                ),
              ),
              if (b.id != _buckets.last.id) const SizedBox(width: 8),
            ],
          ],
        ),
        if (widget.settings.isHousehold) ...[
          const SizedBox(height: 20),
          Text('OWNER', style: FH.labelCaps),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _choice('Unassigned', _owner == null,
                  () => setState(() => _owner = null)),
              _choice(widget.settings.ownerLabel('p1'), _owner == 'p1',
                  () => setState(() => _owner = 'p1')),
              _choice(widget.settings.ownerLabel('p2'), _owner == 'p2',
                  () => setState(() => _owner = 'p2')),
              _choice('Joint', _owner == 'joint',
                  () => setState(() => _owner = 'joint')),
            ],
          ),
        ],
        if (_bucket == 'savings') ...[
          const SizedBox(height: 20),
          Text('INVESTMENT TYPE', style: FH.labelCaps),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _choice('None', _invest == null,
                  () => setState(() => _invest = null)),
              for (final t in kInvestTypes)
                _choice(t, _invest == t, () => setState(() => _invest = t)),
            ],
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 14),
          ErrorBanner(_error!),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }

  Widget _choice(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? FH.chip : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? FH.navy : FH.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: active ? FH.chipInk : FH.muted,
          ),
        ),
      ),
    );
  }
}

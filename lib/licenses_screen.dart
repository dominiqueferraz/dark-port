import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_rules.dart';

class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late var _packages = _loadPackages();

  Future<List<MapEntry<String, List<LicenseEntry>>>> _loadPackages() async {
    final packages = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final name in entry.packages) {
        (packages[name] ??= []).add(entry);
      }
    }
    return packages.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
  }

  @override
  Widget build(BuildContext context) => _LicenseSheet(
    title: context.t('Open-source licenses'),
    child: FutureBuilder(
      future: _packages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() => _packages = _loadPackages()),
              child: Text(context.t('Retry')),
            ),
          );
        }
        final packages = snapshot.data;
        if (packages == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.separated(
          itemCount: packages.length,
          separatorBuilder: (_, _) => const SheetDivider(),
          itemBuilder: (context, index) {
            final package = packages[index];
            return ListTile(
              title: Text(
                package.key,
                style: draftingLettering(18, spacing: .3),
              ),
              trailing: Icon(
                Icons.chevron_right,
                color: context.sheet.controlInk,
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _LicenseSheet(
                    title: package.key,
                    child: _Notices(entries: package.value),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class _LicenseSheet extends StatelessWidget {
  const _LicenseSheet({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => DraftingScaffold(
    child: DraftingSheet(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConsoleHeader(
              title: title,
              backLabel: 'Back',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

class _Notices extends StatelessWidget {
  const _Notices({required this.entries});

  final List<LicenseEntry> entries;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SheetDivider(height: 28),
        itemBuilder: (_, index) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final paragraph in entries[index].paragraphs)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: paragraph.indent.clamp(0, 8) * 12.0,
                ),
                child: Text(
                  paragraph.text,
                  textAlign: paragraph.indent == LicenseParagraph.centeredIndent
                      ? TextAlign.center
                      : TextAlign.start,
                  style: TextStyle(
                    inherit: false,
                    fontSize: 17,
                    height: 1.45,
                    color: context.sheet.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

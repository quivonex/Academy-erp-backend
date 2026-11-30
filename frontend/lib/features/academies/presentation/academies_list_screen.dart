import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/status_pill.dart';
import '../data/academy.dart';
import '../data/academy_repository.dart';

class _AcademyPalette {
static const navy = Color(0xFF173D36);
static const teal = Color(0xFF009E87);
static const darkTeal = Color(0xFF007D69);
static const aqua = Color(0xFF25C4A4);
static const mint = Color(0xFFDDF8EB);
static const background = Color(0xFFF0FAF5);
static const border = Color(0xFFD6EBE1);
static const muted = Color(0xFF58786F);
static const softWhite = Color(0xFFFBFFFD);
}

class AcademiesListScreen extends ConsumerWidget {
const AcademiesListScreen({super.key});

@override
Widget build(BuildContext context, WidgetRef ref) {
final academiesAsync = ref.watch(academiesListProvider);

return ColoredBox(
color: _AcademyPalette.background,
child: academiesAsync.when(
data: (academies) => ListView(
padding: const EdgeInsets.fromLTRB(8, 12, 8, 28),
children: [
Center(
child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 1180),
child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
_AcademiesHero(onRegister: () => _showRegisterDialog(context, ref)),
const SizedBox(height: 18),
_AcademiesOverview(academies: academies),
const SizedBox(height: 22),
Row(children: [
const Icon(Icons.apartment_rounded, size: 21, color: _AcademyPalette.teal),
const SizedBox(width: 9),
const Expanded(child: Text('Academy Directory', style: TextStyle(
fontSize: 18, fontWeight: FontWeight.w800, color: _AcademyPalette.navy,
))),
Container(
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
decoration: BoxDecoration(color: _AcademyPalette.mint, borderRadius: BorderRadius.circular(30)),
child: Text('${academies.length} branches', style: const TextStyle(
color: _AcademyPalette.darkTeal, fontWeight: FontWeight.w700, fontSize: 12,
)),
),
]),
const SizedBox(height: 12),
_AcademiesTable(academies: academies),
]),
),
),
],
),
loading: () => const Center(child: CircularProgressIndicator(color: _AcademyPalette.teal)),
error: (error, _) => Center(
child: Padding(
padding: const EdgeInsets.all(24),
child: Column(mainAxisSize: MainAxisSize.min, children: [
const Icon(Icons.cloud_off_rounded, size: 42, color: _AcademyPalette.teal),
const SizedBox(height: 12),
const Text('Could not load academies', style: TextStyle(
color: _AcademyPalette.navy, fontWeight: FontWeight.w800, fontSize: 16,
)),
const SizedBox(height: 6),
Text('$error', textAlign: TextAlign.center, style: const TextStyle(color: _AcademyPalette.muted)),
const SizedBox(height: 14),
OutlinedButton.icon(
onPressed: () => ref.invalidate(academiesListProvider),
icon: const Icon(Icons.refresh_rounded, size: 18),
label: const Text('Retry'),
),
]),
),
),
),
);
}

void _showRegisterDialog(BuildContext context, WidgetRef ref) {
showDialog(context: context, builder: (context) => const _RegisterAcademyDialog());
}
}

class _AcademiesHero extends StatelessWidget {
const _AcademiesHero({required this.onRegister});
final VoidCallback onRegister;

@override
Widget build(BuildContext context) => Container(
clipBehavior: Clip.antiAlias,
decoration: BoxDecoration(
gradient: const LinearGradient(
begin: Alignment.topLeft, end: Alignment.bottomRight,
colors: [_AcademyPalette.darkTeal, _AcademyPalette.teal, _AcademyPalette.aqua],
),
borderRadius: BorderRadius.circular(22),
boxShadow: [BoxShadow(color: _AcademyPalette.teal.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 7))],
),
child: Stack(children: [
Positioned(right: -45, top: -75, child: Container(width: 190, height: 190,
decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.07)))),
Padding(
padding: const EdgeInsets.all(20),
child: LayoutBuilder(builder: (context, constraints) {
final compact = constraints.maxWidth < 570;
final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
const Row(mainAxisSize: MainAxisSize.min, children: [
Icon(Icons.school_outlined, color: Colors.white, size: 18),
SizedBox(width: 8),
Flexible(child: Text('ACADEMY MANAGEMENT', style: TextStyle(
color: Color(0xFFE2FAF8), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w800,
))),
]),
const SizedBox(height: 12),
Text('Academy Branches', style: TextStyle(
fontSize: compact ? 22 : 28, fontWeight: FontWeight.w800, color: Colors.white,
)),
const SizedBox(height: 5),
const Text('Manage your academy branches in one place.', style: TextStyle(
color: Color(0xFFE8FFF4), fontSize: 14, height: 1.4,
)),
]);
final addButton = FilledButton.icon(
onPressed: onRegister,
icon: const Icon(Icons.add_rounded, size: 19),
label: const Text('Register New Branch'),
style: FilledButton.styleFrom(
backgroundColor: Colors.white, foregroundColor: _AcademyPalette.darkTeal,
padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
),
);
return compact
? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
heading, const SizedBox(height: 16), addButton,
])
    : Row(children: [Expanded(child: heading), const SizedBox(width: 16), addButton]);
}),
),
]),
);
}

class _AcademiesOverview extends StatelessWidget {
const _AcademiesOverview({required this.academies});
final List<Academy> academies;

@override
Widget build(BuildContext context) {
int count(String status) => academies.where((a) => a.status.toLowerCase() == status).length;

return LayoutBuilder(builder: (context, constraints) {
final width = constraints.maxWidth;
final columns = width >= 960 ? 4 : 2;
const gap = 12.0;
final cardWidth = (width - gap * (columns - 1)) / columns;

return Wrap(spacing: gap, runSpacing: gap, children: [
SizedBox(width: cardWidth, child: _AcademyStatCard(
label: 'Total Branches', value: '${academies.length}', caption: 'Registered academies',
icon: Icons.apartment_rounded, accent: _AcademyPalette.teal, tint: _AcademyPalette.mint,
)),
SizedBox(width: cardWidth, child: _AcademyStatCard(
label: 'Active', value: '${count('active')}', caption: 'Currently active',
icon: Icons.verified_outlined, accent: const Color(0xFF059669), tint: const Color(0xFFDCFCE7),
)),
SizedBox(width: cardWidth, child: _AcademyStatCard(
label: 'Onboarding', value: '${count('onboarding')}', caption: 'Setup in progress',
icon: Icons.pending_actions_outlined, accent: const Color(0xFF9333EA), tint: const Color(0xFFF3E8FF),
)),
SizedBox(width: cardWidth, child: _AcademyStatCard(
label: 'Suspended', value: '${count('suspended')}', caption: 'Needs attention',
icon: Icons.pause_circle_outline_rounded, accent: const Color(0xFFD97706), tint: const Color(0xFFFFF3DF),
)),
]);
});
}
}

class _AcademyStatCard extends StatelessWidget {
const _AcademyStatCard({
required this.label, required this.value, required this.caption,
required this.icon, required this.accent, required this.tint,
});
final String label, value, caption;
final IconData icon;
final Color accent, tint;

@override
Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
final compact = constraints.maxWidth < 165;
return Container(
constraints: const BoxConstraints(minHeight: 158),
clipBehavior: Clip.antiAlias,
decoration: BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topLeft, end: Alignment.bottomRight,
colors: [Colors.white, Color.lerp(Colors.white, tint, 0.27)!],
),
borderRadius: BorderRadius.circular(18),
border: Border.all(color: _AcademyPalette.border),
boxShadow: [BoxShadow(color: _AcademyPalette.darkTeal.withValues(alpha: 0.06),
blurRadius: 16, offset: const Offset(0, 5))],
),
child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
Padding(
padding: EdgeInsets.fromLTRB(compact ? 10 : 14, 12, compact ? 10 : 14, 9),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Row(children: [
Expanded(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
style: TextStyle(fontSize: compact ? 27 : 28, height: 1.1, fontWeight: FontWeight.w800, color: accent))),
const SizedBox(width: 5),
Container(width: compact ? 35 : 40, height: compact ? 35 : 40,
alignment: Alignment.center,
decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
child: Icon(icon, color: accent, size: compact ? 20 : 23)),
]),
const SizedBox(height: 7),
Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
style: TextStyle(color: _AcademyPalette.navy, fontSize: compact ? 13 : 15,
height: 1.2, fontWeight: FontWeight.w800)),
const SizedBox(height: 9),
Container(
width: double.infinity,
padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
decoration: BoxDecoration(color: tint.withValues(alpha: 0.62), borderRadius: BorderRadius.circular(10)),
child: Row(children: [
Container(width: 6, height: 6,
decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
const SizedBox(width: 6),
Expanded(child: Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis,
style: TextStyle(color: _AcademyPalette.navy, fontSize: compact ? 11 : 12,
height: 1.2, fontWeight: FontWeight.w600))),
]),
),
]),
),
Container(height: 4, color: accent.withValues(alpha: 0.75)),
]),
);
});
}

class _AcademiesTable extends StatelessWidget {
const _AcademiesTable({required this.academies});
final List<Academy> academies;

@override
Widget build(BuildContext context) {
if (academies.isEmpty) {
return Container(
padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 38),
decoration: _directoryDecoration(),
child: const Column(children: [
Icon(Icons.apartment_outlined, size: 44, color: _AcademyPalette.teal),
SizedBox(height: 12),
Text('No academies registered yet.', textAlign: TextAlign.center,
style: TextStyle(color: _AcademyPalette.navy, fontSize: 15, fontWeight: FontWeight.w700)),
SizedBox(height: 5),
Text('Register a new branch to see it here.', textAlign: TextAlign.center,
style: TextStyle(color: _AcademyPalette.muted, fontSize: 12)),
]),
);
}

return LayoutBuilder(builder: (context, constraints) {
if (constraints.maxWidth < 680) {
return Column(children: [
for (final academy in academies) ...[
_AcademyDirectoryTile(academy: academy),
const SizedBox(height: 10),
],
]);
}
return Container(
decoration: _directoryDecoration(),
clipBehavior: Clip.antiAlias,
child: SingleChildScrollView(
scrollDirection: Axis.horizontal,
child: ConstrainedBox(
constraints: BoxConstraints(minWidth: constraints.maxWidth),
child: DataTable(
headingRowColor: WidgetStateProperty.all(const Color(0xFFEAF8F6)),
headingTextStyle: const TextStyle(
color: _AcademyPalette.darkTeal, fontWeight: FontWeight.w800, fontSize: 12,
),
dataTextStyle: const TextStyle(color: _AcademyPalette.navy, fontSize: 13),
dividerThickness: 0.6,
horizontalMargin: 20,
columnSpacing: 34,
columns: const [
DataColumn(label: Text('ACADEMY')),
DataColumn(label: Text('CODE')),
DataColumn(label: Text('CITY')),
DataColumn(label: Text('STATUS')),
],
rows: [
for (final academy in academies)
DataRow(cells: [
DataCell(Text(academy.name, style: const TextStyle(fontWeight: FontWeight.w700))),
DataCell(Text(academy.code)),
DataCell(Text(academy.city ?? '—')),
DataCell(_statusPillFor(academy.status)),
]),
],
),
),
),
);
});
}
}

BoxDecoration _directoryDecoration() => BoxDecoration(
color: Colors.white, borderRadius: BorderRadius.circular(18),
border: Border.all(color: _AcademyPalette.border),
boxShadow: [BoxShadow(color: _AcademyPalette.darkTeal.withValues(alpha: 0.05),
blurRadius: 16, offset: const Offset(0, 5))],
);

Widget _statusPillFor(String status) {
final tone = switch (status.toLowerCase()) {
'active' => PillTone.success,
'onboarding' => PillTone.info,
'suspended' => PillTone.danger,
_ => PillTone.neutral,
};
return StatusPill(label: status.toUpperCase(), tone: tone, compact: true);
}

class _AcademyDirectoryTile extends StatelessWidget {
const _AcademyDirectoryTile({required this.academy});
final Academy academy;

@override
Widget build(BuildContext context) => Container(
padding: const EdgeInsets.all(14),
decoration: _directoryDecoration().copyWith(
gradient: const LinearGradient(
begin: Alignment.topLeft,
end: Alignment.bottomRight,
colors: [Colors.white, _AcademyPalette.softWhite],
),
),
child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
Container(width: 42, height: 42, alignment: Alignment.center,
decoration: BoxDecoration(color: _AcademyPalette.mint, borderRadius: BorderRadius.circular(12)),
child: const Icon(Icons.school_outlined, color: _AcademyPalette.teal, size: 22)),
const SizedBox(width: 11),
Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Text(academy.name, style: const TextStyle(
color: _AcademyPalette.navy, fontWeight: FontWeight.w800, fontSize: 15,
)),
const SizedBox(height: 6),
Text(academy.code, style: const TextStyle(
color: _AcademyPalette.darkTeal, fontWeight: FontWeight.w700, fontSize: 13,
)),
const SizedBox(height: 4),
Row(children: [
const Icon(Icons.location_on_outlined, size: 14, color: _AcademyPalette.muted),
const SizedBox(width: 4),
Expanded(child: Text(academy.city ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis,
style: const TextStyle(color: _AcademyPalette.muted, fontSize: 12))),
]),
const SizedBox(height: 9),
_statusPillFor(academy.status),
])),
]),
);
}

class _RegisterAcademyDialog extends ConsumerStatefulWidget {
const _RegisterAcademyDialog();

@override
ConsumerState<_RegisterAcademyDialog> createState() => _RegisterAcademyDialogState();
}

class _RegisterAcademyDialogState extends ConsumerState<_RegisterAcademyDialog> {
final _formKey = GlobalKey<FormState>();
final _nameController = TextEditingController();
final _codeController = TextEditingController();
final _cityController = TextEditingController();
bool _isSubmitting = false;
String? _error;

@override
void dispose() {
_nameController.dispose();
_codeController.dispose();
_cityController.dispose();
super.dispose();
}

@override
Widget build(BuildContext context) {
return PopScope(
canPop: !_isSubmitting,
child: Dialog(
backgroundColor: Colors.white,
insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
clipBehavior: Clip.antiAlias,
child: ConstrainedBox(
constraints: BoxConstraints(maxWidth: 480, maxHeight: MediaQuery.sizeOf(context).height * 0.88),
child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
Container(
padding: const EdgeInsets.fromLTRB(20, 19, 12, 19),
decoration: const BoxDecoration(gradient: LinearGradient(
begin: Alignment.topLeft, end: Alignment.bottomRight,
colors: [_AcademyPalette.darkTeal, _AcademyPalette.teal, _AcademyPalette.aqua],
)),
child: Row(children: [
Container(width: 43, height: 43,
decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16),
borderRadius: BorderRadius.circular(12)),
child: const Icon(Icons.add_business_rounded, color: Colors.white, size: 22)),
const SizedBox(width: 11),
const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Text('Register Academy Branch', style: TextStyle(
fontWeight: FontWeight.w800, color: Colors.white, fontSize: 19,
)),
SizedBox(height: 3),
Text('Enter the new branch details', style: TextStyle(
color: Color(0xFFE8FFF4), fontSize: 12,
)),
])),
IconButton(
onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
icon: const Icon(Icons.close_rounded, color: Colors.white),
tooltip: 'Close',
),
]),
),
Flexible(child: SingleChildScrollView(
padding: const EdgeInsets.all(20),
child: Form(
key: _formKey,
child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
const Text('Academy name *', style: TextStyle(
color: _AcademyPalette.navy, fontWeight: FontWeight.w700, fontSize: 13,
)),
const SizedBox(height: 7),
TextFormField(
controller: _nameController,
style: const TextStyle(fontSize: 14, color: _AcademyPalette.navy),
enabled: !_isSubmitting,
decoration: _fieldDecoration('Enter academy name', Icons.school_outlined),
validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
),
const SizedBox(height: 15),
const Text('Branch code *', style: TextStyle(
color: _AcademyPalette.navy, fontWeight: FontWeight.w700, fontSize: 13,
)),
const SizedBox(height: 7),
TextFormField(
controller: _codeController,
style: const TextStyle(fontSize: 14, color: _AcademyPalette.navy),
enabled: !_isSubmitting,
decoration: _fieldDecoration('e.g. KOTA-02', Icons.tag_rounded),
validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
),
const SizedBox(height: 15),
const Text('City', style: TextStyle(
color: _AcademyPalette.navy, fontWeight: FontWeight.w700, fontSize: 13,
)),
const SizedBox(height: 7),
TextFormField(
controller: _cityController,
style: const TextStyle(fontSize: 14, color: _AcademyPalette.navy),
enabled: !_isSubmitting,
decoration: _fieldDecoration('Enter city (optional)', Icons.location_city_outlined),
),
if (_error != null) ...[
const SizedBox(height: 13),
Text(_error!, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
],
]),
),
)),
Container(
padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
decoration: const BoxDecoration(border: Border(top: BorderSide(color: _AcademyPalette.border))),
child: Row(children: [
Expanded(child: OutlinedButton(
onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
style: OutlinedButton.styleFrom(
foregroundColor: _AcademyPalette.darkTeal,
padding: const EdgeInsets.symmetric(vertical: 13),
side: const BorderSide(color: _AcademyPalette.border),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
),
child: const Text('Cancel', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
)),
const SizedBox(width: 10),
Expanded(child: FilledButton(
onPressed: _isSubmitting ? null : _submit,
style: FilledButton.styleFrom(
backgroundColor: _AcademyPalette.teal,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(vertical: 13),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
),
child: _isSubmitting
? const SizedBox(width: 18, height: 18,
child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
    : const Text('Register', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
)),
]),
),
]),
),
),
);
}

InputDecoration _fieldDecoration(String hint, IconData icon) => InputDecoration(
hintText: hint, hintStyle: const TextStyle(fontSize: 13, color: _AcademyPalette.muted),
prefixIcon: Icon(icon, color: _AcademyPalette.teal, size: 19),
filled: true, fillColor: _AcademyPalette.softWhite,
contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
borderSide: const BorderSide(color: _AcademyPalette.border)),
focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
borderSide: const BorderSide(color: _AcademyPalette.teal, width: 1.5)),
errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
borderSide: const BorderSide(color: Color(0xFFDC2626))),
focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5)),
);

Future<void> _submit() async {
if (!_formKey.currentState!.validate()) return;
setState(() { _isSubmitting = true; _error = null; });
try {
await ref.read(academyRepositoryProvider).create(AcademyCreateRequest(
name: _nameController.text.trim(), code: _codeController.text.trim(),
city: _cityController.text.trim().isEmpty ? null : _cityController.text.trim(),
));
ref.invalidate(academiesListProvider);
if (mounted) Navigator.of(context).pop();
} on ApiException catch (e) {
if (mounted) setState(() => _error = e.message);
} finally {
if (mounted) setState(() => _isSubmitting = false);
}
}
}

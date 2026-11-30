import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/open_external_link.dart';
import '../../student_portal/presentation/widgets/student_ui.dart';
import '../data/certificate_repository.dart';

class _CertificateStyle {
static const primary = Color(0xFF009E87);
static const dark = Color(0xFF007D69);
static const aqua = Color(0xFF25C4A4);
static const mint = Color(0xFFDDF8EB);
static const background = Color(0xFFF5FCF8);
static const navy = Color(0xFF173D36);
static const muted = Color(0xFF58756E);
static const border = Color(0xFFD6ECE2);

static BoxDecoration card({double radius = 18}) => BoxDecoration(
gradient: const LinearGradient(
begin: Alignment.topLeft,
end: Alignment.bottomRight,
colors: [Colors.white, Color(0xFFF8FDFB)],
),
borderRadius: BorderRadius.circular(radius),
border: Border.all(color: border),
boxShadow: [BoxShadow(color: dark.withValues(alpha: .055), blurRadius: 17, offset: const Offset(0, 5))],
);
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _prettyDate(String raw) {
final date = DateTime.tryParse(raw.trim())?.toLocal();
if (date == null) return raw;
return '${date.day} ${_months[date.month - 1]} ${date.year}';
}

class StudentCertificatesScreen extends ConsumerStatefulWidget {
const StudentCertificatesScreen({super.key});

@override
ConsumerState<StudentCertificatesScreen> createState() => _StudentCertificatesScreenState();
}

class _StudentCertificatesScreenState extends ConsumerState<StudentCertificatesScreen> {
List<Certificate>? _certificates;
bool _loading = true;
String? _error;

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
final result = await ref.read(certificateRepositoryProvider).studentCertificates();
if (!mounted) return;
setState(() {
_certificates = result;
_loading = false;
});
} catch (e) {
if (!mounted) return;
setState(() {
_error = e is ApiException ? e.message : e.toString();
_loading = false;
});
}
}

Future<void> _download(Certificate cert) async {
try {
final url = await ref.read(certificateRepositoryProvider).certificateDownloadUrl(cert.uuid);
if (!mounted || url.isEmpty) return;
openExternalLink(context, url);
} catch (e) {
if (!mounted) return;
ScaffoldMessenger.of(context).showSnackBar(SnackBar(
content: Text(e is ApiException ? e.message : 'Could not download certificate.'),
));
}
}

@override
Widget build(BuildContext context) {
final colors = context.colors;
final certificates = _certificates;
final total = certificates?.length ?? 0;
final valid = certificates?.where((c) => !c.isRevoked).length ?? 0;

return RefreshIndicator(
color: _CertificateStyle.primary,
onRefresh: _load,
child: StudentPageFrame(
child: ListView(
physics: const AlwaysScrollableScrollPhysics(),
padding: const EdgeInsets.fromLTRB(kStudentPagePadding, 12, kStudentPagePadding, 30),
children: [
Container(
padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
decoration: BoxDecoration(
gradient: const LinearGradient(
begin: Alignment.topLeft,
end: Alignment.bottomRight,
colors: [_CertificateStyle.dark, _CertificateStyle.primary, _CertificateStyle.aqua],
),
borderRadius: BorderRadius.circular(20),
boxShadow: [BoxShadow(color: _CertificateStyle.primary.withValues(alpha: .13), blurRadius: 18, offset: const Offset(0, 7))],
),
child: Stack(
children: [
Positioned(right: -8, top: -13, child: Icon(Icons.workspace_premium_rounded, size: 105, color: Colors.white.withValues(alpha: .10))),
Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Container(
padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
decoration: BoxDecoration(color: Colors.white.withValues(alpha: .17), borderRadius: BorderRadius.circular(30)),
child: const Row(mainAxisSize: MainAxisSize.min, children: [
Icon(Icons.emoji_events_outlined, color: Colors.white, size: 15),
SizedBox(width: 6),
Text('ACHIEVEMENTS', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
]),
),
const SizedBox(height: 12),
const Text('My Certificates', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 23)),
const SizedBox(height: 5),
const Text('View and download your course completion certificates.', style: TextStyle(color: Color(0xFFE6FFF5), fontSize: 14, height: 1.45)),
],
),
],
),
),
const SizedBox(height: 14),
LayoutBuilder(builder: (context, constraints) {
const gap = 12.0;
final width = (constraints.maxWidth - gap) / 2;
return Row(children: [
SizedBox(width: width, child: _CertificateMetric(label: 'Total Earned', value: certificates == null ? '—' : '$total', icon: Icons.workspace_premium_outlined, accent: _CertificateStyle.primary, tint: _CertificateStyle.mint)),
const SizedBox(width: gap),
SizedBox(width: width, child: _CertificateMetric(label: 'Valid Certificates', value: certificates == null ? '—' : '$valid', icon: Icons.verified_outlined, accent: const Color(0xFF15803D), tint: const Color(0xFFDCFCE7))),
]);
}),
const SizedBox(height: 18),
Row(children: [
Container(width: 36, height: 36, decoration: BoxDecoration(color: _CertificateStyle.mint, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.collections_bookmark_outlined, color: _CertificateStyle.primary, size: 20)),
const SizedBox(width: 9),
Expanded(child: const Text('Certificates', style: TextStyle(color: _CertificateStyle.navy, fontWeight: FontWeight.w800, fontSize: 18))),
if (certificates != null && certificates.isNotEmpty)
Container(
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
decoration: BoxDecoration(color: _CertificateStyle.mint, borderRadius: BorderRadius.circular(30)),
child: Text('$total earned', style: const TextStyle(color: _CertificateStyle.dark, fontSize: 12, fontWeight: FontWeight.w700)),
),
]),
const SizedBox(height: 12),
if (_loading)
const StudentLoading()
else if (_certificates == null && _error != null)
StudentStateMessage(
icon: Icons.wifi_off_rounded,
title: 'Could not load certificates',
message: _error!,
actionLabel: 'Try again',
onAction: _load,
isError: true,
)
else if (_certificates!.isEmpty)
const StudentStateMessage(
icon: Icons.workspace_premium_outlined,
title: 'No certificates yet',
message: 'Complete your courses and clear pending fees to earn certificates.',
)
else
LayoutBuilder(builder: (context, constraints) {
const gap = 12.0;
final columns = constraints.maxWidth >= 820 ? 2 : 1;
final cardWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
return Wrap(
spacing: gap,
runSpacing: gap,
children: [
for (final cert in _certificates!)
SizedBox(width: cardWidth, child: _CertificateCard(
certificate: cert,
onDownload: cert.fileAvailable ? () => _download(cert) : null,
)),
],
);
}),
],
),
),
);
}
}

class _CertificateMetric extends StatelessWidget {
const _CertificateMetric({required this.label, required this.value, required this.icon, required this.accent, required this.tint});

final String label;
final String value;
final IconData icon;
final Color accent;
final Color tint;

@override
Widget build(BuildContext context) => Container(
constraints: const BoxConstraints(minHeight: 116),
decoration: _CertificateStyle.card(radius: 17),
clipBehavior: Clip.antiAlias,
child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
Padding(
padding: const EdgeInsets.fromLTRB(12, 13, 12, 11),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Row(children: [
Expanded(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
style: TextStyle(color: accent, fontSize: 28, fontWeight: FontWeight.w800))),
const SizedBox(width: 5),
Container(width: 37, height: 37, alignment: Alignment.center,
decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
child: Icon(icon, color: accent, size: 21)),
]),
const SizedBox(height: 8),
Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
style: const TextStyle(color: _CertificateStyle.navy, fontSize: 13, fontWeight: FontWeight.w700)),
]),
),
Container(height: 4, decoration: BoxDecoration(
gradient: LinearGradient(colors: [accent.withValues(alpha: .35), accent.withValues(alpha: .75)]))),
]),
);
}

class _CertificateCard extends StatelessWidget {
const _CertificateCard({required this.certificate, this.onDownload});

final Certificate certificate;
final VoidCallback? onDownload;

@override
Widget build(BuildContext context) {
final colors = context.colors;
final revoked = certificate.isRevoked;
final accent = revoked ? colors.danger : _CertificateStyle.primary;

return Container(
clipBehavior: Clip.antiAlias,
decoration: _CertificateStyle.card(radius: 19),
child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
Padding(
padding: const EdgeInsets.all(16),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
Container(
height: 50, width: 50, alignment: Alignment.center,
decoration: BoxDecoration(
color: revoked ? colors.dangerBg : _CertificateStyle.mint,
borderRadius: BorderRadius.circular(14)),
child: Icon(revoked ? Icons.cancel_outlined : Icons.workspace_premium_rounded,
color: accent, size: 26)),
const SizedBox(width: 12),
Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Text(certificate.courseName, maxLines: 3, overflow: TextOverflow.ellipsis,
style: const TextStyle(color: _CertificateStyle.navy, fontSize: 15, fontWeight: FontWeight.w800, height: 1.3)),
const SizedBox(height: 6),
SelectableText(certificate.certificateNumber,
style: const TextStyle(color: _CertificateStyle.muted, fontSize: 12.5, height: 1.4)),
])),
]),
const SizedBox(height: 16),
Wrap(spacing: 8, runSpacing: 8, children: [
_CertificateChip(icon: Icons.calendar_today_outlined,
label: 'Issued ${_prettyDate(certificate.issuedAt)}',
background: _CertificateStyle.background, foreground: _CertificateStyle.dark),
_CertificateChip(icon: revoked ? Icons.block_rounded : Icons.verified_rounded,
label: revoked ? 'Revoked' : 'Valid',
background: revoked ? colors.dangerBg : colors.successBg,
foreground: revoked ? colors.danger : colors.success),
]),
if (onDownload != null) ...[
const SizedBox(height: 16),
Center(child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 310),
child: SizedBox(width: double.infinity, height: 48,
child: DecoratedBox(
decoration: BoxDecoration(
gradient: const LinearGradient(colors: [_CertificateStyle.dark, _CertificateStyle.primary, _CertificateStyle.aqua]),
borderRadius: BorderRadius.circular(12)),
child: Material(color: Colors.transparent,
child: InkWell(
borderRadius: BorderRadius.circular(12),
onTap: onDownload,
child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
Icon(Icons.download_rounded, color: Colors.white, size: 20),
SizedBox(width: 8),
Flexible(child: Text('Download Certificate', maxLines: 1,
overflow: TextOverflow.ellipsis,
style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14))),
]),
),
),
),
),
)),
],
]),
),
Container(height: 4, color: accent.withValues(alpha: .7)),
]),
);
}
}

class _CertificateChip extends StatelessWidget {
const _CertificateChip({required this.icon, required this.label, required this.background, required this.foreground});
final IconData icon;
final String label;
final Color background;
final Color foreground;

@override
Widget build(BuildContext context) => Container(
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(30)),
child: Row(mainAxisSize: MainAxisSize.min, children: [
Icon(icon, color: foreground, size: 15),
const SizedBox(width: 5),
Flexible(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w700))),
]),
);
}
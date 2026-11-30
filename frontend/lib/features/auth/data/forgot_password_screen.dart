import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../student_portal/presentation/widgets/student_ui.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
const ForgotPasswordScreen({super.key});

@override
ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
final _formKey = GlobalKey<FormState>();
final _emailController = TextEditingController();
bool _isSubmitting = false;
String? _errorMessage;

@override
void dispose() {
_emailController.dispose();
super.dispose();
}

Future<void> _submit() async {
if (!_formKey.currentState!.validate()) return;

setState(() {
_isSubmitting = true;
_errorMessage = null;
});

try {
final authService = AuthService(ref.read(dioProvider));
await authService.requestPasswordReset(_emailController.text.trim());
if (!mounted) return;

context.go(
Uri(
path: '/reset-password',
queryParameters: {'email': _emailController.text.trim().toLowerCase()},
).toString(),
);
} on ApiException catch (error) {
if (mounted) setState(() => _errorMessage = error.message);
} catch (_) {
if (mounted) {
setState(() => _errorMessage = 'Could not send the reset OTP. Please try again.');
}
} finally {
if (mounted) setState(() => _isSubmitting = false);
}
}

@override
Widget build(BuildContext context) {
final colors = context.colors;
final textTheme = Theme.of(context).textTheme;
final compact = MediaQuery.sizeOf(context).width < 520;

return Scaffold(
backgroundColor: const Color(0xFFF5FCF8),
appBar: AppBar(
backgroundColor: const Color(0xFFF5FCF8),
surfaceTintColor: Colors.transparent,
elevation: 0,
scrolledUnderElevation: 0,
leading: IconButton(
tooltip: 'Back to sign in',
onPressed: () => context.go('/login'),
icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF007D69)),
),
),
body: DecoratedBox(
decoration: const BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [Color(0xFFDDF8EB), Color(0xFFF5FCF8), Color(0xFFF5FCF8)],
stops: [0, 0.42, 1],
),
),
child: SafeArea(
top: false,
child: Center(
child: SingleChildScrollView(
padding: EdgeInsets.fromLTRB(compact ? 16 : 24, 12, compact ? 16 : 24, 28),
child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 470),
child: Form(
key: _formKey,
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
const Center(child: BrandBadge()),
const SizedBox(height: 18),
Container(
padding: EdgeInsets.all(compact ? 18 : 24),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(22),
border: Border.all(color: const Color(0xFFDCEDE4)),
boxShadow: [
BoxShadow(
color: const Color(0xFF007D69).withValues(alpha: 0.05),
blurRadius: 22,
offset: const Offset(0, 8),
),
],
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Center(
child: Container(
width: 58,
height: 58,
decoration: BoxDecoration(
color: const Color(0xFFDDF8EB),
borderRadius: BorderRadius.circular(17),
border: Border.all(color: const Color(0xFFC7EBD9)),
),
child: const Icon(Icons.lock_reset_rounded, size: 30, color: Color(0xFF009E87)),
),
),
const SizedBox(height: 14),
Text(
'Forgot password?',
textAlign: TextAlign.center,
style: textTheme.headlineSmall?.copyWith(
fontWeight: FontWeight.w800,
color: const Color(0xFF173D36),
letterSpacing: -0.4,
),
),
const SizedBox(height: 7),
Text(
'Enter your registered email address. We will send a six-digit reset OTP.',
textAlign: TextAlign.center,
style: textTheme.bodyMedium?.copyWith(color: colors.textMuted, height: 1.5),
),
const SizedBox(height: 23),
Text(
'Registered email address',
style: textTheme.labelLarge?.copyWith(
color: const Color(0xFF173D36),
fontWeight: FontWeight.w700,
),
),
const SizedBox(height: 8),
TextFormField(
controller: _emailController,
keyboardType: TextInputType.emailAddress,
textInputAction: TextInputAction.done,
autofillHints: const [AutofillHints.email],
onFieldSubmitted: (_) => _submit(),
decoration: premiumFieldDecoration(
context,
hint: 'Enter your email address',
icon: Icons.mail_outline_rounded,
),
validator: (value) {
final email = value?.trim() ?? '';
if (email.isEmpty) return 'Email is required';
if (!email.contains('@')) return 'Enter a valid email address';
return null;
},
),
const SizedBox(height: 11),
Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF009E87)),
const SizedBox(width: 7),
Expanded(
child: Text(
'Use the email linked to your THE ROLEX ACADEMY account.',
style: textTheme.bodySmall?.copyWith(color: colors.textMuted, height: 1.4),
),
),
],
),
if (_errorMessage != null) ...[
const SizedBox(height: 14),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: colors.dangerBg,
borderRadius: BorderRadius.circular(12),
border: Border.all(color: colors.danger.withValues(alpha: 0.18)),
),
child: Row(
children: [
Icon(Icons.error_outline_rounded, size: 18, color: colors.danger),
const SizedBox(width: 8),
Expanded(child: Text(_errorMessage!, style: textTheme.bodySmall?.copyWith(color: colors.danger))),
],
),
),
],
const SizedBox(height: 20),
SizedBox(
height: 50,
child: DecoratedBox(
decoration: BoxDecoration(
gradient: const LinearGradient(colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)]),
borderRadius: BorderRadius.circular(13),
),
child: FilledButton(
style: FilledButton.styleFrom(
backgroundColor: Colors.transparent,
shadowColor: Colors.transparent,
foregroundColor: Colors.white,
disabledBackgroundColor: Colors.transparent,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
textStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
),
onPressed: _isSubmitting ? null : _submit,
child: _isSubmitting
? const SizedBox(
width: 20,
height: 20,
child: CircularProgressIndicator(strokeWidth: 2.3, color: Colors.white),
)
    : const Row(
mainAxisAlignment: MainAxisAlignment.center,
mainAxisSize: MainAxisSize.min,
children: [
Icon(Icons.send_rounded, size: 18),
SizedBox(width: 9),
Flexible(child: Text('Send reset OTP', overflow: TextOverflow.ellipsis)),
SizedBox(width: 7),
Icon(Icons.arrow_forward_rounded, size: 17),
],
),
),
),
),
],
),
),
const SizedBox(height: 15),
Center(
child: Text(
'Secure password recovery',
style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
),
),
],
),
),
),
),
),
),
),
);
}
}
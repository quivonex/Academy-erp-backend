import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../student_portal/presentation/widgets/student_ui.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
const ResetPasswordScreen({
super.key,
required this.email,
});

final String email;

@override
ConsumerState<ResetPasswordScreen> createState() =>
_ResetPasswordScreenState();
}

class _ResetPasswordScreenState
extends ConsumerState<ResetPasswordScreen> {
final _formKey = GlobalKey<FormState>();
final _otpController = TextEditingController();
final _newPasswordController = TextEditingController();
final _confirmPasswordController = TextEditingController();

bool _obscureNewPassword = true;
bool _obscureConfirmPassword = true;
bool _isSubmitting = false;
String? _errorMessage;

@override
void dispose() {
_otpController.dispose();
_newPasswordController.dispose();
_confirmPasswordController.dispose();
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

await authService.confirmPasswordReset(
email: widget.email,
otp: _otpController.text.trim(),
newPassword: _newPasswordController.text,
);

if (!mounted) return;

await showDialog<void>(
context: context,
builder: (dialogContext) => AlertDialog(
icon: Icon(
Icons.check_circle_outline_rounded,
color: context.colors.success,
size: 38,
),
title: const Text('Password reset successful'),
content: const Text(
'Your password has been updated. Please sign in using your new password.',
),
actions: [
FilledButton(
onPressed: () => Navigator.pop(dialogContext),
child: const Text('Sign in'),
),
],
),
);

if (mounted) {
context.go('/login');
}
} on ApiException catch (error) {
if (mounted) {
setState(() => _errorMessage = error.message);
}
} catch (_) {
if (mounted) {
setState(
() => _errorMessage =
'Could not reset the password. Check the OTP and try again.',
);
}
} finally {
if (mounted) {
setState(() => _isSubmitting = false);
}
}
}

@override
Widget build(BuildContext context) {
final colors = context.colors;
final textTheme = Theme.of(context).textTheme;

InputDecoration fieldDecoration(String hint, IconData icon, {Widget? suffix}) =>
premiumFieldDecoration(context, hint: hint, icon: icon, suffix: suffix).copyWith(
filled: true,
fillColor: const Color(0xFFFAFDFB),
contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFDCEDE4))),
enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFDCEDE4))),
focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFF009E87), width: 1.6)),
);

return Scaffold(
backgroundColor: const Color(0xFFF5FCF8),
appBar: AppBar(
backgroundColor: const Color(0xFFF5FCF8),
surfaceTintColor: Colors.transparent,
elevation: 0,
scrolledUnderElevation: 0,
leading: IconButton(
tooltip: 'Back',
onPressed: () => context.go('/forgot-password'),
icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF007D69)),
),
),
body: SafeArea(
top: false,
child: Center(
child: SingleChildScrollView(
padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 470),
child: Form(
key: _formKey,
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
const Center(child: BrandBadge()),
const SizedBox(height: 16),
Text('Set new password', textAlign: TextAlign.center,
style: textTheme.headlineMedium?.copyWith(color: const Color(0xFF173D36), fontWeight: FontWeight.w800)),
const SizedBox(height: 6),
Text('Enter the six-digit OTP sent to your registered email.', textAlign: TextAlign.center,
style: textTheme.bodyMedium?.copyWith(color: const Color(0xFF58786F), height: 1.5)),
const SizedBox(height: 18),
Container(
clipBehavior: Clip.antiAlias,
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(20),
border: Border.all(color: const Color(0xFFDCEDE4)),
boxShadow: [BoxShadow(color: const Color(0xFF007D69).withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6))],
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Container(
padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
decoration: const BoxDecoration(
gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)]),
),
child: Row(
children: [
Container(
width: 42, height: 42,
decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.17), borderRadius: BorderRadius.circular(12)),
child: const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 24),
),
const SizedBox(width: 12),
const Expanded(child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text('Secure password reset', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
SizedBox(height: 3),
Text('Verify OTP and create a new password', style: TextStyle(color: Color(0xFFE8FFF6), fontSize: 11.5)),
],
)),
],
),
),
Padding(
padding: const EdgeInsets.all(18),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Container(
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
decoration: BoxDecoration(color: const Color(0xFFDDF8EB), borderRadius: BorderRadius.circular(12)),
child: Row(children: [
const Icon(Icons.mark_email_read_outlined, color: Color(0xFF009E87), size: 20),
const SizedBox(width: 9),
Expanded(child: Text(widget.email, maxLines: 2, overflow: TextOverflow.ellipsis,
style: const TextStyle(color: Color(0xFF173D36), fontSize: 12.5, fontWeight: FontWeight.w600))),
]),
),
const SizedBox(height: 16),
const Text('Verification code', style: TextStyle(color: Color(0xFF173D36), fontWeight: FontWeight.w700, fontSize: 13)),
const SizedBox(height: 7),
TextFormField(
controller: _otpController,
keyboardType: TextInputType.number,
textInputAction: TextInputAction.next,
maxLength: 6,
decoration: fieldDecoration('Six-digit OTP', Icons.password_rounded).copyWith(counterText: ''),
validator: (value) {
if ((value?.trim().length ?? 0) != 6) return 'Enter the six-digit OTP';
return null;
},
),
const SizedBox(height: 14),
const Text('New password', style: TextStyle(color: Color(0xFF173D36), fontWeight: FontWeight.w700, fontSize: 13)),
const SizedBox(height: 7),
TextFormField(
controller: _newPasswordController,
obscureText: _obscureNewPassword,
textInputAction: TextInputAction.next,
autofillHints: const [AutofillHints.newPassword],
decoration: fieldDecoration('Enter new password', Icons.lock_outline_rounded,
suffix: IconButton(
tooltip: _obscureNewPassword ? 'Show password' : 'Hide password',
onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
icon: Icon(_obscureNewPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
color: const Color(0xFF009E87)),
)),
validator: (value) {
if ((value?.length ?? 0) < 8) return 'Password must be at least 8 characters';
return null;
},
),
const SizedBox(height: 6),
const Text('Use at least 8 characters.', style: TextStyle(color: Color(0xFF58786F), fontSize: 11.5)),
const SizedBox(height: 14),
const Text('Confirm new password', style: TextStyle(color: Color(0xFF173D36), fontWeight: FontWeight.w700, fontSize: 13)),
const SizedBox(height: 7),
TextFormField(
controller: _confirmPasswordController,
obscureText: _obscureConfirmPassword,
textInputAction: TextInputAction.done,
onFieldSubmitted: (_) => _submit(),
autofillHints: const [AutofillHints.newPassword],
decoration: fieldDecoration('Re-enter new password', Icons.lock_reset_rounded,
suffix: IconButton(
tooltip: _obscureConfirmPassword ? 'Show password' : 'Hide password',
onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
icon: Icon(_obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
color: const Color(0xFF009E87)),
)),
validator: (value) {
if (value != _newPasswordController.text) return 'Passwords do not match';
return null;
},
),
if (_errorMessage != null) ...[
const SizedBox(height: 13),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(color: colors.dangerBg, borderRadius: BorderRadius.circular(12),
border: Border.all(color: colors.danger.withValues(alpha: 0.25))),
child: Row(children: [
Icon(Icons.error_outline_rounded, size: 19, color: colors.danger),
const SizedBox(width: 9),
Expanded(child: Text(_errorMessage!, style: textTheme.bodySmall?.copyWith(color: colors.danger))),
]),
),
],
const SizedBox(height: 20),
DecoratedBox(
decoration: BoxDecoration(
gradient: const LinearGradient(colors: [Color(0xFF007D69), Color(0xFF009E87), Color(0xFF25C4A4)]),
borderRadius: BorderRadius.circular(13),
),
child: SizedBox(
height: 50,
child: FilledButton(
style: FilledButton.styleFrom(backgroundColor: Colors.transparent,
shadowColor: Colors.transparent, foregroundColor: Colors.white,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
onPressed: _isSubmitting ? null : _submit,
child: _isSubmitting
? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
    : const Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
Icon(Icons.verified_user_outlined, size: 19),
SizedBox(width: 9),
Text('Reset password', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
]),
),
),
),
],
),
),
],
),
),
const SizedBox(height: 14),
const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
Icon(Icons.shield_outlined, color: Color(0xFF009E87), size: 16),
SizedBox(width: 6),
Flexible(child: Text('Your account security matters',
style: TextStyle(color: Color(0xFF58786F), fontSize: 12))),
]),
],
),
),
),
),
),
),
);
}
}
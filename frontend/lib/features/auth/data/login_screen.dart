import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../student_portal/presentation/widgets/student_ui.dart';
import 'login_model.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends ConsumerStatefulWidget {
const LoginScreen({
super.key,
this.returnTo,
});

final String? returnTo;

@override
ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
final _formKey = GlobalKey<FormState>();
final _emailController = TextEditingController();
final _passwordController = TextEditingController();
bool _obscurePassword = true;
bool _isSubmitting = false;
String? _errorMessage;

@override
void dispose() {
_emailController.dispose();
_passwordController.dispose();
super.dispose();
}

Future<void> _submit() async {
if (!_formKey.currentState!.validate()) return;

setState(() {
_isSubmitting = true;
_errorMessage = null;
});

try {
await ref.read(sessionControllerProvider.notifier).login(
LoginRequest(
email: _emailController.text.trim(),
password: _passwordController.text,
),
);
// Router redirect will navigate to /dashboard automatically.
} on ApiException catch (e) {
if (mounted) setState(() => _errorMessage = e.message);
} catch (e) {
if (mounted) setState(() => _errorMessage = 'Something went wrong. Please try again.');
} finally {
if (mounted) setState(() => _isSubmitting = false);
}
}

void _goToRegister() {
final returnTo = widget.returnTo;

if (returnTo == null) {
context.go('/register');
return;
}

context.go(
Uri(
path: '/register',
queryParameters: {'returnTo': returnTo},
).toString(),
);
}

@override
Widget build(BuildContext context) {
final colors = context.colors;
final textTheme = Theme.of(context).textTheme;
const deepTeal = Color(0xFF007D69);
const teal = Color(0xFF009E87);
const aqua = Color(0xFF25C4A4);
const mint = Color(0xFFDDF8EB);
const navy = Color(0xFF173D36);
const border = Color(0xFFDCEDE4);

return Scaffold(
backgroundColor: const Color(0xFFF5FCF8),
body: Container(
width: double.infinity,
decoration: const BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [Color(0xFFDDF8EB), Color(0xFFF5FCF8), Colors.white],
stops: [0, 0.55, 1],
),
),
child: SafeArea(
child: Center(
child: SingleChildScrollView(
padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 460),
child: Form(
key: _formKey,
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
const Center(child: BrandBadge()),
const SizedBox(height: 18),
Text('Welcome Back', textAlign: TextAlign.center,
style: textTheme.headlineMedium?.copyWith(
fontWeight: FontWeight.w800, color: navy, letterSpacing: -.7)),
const SizedBox(height: 6),
Text('Sign in to continue your learning journey',
textAlign: TextAlign.center,
style: textTheme.bodyMedium?.copyWith(color: colors.textMuted, fontSize: 14, height: 1.4)),
const SizedBox(height: 20),
Container(
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(22),
border: Border.all(color: border),
boxShadow: [BoxShadow(color: deepTeal.withValues(alpha: .045),
blurRadius: 20, offset: const Offset(0, 6))],
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Container(
padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
decoration: const BoxDecoration(
gradient: LinearGradient(colors: [deepTeal, teal, aqua]),
borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
),
child: Row(children: [
Container(width: 42, height: 42,
decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18),
borderRadius: BorderRadius.circular(12)),
child: const Icon(Icons.lock_open_rounded, color: Colors.white, size: 23)),
const SizedBox(width: 12),
const Expanded(child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text('Account Login', style: TextStyle(color: Colors.white,
fontSize: 17, fontWeight: FontWeight.w800)),
SizedBox(height: 3),
Text('Enter your account credentials',
style: TextStyle(color: Color(0xFFE8FFF6), fontSize: 12)),
],
)),
]),
),
Padding(
padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
const Text('Email Address', style: TextStyle(
color: navy, fontSize: 13, fontWeight: FontWeight.w700)),
const SizedBox(height: 8),
TextFormField(
controller: _emailController,
enabled: !_isSubmitting,
keyboardType: TextInputType.emailAddress,
textInputAction: TextInputAction.next,
autofillHints: const [AutofillHints.email],
decoration: premiumFieldDecoration(context,
hint: 'Enter your email', icon: Icons.mail_outline_rounded)
    .copyWith(filled: true, fillColor: const Color(0xFFFAFDFB)),
validator: (value) {
if (value == null || value.trim().isEmpty) return 'Email is required';
if (!value.contains('@')) return 'Enter a valid email';
return null;
},
),
const SizedBox(height: 16),
const Text('Password', style: TextStyle(
color: navy, fontSize: 13, fontWeight: FontWeight.w700)),
const SizedBox(height: 8),
TextFormField(
controller: _passwordController,
enabled: !_isSubmitting,
obscureText: _obscurePassword,
textInputAction: TextInputAction.done,
autofillHints: const [AutofillHints.password],
onFieldSubmitted: (_) => _submit(),
decoration: premiumFieldDecoration(context,
hint: 'Enter your password', icon: Icons.lock_outline_rounded,
suffix: IconButton(
tooltip: _obscurePassword ? 'Show password' : 'Hide password',
icon: Icon(_obscurePassword
? Icons.visibility_outlined : Icons.visibility_off_outlined,
color: teal),
onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
),
).copyWith(filled: true, fillColor: const Color(0xFFFAFDFB)),
validator: (value) {
if (value == null || value.isEmpty) return 'Password is required';
return null;
},
),
Align(
alignment: Alignment.centerRight,
child: TextButton(
onPressed: _isSubmitting ? null : () => context.go('/forgot-password'),
style: TextButton.styleFrom(foregroundColor: teal),
child: const Text('Forgot password?',
style: TextStyle(fontWeight: FontWeight.w700)),
),
),
if (_errorMessage != null) ...[
const SizedBox(height: 6),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(color: colors.dangerBg,
borderRadius: BorderRadius.circular(12),
border: Border.all(color: colors.danger.withValues(alpha: .25))),
child: Row(children: [
Icon(Icons.error_outline_rounded, size: 19, color: colors.danger),
const SizedBox(width: 9),
Expanded(child: Text(_errorMessage!, style:
textTheme.bodySmall?.copyWith(color: colors.danger))),
]),
),
const SizedBox(height: 12),
],
const SizedBox(height: 9),
Container(
decoration: BoxDecoration(
gradient: const LinearGradient(colors: [deepTeal, teal, aqua]),
borderRadius: BorderRadius.circular(13),
),
child: FilledButton(
style: FilledButton.styleFrom(
backgroundColor: Colors.transparent,
shadowColor: Colors.transparent,
foregroundColor: Colors.white,
disabledBackgroundColor: Colors.transparent,
minimumSize: const Size(double.infinity, 50),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
),
onPressed: _isSubmitting ? null : _submit,
child: _isSubmitting
? const SizedBox(width: 20, height: 20,
child: CircularProgressIndicator(strokeWidth: 2.2,
color: Colors.white))
    : const Row(mainAxisSize: MainAxisSize.min, children: [
Text('Sign In', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
SizedBox(width: 10),
Icon(Icons.arrow_forward_rounded, size: 20),
]),
),
),
],
),
),
],
),
),
const SizedBox(height: 17),
Container(
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
decoration: BoxDecoration(color: mint.withValues(alpha: .55),
borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
child: Wrap(
alignment: WrapAlignment.center,
crossAxisAlignment: WrapCrossAlignment.center,
spacing: 4,
children: [
Text('New here?', style: textTheme.bodyMedium?.copyWith(color: colors.textMuted, fontSize: 14, height: 1.4)),
TextButton(
onPressed: _goToRegister,
style: TextButton.styleFrom(foregroundColor: deepTeal,
visualDensity: VisualDensity.compact),
child: const Text('Create student account',
style: TextStyle(fontWeight: FontWeight.w800)),
),
],
),
),
const SizedBox(height: 12),
Center(
child: OutlinedButton.icon(
style: OutlinedButton.styleFrom(
foregroundColor: teal, backgroundColor: Colors.white,
side: const BorderSide(color: border),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
minimumSize: const Size(0, 44),
),
onPressed: () => context.go('/explore'),
icon: const Icon(Icons.explore_outlined, size: 19),
label: const Text('Explore courses',
style: TextStyle(fontWeight: FontWeight.w700)),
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
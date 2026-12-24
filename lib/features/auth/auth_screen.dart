import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/app_language.dart';
import '../../core/services/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/loophole_mark.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.language,
    this.initialSignUp = false,
    super.key,
  });

  final AppLanguage language;
  final bool initialSignUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  StreamSubscription<AuthState>? _authSubscription;
  bool _isSignUp = false;
  bool _isBusy = false;
  bool _obscurePassword = true;
  bool _didReturn = false;
  String? _error;
  String? _notice;

  bool get _isArabic => widget.language.isArabic;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialSignUp;
    if (SupabaseConfig.isInitialized) {
      _authSubscription = SupabaseConfig.client.auth.onAuthStateChange.listen((
        state,
      ) {
        if (state.event == AuthChangeEvent.signedIn && state.session != null) {
          _returnSignedIn();
        }
      });
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _returnSignedIn() {
    if (!mounted || _didReturn) return;
    _didReturn = true;
    Navigator.of(context).pop(true);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!SupabaseConfig.isInitialized) {
      setState(() {
        _error = _isArabic
            ? 'الاتصال بـSupabase لسه محتاج رابط المشروع ومفتاح النشر.'
            : 'Supabase still needs the project URL and publishable key.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _error = null;
      _notice = null;
    });

    try {
      final auth = SupabaseConfig.client.auth;
      if (_isSignUp) {
        final response = await auth.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          emailRedirectTo: SupabaseConfig.authRedirectUrl,
          data: {'full_name': _nameController.text.trim()},
        );

        if (response.session != null) {
          _returnSignedIn();
        } else if (mounted) {
          setState(() {
            _notice = _isArabic
                ? 'الحساب اتعمل. افتح رسالة التأكيد في بريدك، وبعدها ارجع للتطبيق.'
                : 'Account created. Confirm the email, then return to the app.';
          });
        }
      } else {
        await auth.signInWithPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        _returnSignedIn();
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _isArabic
              ? 'حصلت مشكلة في الاتصال. راجع الإنترنت وحاول تاني.'
              : 'Connection failed. Check your internet and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _error = _isArabic
            ? 'اكتب بريدك الإلكتروني الأول عشان نبعت لك رابط الاستعادة.'
            : 'Enter your email first so we can send a reset link.';
      });
      return;
    }
    if (!SupabaseConfig.isInitialized) return;

    setState(() {
      _isBusy = true;
      _error = null;
      _notice = null;
    });
    try {
      await SupabaseConfig.client.auth.resetPasswordForEmail(
        email,
        redirectTo: SupabaseConfig.authRedirectUrl,
      );
      if (mounted) {
        setState(() {
          _notice = _isArabic
              ? 'لو البريد مسجل، هتوصلك رسالة فيها رابط إعادة التعيين.'
              : 'If that email is registered, a password-reset link is on its way.';
        });
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _isArabic ? 'تعذر إرسال الرابط. راجع الاتصال وحاول تاني.' : 'Could not send the reset link. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (!SupabaseConfig.isInitialized || _isBusy) return;
    setState(() {
      _isBusy = true;
      _error = null;
      _notice = null;
    });

    try {
      final started = await SupabaseConfig.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: SupabaseConfig.authRedirectUrl,
      );
      if (!started && mounted) {
        setState(() {
          _error = _isArabic
              ? 'ما قدرناش نفتح تسجيل Google. راجع الاتصال وحاول تاني.'
              : 'Could not open Google sign-in. Check the connection and try again.';
        });
      }
    } on AuthException catch (error) {
      final message = error.message.toLowerCase();
      final providerUnavailable =
          message.contains('provider') &&
          (message.contains('not enabled') ||
              message.contains('disabled') ||
              message.contains('unsupported'));
      if (mounted) {
        setState(() {
          _error = providerUnavailable
              ? (_isArabic
                    ? 'تسجيل Google مش مفعّل في Supabase لسه. استخدم البريد الإلكتروني مؤقتًا.'
                    : 'Google sign-in is not enabled in Supabase yet. Use email for now.')
              : error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _isArabic
              ? 'تعذر بدء تسجيل Google. راجع الاتصال وإعدادات Supabase.'
              : 'Could not start Google sign-in. Check the connection and Supabase settings.';
        });
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty || !email.contains('@')) {
      return _isArabic
          ? 'اكتب بريدًا إلكترونيًا صحيحًا.'
          : 'Enter a valid email.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if ((value ?? '').length < 8) {
      return _isArabic
          ? 'كلمة المرور لازم تكون 8 أحرف على الأقل.'
          : 'Use at least 8 characters.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ar = _isArabic;
    final configured = SupabaseConfig.isInitialized;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: ar ? 'رجوع' : 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  style: IconButton.styleFrom(
                    shape: const CircleBorder(),
                    side: BorderSide(color: AppColors.border),
                  ),
                ),
                const Spacer(),
                const LoopholeMark(size: 32),
                const SizedBox(width: 8),
                Text(
                  'Loophole',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                const SizedBox(width: 44),
              ],
            ),
            const SizedBox(height: 30),
            Text(
              ar
                  ? (_isSignUp ? 'أنشئ حسابك' : 'أهلًا بعودتك')
                  : (_isSignUp ? 'Create your account' : 'Welcome back'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 7),
            Text(
              ar ? 'سجّل دخولك عشان تحفظ عقودك وسجل البنود.' : 'Sign in to access your saved contracts and clause history.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            _modeSelector(),
            const SizedBox(height: 20),
            if (!configured) ...[
              _configurationNote(),
              const SizedBox(height: 18),
            ],
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isSignUp) ...[
                    _FieldLabel(text: ar ? 'الاسم' : 'Full name'),
                    TextFormField(
                      controller: _nameController,
                      enabled: configured && !_isBusy,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: ar ? 'اسمك بالكامل' : 'Your full name',
                      ),
                      validator: (value) => (value?.trim().isNotEmpty ?? false)
                          ? null
                          : (ar ? 'اكتب اسمك.' : 'Enter your name.'),
                    ),
                    const SizedBox(height: 14),
                  ],
                  _FieldLabel(text: ar ? 'البريد الإلكتروني' : 'Email address'),
                  TextFormField(
                    controller: _emailController,
                    enabled: configured && !_isBusy,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(
                      hintText: ar ? 'name@example.com' : 'name@example.com',
                    ),
                    validator: _validateEmail,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _FieldLabel(
                          text: ar ? 'كلمة المرور' : 'Password',
                        ),
                      ),
                      if (!_isSignUp)
                        TextButton(
                          onPressed: configured && !_isBusy
                              ? _forgotPassword
                              : null,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            ar ? 'نسيت كلمة المرور؟' : 'Forgot password?',
                          ),
                        ),
                    ],
                  ),
                  TextFormField(
                    controller: _passwordController,
                    enabled: configured && !_isBusy,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: [
                      _isSignUp
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    onFieldSubmitted: configured && !_isBusy
                        ? (_) => _submit()
                        : null,
                    decoration: InputDecoration(
                      hintText: '••••••••••',
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: _validatePassword,
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              _MessageNote(message: _error!, isError: true),
            ],
            if (_notice != null) ...[
              const SizedBox(height: 14),
              _MessageNote(message: _notice!, isError: false),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: configured && !_isBusy ? _submit : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                foregroundColor: AppColors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isBusy
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : Text(
                      ar
                          ? (_isSignUp ? 'إنشاء حساب' : 'تسجيل الدخول')
                          : (_isSignUp ? 'Create account' : 'Sign in'),
                    ),
            ),
            const SizedBox(height: 12),
            _ProviderButton(
              label: ar ? 'المتابعة باستخدام Google' : 'Continue with Google',
              leading: const Text(
                'G',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              onPressed: configured && !_isBusy ? _signInWithGoogle : null,
            ),
            const SizedBox(height: 34),
            Text(
              ar ? 'بالمتابعة، أنت توافق على شروط الخدمة وسياسة الخصوصية.' : 'By continuing, you agree to Loophole’s Terms of Service and Privacy Policy.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.mutedInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeSelector() {
    final ar = _isArabic;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.softSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _AuthModeButton(
              label: ar ? 'تسجيل الدخول' : 'Sign in',
              selected: !_isSignUp,
              onTap: () => setState(() {
                _isSignUp = false;
                _error = null;
                _notice = null;
              }),
            ),
          ),
          Expanded(
            child: _AuthModeButton(
              label: ar ? 'حساب جديد' : 'Create account',
              selected: _isSignUp,
              onTap: () => setState(() {
                _isSignUp = true;
                _error = null;
                _notice = null;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _configurationNote() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, color: AppColors.ink, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            _isArabic
                ? 'رابط مشروع Supabase متحدد. المتبقي إضافة Publishable Key العام عشان نفعّل التسجيل.'
                : 'The Supabase project URL is set. Add its public Publishable Key to enable sign-in.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class _AuthModeButton extends StatelessWidget {
  const _AuthModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.white : AppColors.surface,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.border,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
        ),
      ),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
    ),
  );
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.label,
    required this.leading,
    required this.onPressed,
  });

  final String label;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.ink,
      minimumSize: const Size.fromHeight(44),
      side: BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        leading,
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

class _MessageNote extends StatelessWidget {
  const _MessageNote({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.red : AppColors.green;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError
            ? AppColors.errorBackground
            : AppColors.successBackground,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.mark_email_read_outlined,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(color: color, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

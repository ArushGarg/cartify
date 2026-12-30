import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/screens/login_screen.dart';
import '../cubit/profile_cubit.dart';
import '../models/user_profile.dart';

const _navy = Color(0xFF0F1729);
const _card = Color(0xFF1A2540);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

/// First login: shown instead of the home screen until a profile exists.
/// editing = true: opened from the home greeting to change the details.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, this.editing = false});

  final bool editing;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  DateTime? _dob;
  String? _dobError;

  @override
  void initState() {
    super.initState();
    final existing = context.read<ProfileCubit>().state.profile;
    _name = TextEditingController(text: existing?.fullName ?? '');
    _email = TextEditingController(text: existing?.email ?? '');
    _dob = existing?.dateOfBirth;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  String _format(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: now,
      helpText: 'Date of birth',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppTheme.primary,
            onPrimary: Colors.white,
            surface: _card,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _dob = picked;
        _dobError = null;
      });
    }
  }

  void _submit() {
    final formOk = _formKey.currentState!.validate();

    String? dobError;
    if (_dob == null) {
      dobError = 'Select your date of birth';
    } else if (UserProfile.ageOf(_dob!) < 18) {
      dobError = 'You must be 18 or older to use Cartify';
    }
    setState(() => _dobError = dobError);

    if (!formOk || dobError != null) return;

    context.read<ProfileCubit>().save(
      fullName: _name.text,
      dateOfBirth: _dob!,
      email: _email.text,
    );
  }

  Future<void> _logout() async {
    final navigator = Navigator.of(context);
    await context.read<AuthCubit>().signOut();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  InputDecoration _decoration(String label, {String? hint}) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );

    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: Colors.white54),
      hintStyle: const TextStyle(color: Colors.white24),
      helperStyle: const TextStyle(color: Colors.white38),
      filled: true,
      fillColor: _card,
      border: border(Colors.transparent, 0),
      enabledBorder: border(Colors.transparent, 0),
      focusedBorder: border(AppTheme.primary, 1.5),
      errorBorder: border(AppTheme.error, 1),
      focusedErrorBorder: border(AppTheme.error, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final phone = context.read<AuthCubit>().phone10;
    final shownPhone = phone.length == 10
        ? '+91 ${phone.substring(0, 5)} ${phone.substring(5)}'
        : null;

    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (prev, curr) =>
      (curr.errorMessage != null && curr.errorMessage != prev.errorMessage) ||
          (widget.editing &&
              prev.status == ProfileStatus.saving &&
              curr.status == ProfileStatus.ready),
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppTheme.error,
              behavior: SnackBarBehavior.floating,
            ));
        } else if (widget.editing) {
          Navigator.pop(context); // saved
        }
        // New user: the gate swaps this screen for the home screen by itself
      },
      builder: (context, state) {
        final saving = state.status == ProfileStatus.saving;

        return Scaffold(
          backgroundColor: _navy,
          appBar: widget.editing
              ? AppBar(
            backgroundColor: _navy,
            foregroundColor: Colors.white,
            title: const Text('Edit profile',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
          )
              : null,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.editing) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: AppTheme.primaryShadow,
                        ),
                        child: const Icon(Icons.person_add_alt_1_rounded,
                            color: Colors.white, size: 30),
                      ),
                      const SizedBox(height: 24),
                      const Text('Create your profile',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5)),
                      const SizedBox(height: 6),
                      const Text(
                          'Tell us a little about you so Cartify can say hello properly.',
                          style:
                          TextStyle(color: Colors.white54, fontSize: 14)),
                      const SizedBox(height: 28),
                    ],
                    if (shownPhone != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_rounded,
                                color: AppTheme.success, size: 20),
                            const SizedBox(width: 10),
                            Text(shownPhone,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                            const Spacer(),
                            const Text('Verified',
                                style: TextStyle(
                                    color: AppTheme.success, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _name,
                      enabled: !saving,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(color: Colors.white),
                      decoration:
                      _decoration('Full name', hint: 'e.g. Mohit Sharma'),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (value.length < 2) return 'Enter your full name';
                        if (value.length > 60) return 'Name is too long';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: saving ? null : _pickDob,
                      borderRadius: BorderRadius.circular(16),
                      child: InputDecorator(
                        isEmpty: _dob == null,
                        decoration: _decoration('Date of birth').copyWith(
                          errorText: _dobError,
                          helperText: 'You must be 18 or older to use Cartify',
                          suffixIcon: const Icon(Icons.calendar_today_outlined,
                              color: Colors.white38, size: 20),
                        ),
                        child: Text(
                          _dob == null ? '' : _format(_dob!),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      enabled: !saving,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      style: const TextStyle(color: Colors.white),
                      decoration: _decoration('Email (optional)'),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (value.isEmpty) return null;
                        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value)
                            ? null
                            : 'Enter a valid email';
                      },
                    ),
                    const SizedBox(height: 28),
                    Container(
                      width: double.infinity,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(50),
                        boxShadow: AppTheme.primaryShadow,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(50),
                          onTap: saving ? null : _submit,
                          child: Center(
                            child: saving
                                ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                                : Text(
                                widget.editing
                                    ? 'Save changes'
                                    : 'Continue →',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ),
                    if (!widget.editing) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: saving ? null : _logout,
                          child: const Text('Use a different number',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 13)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
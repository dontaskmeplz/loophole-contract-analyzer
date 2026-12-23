import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/app_language.dart';
import '../../core/services/contract_repository.dart';
import '../../core/services/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_screen.dart';
import '../contracts/add_contract_screen.dart';
import '../contracts/contract_detail_screen.dart';
import 'history_page.dart';
import 'home_page.dart';
import 'profile_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    required this.language,
    required this.onLanguageChanged,
    required this.isDarkMode,
    required this.onDarkModeChanged,
    super.key,
  });

  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final bool isDarkMode;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  StreamSubscription<AuthState>? _authSubscription;
  List<ContractRecord> _contracts = const [];
  bool _isLoadingContracts = false;
  bool _isSavingContract = false;
  String? _contractsError;

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.isInitialized) {
      _authSubscription = SupabaseConfig.client.auth.onAuthStateChange.listen((
        state,
      ) {
        if (mounted) setState(() {});
        if (state.event == AuthChangeEvent.initialSession ||
            state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.signedOut) {
          _loadContracts();
        }
      });
    }
    _loadContracts();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.language.isArabic;
    final pages = [
      HomePage(
        language: widget.language,
        contracts: _contracts,
        isLoading: _isLoadingContracts,
        isSaving: _isSavingContract,
        error: _contractsError,
        onRetry: _loadContracts,
        onOpenContract: _openContract,
        onUpload: _openAddContract,
        onShowHistory: () => setState(() => _selectedIndex = 1),
        onLanguageChanged: widget.onLanguageChanged,
        fullName: _currentFullName,
        email: _currentEmail,
      ),
      HistoryPage(
        language: widget.language,
        contracts: _contracts,
        isLoading: _isLoadingContracts,
        error: _contractsError,
        onRetry: _loadContracts,
        onOpenContract: _openContract,
        onUpload: _openAddContract,
      ),
      ProfilePage(
        language: widget.language,
        onLanguageChanged: widget.onLanguageChanged,
        email: _currentEmail,
        fullName: _currentFullName,
        contractCount: _contracts.length,
        onShowHistory: () => setState(() => _selectedIndex = 1),
        onSignIn: _openAuth,
        onSignOut: _signOut,
        isDarkMode: widget.isDarkMode,
        onDarkModeChanged: widget.onDarkModeChanged,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: Directionality(
        textDirection: TextDirection.ltr,
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: ar ? 'الرئيسية' : 'Home',
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_rounded),
              label: ar ? 'السجل' : 'History',
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: ar ? 'حسابي' : 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddContract() async {
    final ar = widget.language.isArabic;
    if (!SupabaseConfig.isInitialized) {
      _showMessage(
        ar
            ? 'الاتصال لسه محتاج Publishable Key من إعدادات Supabase.'
            : 'Supabase still needs the project Publishable Key.',
      );
      return;
    }
    if (SupabaseConfig.client.auth.currentUser == null) {
      final signedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => AuthScreen(language: widget.language),
        ),
      );
      if (signedIn != true || !mounted) return;
    }

    final draft = await Navigator.of(context).push<ContractDraft>(
      MaterialPageRoute(
        builder: (_) => AddContractScreen(language: widget.language),
      ),
    );
    if (draft == null || !mounted) return;

    final contractName = draft.file?.name ?? draft.title;
    setState(() => _isSavingContract = true);
    try {
      await ContractRepository.save(
        draft,
        language: widget.language.isArabic ? 'ar' : 'en',
      );
      await _loadContracts();
      if (mounted)
        _showMessage(
          ar
              ? 'تم حفظ "$contractName" بأمان.'
              : '"$contractName" was saved securely.',
        );
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message.toString(), isError: true);
    } on AuthException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on PostgrestException catch (_) {
      if (mounted)
        _showMessage(
          ar
              ? 'تعذر حفظ بيانات العقد. تأكد من تطبيق إعداد قاعدة البيانات في Supabase.'
              : 'Could not save the contract record. Check that the Supabase database setup is applied.',
          isError: true,
        );
    } on StorageException catch (_) {
      if (mounted)
        _showMessage(
          ar ? 'تعذر رفع الملف. تأكد من إعداد Storage في Supabase وحاول تاني.' : 'Could not upload the file. Check the Supabase Storage setup and try again.',
          isError: true,
        );
    } catch (_) {
      if (mounted)
        _showMessage(
          ar
              ? 'حصلت مشكلة أثناء الحفظ. حاول تاني.'
              : 'Something went wrong while saving. Please try again.',
          isError: true,
        );
    } finally {
      if (mounted) setState(() => _isSavingContract = false);
    }
  }

  Future<void> _openContract(ContractRecord contract) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ContractDetailScreen(contract: contract, language: widget.language),
      ),
    );
    if (mounted) await _loadContracts();
  }

  Future<void> _loadContracts() async {
    if (!mounted) return;
    if (!SupabaseConfig.isInitialized ||
        SupabaseConfig.client.auth.currentUser == null) {
      setState(() {
        _contracts = const [];
        _contractsError = null;
        _isLoadingContracts = false;
      });
      return;
    }

    setState(() {
      _isLoadingContracts = true;
      _contractsError = null;
    });
    try {
      final contracts = await ContractRepository.listMine();
      if (mounted) setState(() => _contracts = contracts);
    } catch (_) {
      if (mounted) {
        setState(() {
          _contractsError = widget.language.isArabic
              ? 'تعذر تحميل العقود. اسحب للتحديث أو حاول مرة تانية.'
              : 'Could not load contracts. Refresh and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoadingContracts = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.red : AppColors.ink,
        content: Text(message),
      ),
    );
  }

  String? get _currentEmail => SupabaseConfig.isInitialized
      ? SupabaseConfig.client.auth.currentUser?.email
      : null;

  String? get _currentFullName {
    if (!SupabaseConfig.isInitialized) return null;
    final user = SupabaseConfig.client.auth.currentUser;
    final name = user?.userMetadata?['full_name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }

  Future<void> _openAuth() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AuthScreen(language: widget.language)),
    );
  }

  Future<void> _signOut() async {
    if (!SupabaseConfig.isInitialized) return;
    try {
      await SupabaseConfig.client.auth.signOut();
    } on AuthException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.language.isArabic
                ? 'ماقدرناش نسجل خروجك. حاول تاني.'
                : 'Could not sign out. Please try again.',
          ),
        ),
      );
    }
  }
}

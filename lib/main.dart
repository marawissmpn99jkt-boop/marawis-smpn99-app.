import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'auth_roles.dart';
import 'profile_edit_screen.dart';
import 'notifications_screen.dart';
import 'announcements_screen.dart';
import 'activities_screen.dart';
import 'attendance_screen.dart';
import 'cash_screen.dart';
import 'members_screen.dart';
import 'work_programs_screen.dart';
import 'community_hub_screen.dart';
import 'management_hub_screen.dart';
import 'marawis_smart_screen.dart';
import 'voting_screen.dart';
import 'organization_insights_screen.dart';
import 'qr_checkin_screen.dart';
import 'member_cards_screen.dart';
import 'haunted_night.dart';
import 'haunted_event_hub.dart';
import 'developer_control_screen.dart';
import 'founder_authority_screen.dart';
import 'certificate_center_screen.dart';
import 'member_extras_screen.dart';
import 'divisions_screen.dart';

const supabaseUrl = 'https://yatbnzczricrwrqhzsqr.supabase.co';
const supabasePublishableKey = 'sb_publishable_Uz6EYSbI3Nhj28uP3lEFsw_nCbEYMHS';
const developerAccountId = 'c3ac5841-dd68-433c-a30b-8f2532a629a0';
const authRedirectUrl = 'marawissmpn99://login-callback/';
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

ThemeData buildMarawisTheme(bool dark) {
  const primary = Color(0xFF167D68);
  final canvas = dark ? const Color(0xFF101B1A) : const Color(0xFFF6F9F7);
  final surface = dark ? const Color(0xFF1B2926) : Colors.white;
  final ink = dark ? const Color(0xFFE5F0EB) : const Color(0xFF193B30);
  final muted = dark ? const Color(0xFFB0C2B9) : const Color(0xFF52665B);
  final border = dark ? const Color(0xFF30423C) : const Color(0xFFE6EEE9);
  final scheme = ColorScheme.fromSeed(
    seedColor: primary,
    brightness: dark ? Brightness.dark : Brightness.light,
    surface: surface,
  ).copyWith(
    primary: dark ? const Color(0xFF72CDB0) : primary,
    onPrimary: dark ? const Color(0xFF09251D) : Colors.white,
    secondary: const Color(0xFF68B99C),
    surface: surface,
    onSurface: ink,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    canvasColor: canvas,
    cardColor: surface,
    dividerColor: border,
    splashColor: const Color(0x14167D68),
    highlightColor: const Color(0x0A167D68),
    focusColor: const Color(0x14167D68),
    visualDensity: VisualDensity.adaptivePlatformDensity,
    listTileTheme: ListTileThemeData(
      iconColor: dark ? const Color(0xFF9ABBAE) : const Color(0xFF527568),
      textColor: ink,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      minVerticalPadding: 10,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: canvas,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: ink, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.35),
    ),
    textTheme: TextTheme(
      headlineLarge: TextStyle(color: ink, fontWeight: FontWeight.w900, letterSpacing: -1.1),
      headlineMedium: TextStyle(color: ink, fontWeight: FontWeight.w900, letterSpacing: -0.7),
      titleLarge: TextStyle(color: ink, fontWeight: FontWeight.w800),
      titleMedium: TextStyle(color: ink, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(color: muted, height: 1.45),
      bodyMedium: TextStyle(color: muted, height: 1.45),
      bodySmall: TextStyle(color: dark ? const Color(0xFF91A69C) : const Color(0xFF7B8981), height: 1.4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: dark ? const Color(0xFF72CDB0) : primary,
        foregroundColor: dark ? const Color(0xFF09251D) : Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .1),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        side: BorderSide(color: border),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF22332F) : const Color(0xFFF8FBF9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.primary, width: 1.6)),
      labelStyle: TextStyle(color: muted),
      hintStyle: TextStyle(color: muted),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF263A34) : const Color(0xFF193B30),
      contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: border)),
      textStyle: TextStyle(color: ink, fontWeight: FontWeight.w600),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
  if (kIsWeb) {
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyDhheS0I6mMsOmQJalwCMMfQtw1Tf48TmY',
          authDomain: 'marawis-smpn-99.firebaseapp.com',
          projectId: 'marawis-smpn-99',
          storageBucket: 'marawis-smpn-99.firebasestorage.app',
          messagingSenderId: '482698289502',
          appId: '1:482698289502:web:32bc392bbdd0aa278eefcf',
          measurementId: 'G-RZQTDNW4PH',
        ),
      );
      FirebaseMessaging.onMessage.listen((message) {
        // Foreground push events can be handled by the active app UI.
      });
    } catch (error) {
      debugPrint('Firebase Messaging initialization failed: $error');
    }
  }
  runApp(const MarawisApp());
}

class MarawisApp extends StatefulWidget {
  const MarawisApp({super.key});

  @override
  State<MarawisApp> createState() => _MarawisAppState();
}

class _MarawisAppState extends State<MarawisApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _rootNavigatorKey,
      title: 'Marawis Smpn99',
      debugShowCheckedModeBanner: false,
      theme: buildMarawisTheme(false),
      darkTheme: buildMarawisTheme(false),
      themeMode: ThemeMode.light,
      builder: (context, child) => HauntedNightExperience(
        navigatorKey: _rootNavigatorKey,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = client.auth.currentUser;
        if (user == null) return const GuestHomeScreen();
        return _ProfileGate(user: user);
      },
    );
  }
}

class _ProfileGate extends StatefulWidget {
  const _ProfileGate({required this.user});
  final User user;

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  late Future<Map<String, dynamic>?> _profileFuture;
  Timer? _banCheckTimer;
  String? _liveBanReason;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
    // Keep checking while the user is already inside the app. This closes the
    // gap where a banned account could remain on an already-open dashboard.
    _banCheckTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _checkLiveBanStatus(),
    );
  }

  @override
  void dispose() {
    _banCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkLiveBanStatus() async {
    if (!mounted) return;
    try {
      final activeBan = await Supabase.instance.client
          .from('account_bans')
          .select('reason')
          .eq('user_id', widget.user.id)
          .eq('is_active', true)
          .maybeSingle();
      if (!mounted) return;
      if (activeBan != null) {
        final reason = activeBan['reason']?.toString() ?? '';
        if (_liveBanReason != reason) {
          setState(() => _liveBanReason = reason);
        }
      } else if (_liveBanReason != null) {
        setState(() {
          _liveBanReason = null;
          _profileFuture = _loadProfile();
        });
      }
    } catch (error) {
      // A temporary network error must not sign out or unlock the account.
      debugPrint('Live account-ban check failed: $error');
    }
  }

  Future<Map<String, dynamic>?> _loadProfile() async {
    final client = Supabase.instance.client;
    final activeBan = await client
        .from('account_bans')
        .select('reason, banned_at')
        .eq('user_id', widget.user.id)
        .eq('is_active', true)
        .maybeSingle();
    if (activeBan != null) {
      return {
        '_account_banned': true,
        '_ban_reason': activeBan['reason']?.toString() ?? '',
      };
    }

    final response = await client
        .from('profiles')
        .select('full_name, email, avatar_url, role')
        .eq('id', widget.user.id)
        .maybeSingle();
    if (response == null) return null;
    final prefs = await SharedPreferences.getInstance();
    final pendingRole = prefs.getString('marawis_pending_staff_role');
    if (pendingRole == 'pengurus' || pendingRole == 'pembina') {
      return {...response, '_pending_staff_role': pendingRole};
    }
    return response;
  }

  @override
  Widget build(BuildContext context) {
    if (_liveBanReason != null) {
      return BannedAccountScreen(reason: _liveBanReason!);
    }
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sync_problem_rounded, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'Profil belum tersedia',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Database profil belum siap atau akun belum tersinkron. Pastikan migrasi database sudah dijalankan.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(() => _profileFuture = _loadProfile()),
                      child: const Text('Coba lagi'),
                    ),
                    TextButton(
                      onPressed: () => Supabase.instance.client.auth.signOut(),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final profile = snapshot.data!;
        if (profile['_account_banned'] == true) {
          return BannedAccountScreen(reason: (profile['_ban_reason'] ?? '').toString());
        }
        final role = (profile['role'] ?? 'anggota').toString().trim().toLowerCase();
        if (!['anggota', 'pengurus', 'pembina'].contains(role)) {
          return const Scaffold(
            body: Center(child: Text('Role akun tidak dikenali. Hubungi admin.')),
          );
        }
        final pendingRole = profile['_pending_staff_role']?.toString();
        final staffRole = requiredStaffVerificationRole(
          profileRole: role,
          pendingRole: pendingRole,
        );
        if (staffRole != null) {
          return StaffAccessScreen(user: widget.user, role: staffRole);
        }
        if (role == 'pengurus' || role == 'pembina' || role == 'anggota') return StaffWarningGate(user: widget.user, role: role, profile: profile);
        return HomeScreen(user: widget.user, role: role, profile: profile);
      },
    );
  }
}

class GuestHomeScreen extends StatefulWidget {
  const GuestHomeScreen({super.key});

  @override
  State<GuestHomeScreen> createState() => _GuestHomeScreenState();
}

class _GuestHomeScreenState extends State<GuestHomeScreen> {
  late Future<List<Map<String, dynamic>>> _publicAnnouncements;

  @override
  void initState() {
    super.initState();
    _publicAnnouncements = _loadPublicAnnouncements();
  }

  Future<List<Map<String, dynamic>>> _loadPublicAnnouncements() async {
    final rows = await Supabase.instance.client
        .from('announcements')
        .select('id,title,body,created_at,media_url,media_type')
        .eq('is_published', true)
        .eq('audience', 'all')
        .order('created_at', ascending: false)
        .limit(5);
    return List<Map<String, dynamic>>.from(rows);
  }

  String _publicDateLabel(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _publicAnnouncementsSection() {
    final theme = Theme.of(context);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _publicAnnouncements,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.dividerColor),
            ),
            child: const Text('Informasi publik belum dapat dimuat. Silakan coba lagi nanti.'),
          );
        }
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.dividerColor),
            ),
            child: const Text('Belum ada pengumuman publik terbaru.'),
          );
        }
        return Column(
          children: items.map((item) => Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.campaign_rounded, color: theme.colorScheme.primary, size: 19),
                  const SizedBox(width: 8),
                  Text('INFORMASI PUBLIK', style: TextStyle(color: theme.colorScheme.primary, fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  Text(_publicDateLabel(item['created_at']), style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 10)),
                ]),
                const SizedBox(height: 12),
                Text(item['title']?.toString() ?? '', style: theme.textTheme.titleMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text(item['body']?.toString() ?? '', style: theme.textTheme.bodyMedium?.copyWith(height: 1.5, fontSize: 13)),
                if ((item['media_url'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: (item['media_type']?.toString() == 'video')
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Row(children: [
                              Icon(Icons.play_circle_outline_rounded, color: theme.colorScheme.primary),
                              const SizedBox(width: 8),
                              Expanded(child: Text('Media video tersedia pada pengumuman ini.', style: TextStyle(color: theme.colorScheme.onSurface))),
                            ]),
                          )
                        : Image.network(
                            item['media_url'].toString(),
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                  ),
                ],
              ],
            ),
          )).toList(),
        );
      },
    );
  }

  void _openLogin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    if (isHauntedNightActive(DateTime.now())) {
      return HauntedNightLanding(onLogin: () => _openLogin(context));
    }
    final features = <({IconData icon, String title, String detail, Color tint})>[
      (icon: Icons.calendar_month_rounded, title: 'Jadwal kegiatan', detail: 'Latihan, rapat, dan penampilan', tint: Color(0xFFE8F3EE)),
      (icon: Icons.fact_check_rounded, title: 'Absensi', detail: 'Pantau kehadiran latihan', tint: Color(0xFFEAF0FF)),
      (icon: Icons.account_balance_wallet_rounded, title: 'Uang kas', detail: 'Pembayaran dan transparansi kas', tint: Color(0xFFFFF1E4)),
      (icon: Icons.groups_rounded, title: 'Direktori anggota', detail: 'Kenali anggota dan pengurus', tint: Color(0xFFF1EAFE)),
      (icon: Icons.assignment_rounded, title: 'Program kerja', detail: 'Rencana, tugas, dan progres', tint: Color(0xFFE6F4F1)),
      (icon: Icons.campaign_rounded, title: 'Pengumuman', detail: 'Informasi resmi organisasi', tint: Color(0xFFFFF0F0)),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              child: Icon(Icons.music_note_rounded, color: theme.colorScheme.primary),
            ),
            SizedBox(width: 10),
            Text('Marawis SMPN 99'),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              tooltip: 'Masuk / akun',
              onPressed: () => _openLogin(context),
              icon: const Icon(Icons.person_outline_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 36),
              children: [
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF123F35), Color(0xFF167D68), Color(0xFF259B7C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -16,
                        top: -22,
                        child: Icon(Icons.graphic_eq_rounded, size: 150, color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: const Text(
                              'RUANG DIGITAL ORGANISASI',
                              style: TextStyle(color: Colors.white, fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Satu irama.\nSatu tujuan.\nSatu keluarga.',
                            style: TextStyle(color: Colors.white, fontSize: 32, height: 1.12, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Selamat datang di pusat informasi dan kegiatan Marawis SMPN 99 Jakarta.',
                            style: TextStyle(color: Colors.white70, height: 1.55, fontSize: 13),
                          ),
                          const SizedBox(height: 22),
                          FilledButton.icon(
                            onPressed: () => _openLogin(context),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF145B49),
                            ),
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: const Text('Masuk ke akun'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Text('Informasi Marawis untuk semua', style: theme.textTheme.titleLarge?.copyWith(fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text('Pengumuman yang ditujukan untuk publik bisa dibaca tanpa login.', style: theme.textTheme.bodyMedium?.copyWith(height: 1.5, fontSize: 13)),
                const SizedBox(height: 15),
                _publicAnnouncementsSection(),
                const SizedBox(height: 16),
                Text('Semua kebutuhan Marawis, dalam satu tempat',
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text('Pilih menu setelah masuk untuk melihat data dan aktivitas organisasi.',
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5, fontSize: 13)),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 760 ? 3 : constraints.maxWidth >= 500 ? 2 : 1;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: features.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 112,
                      ),
                      itemBuilder: (context, index) {
                        final item = features[index];
                        return Material(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            onTap: () => _openLogin(context),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: theme.dividerColor),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(color: dark ? theme.colorScheme.surfaceContainerHighest : item.tint, borderRadius: BorderRadius.circular(15)),
                                    child: Icon(item.icon, color: theme.colorScheme.primary),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 14)),
                                        const SizedBox(height: 5),
                                        Text(item.detail, style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.arrow_forward_ios_rounded, size: 14, color: theme.colorScheme.onSurfaceVariant),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, color: theme.colorScheme.primary, size: 25),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Akses data organisasi dilindungi. Silakan masuk menggunakan akun Google yang terdaftar.',
                          style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 12, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Center(
                  child: Text('MARAWIS SMPN 99 JAKARTA • 2026/2027',
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;
  Future<void> _signInWithGoogle(String role) async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    if (role == 'pengurus' || role == 'pembina') {
      await prefs.setString('marawis_pending_staff_role', role);
    } else {
      await prefs.remove('marawis_pending_staff_role');
    }
    try {
      final redirectUrl = kIsWeb ? Uri.base.toString() : authRedirectUrl;
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw const AuthException('Halaman login Google gagal dibuka. Coba lagi.');
      }
    } catch (error) {
      await prefs.remove('marawis_pending_staff_role');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memulai login: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _loginChoice({
    required String role,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 68,
      child: FilledButton(
        onPressed: _loading ? null : () => _signInWithGoogle(role),
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 17),
          elevation: 0,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 22),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: Colors.white70)),
                ],
              ),
            ),
            if (_loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            else
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_forward_rounded, size: 17),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        title: const Text('Akses Marawis'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF145B49), Color(0xFF167D68), Color(0xFF279B7A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(color: const Color(0xFF167D68).withValues(alpha: .16),
                          blurRadius: 26, offset: const Offset(0, 12)),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -14, top: -18,
                          child: Icon(Icons.graphic_eq_rounded, size: 130,
                            color: Colors.white.withValues(alpha: .09)),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: const Text('MARAWIS SMPN 99 JAKARTA',
                                style: TextStyle(color: Colors.white, fontSize: 9,
                                  fontWeight: FontWeight.w900, letterSpacing: 1.15)),
                            ),
                            const SizedBox(height: 28),
                            const Icon(Icons.music_note_rounded, color: Colors.white, size: 38),
                            const SizedBox(height: 12),
                            const Text('Satu irama.\nSatu tujuan.\nSatu keluarga.',
                              style: TextStyle(color: Colors.white, fontSize: 29,
                                height: 1.12, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                            const SizedBox(height: 12),
                            Text('Masuk untuk terhubung dengan seluruh aktivitas Marawis.',
                              style: TextStyle(color: Colors.white.withValues(alpha: .82),
                                fontSize: 12, height: 1.5)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: theme.dividerColor),
                      boxShadow: const [
                        BoxShadow(color: Color(0x080F513F), blurRadius: 22,
                          offset: Offset(0, 8)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Pilih jenis akses',
                          style: theme.textTheme.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -.3)),
                        const SizedBox(height: 7),
                        Text(
                          'Gunakan akun Google yang sudah terdaftar. Pengurus dan Pembina juga memerlukan verifikasi password kedua.',
                          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12, height: 1.55),
                        ),
                        const SizedBox(height: 22),
                        _loginChoice(
                          role: 'anggota',
                          title: 'Masuk sebagai Anggota',
                          subtitle: 'Akses kegiatan dan informasi anggota',
                          icon: Icons.groups_rounded,
                          color: const Color(0xFF167D68),
                        ),
                        const SizedBox(height: 12),
                        _loginChoice(
                          role: 'pengurus',
                          title: 'Masuk sebagai Pengurus',
                          subtitle: 'Dashboard pengelolaan organisasi',
                          icon: Icons.admin_panel_settings_rounded,
                          color: const Color(0xFF4268C5),
                        ),
                        const SizedBox(height: 12),
                        _loginChoice(
                          role: 'pembina',
                          title: 'Masuk sebagai Pembina',
                          subtitle: 'Akses pembina dan pemantauan',
                          icon: Icons.school_rounded,
                          color: const Color(0xFFB8752C),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_outlined, size: 14, color: Color(0xFF8A9990)),
                      SizedBox(width: 7),
                      Text('Akses aman untuk anggota terdaftar',
                        style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 10,
                          fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class StaffAccessScreen extends StatefulWidget {
  const StaffAccessScreen({super.key, required this.user, required this.role});

  final User user;
  final String role;

  @override
  State<StaffAccessScreen> createState() => _StaffAccessScreenState();
}

class _StaffAccessScreenState extends State<StaffAccessScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_password.text.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'marawis-staff-access',
        body: {'role': widget.role, 'password': _password.text},
      );
      if (response.status < 200 || response.status >= 300) {
        final data = response.data;
        final reason = data is Map ? data['error']?.toString() : null;
        throw Exception(reason ?? 'Verifikasi gagal. Coba lagi.');
      }
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('full_name, email, avatar_url, role')
          .eq('id', widget.user.id)
          .maybeSingle();
      if (profile == null) {
        throw Exception('Profil belum ditemukan setelah verifikasi.');
      }
      final verifiedRole = (profile['role'] ?? '').toString();
      if (verifiedRole != 'pengurus' && verifiedRole != 'pembina') {
        throw Exception('Role staf belum berhasil diperbarui. Coba lagi.');
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('marawis_pending_staff_role');
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => StaffWarningGate(
            user: widget.user,
            role: verifiedRole,
            profile: profile,
          ),
        ),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('marawis_pending_staff_role');
    await Supabase.instance.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final isPengurus = widget.role == 'pengurus';
    final title = isPengurus ? 'Verifikasi Pengurus' : 'Verifikasi Pembina';
    final color = isPengurus ? const Color(0xFF4268C5) : const Color(0xFFC47A25);
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(onPressed: _busy ? null : _cancel, child: const Text('Batal')),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(
                      isPengurus ? Icons.admin_panel_settings_rounded : Icons.school_rounded,
                      color: color,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  const Text(
                    'Masukkan password kedua yang hanya dibagikan kepada Pengurus dan Pembina Marawis.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF78877F), height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    enabled: !_busy,
                    onSubmitted: (_) => _verify(),
                    decoration: InputDecoration(
                      labelText: 'Password kedua',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _busy ? null : _verify,
                      style: FilledButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: _busy
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Verifikasi dan masuk', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveEventBanner extends StatefulWidget {
  const _LiveEventBanner();
  @override
  State<_LiveEventBanner> createState() => _LiveEventBannerState();
}

class _LiveEventBannerState extends State<_LiveEventBanner>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? event;
  Timer? timer;
  late final AnimationController motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    timer?.cancel();
    motion.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final row = await Supabase.instance.client
          .from('marawis_live_events')
          .select('is_active,event_title,event_message,effect_key')
          .eq('id', 1)
          .maybeSingle();
      if (mounted) setState(() => event = row);
    } catch (_) {
      // Keep the last known event visible during a temporary connection issue.
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = event;
    if (live == null || live['is_active'] != true) {
      return const SizedBox.shrink();
    }

    final key = (live['effect_key'] ?? 'spotlight').toString();
    final label = switch (key) {
      'giant_mode' => 'GIANT MODE',
      'gravity_mode' => 'GRAVITY MODE',
      'rainbow_mode' => 'RAINBOW MODE',
      'meteor_shower' => 'METEOR SHOWER',
      _ => 'ADMIN ABUSE EVENT',
    };
    final colors = key == 'rainbow_mode'
        ? const [Color(0xFF6B4CCB), Color(0xFFDA559B), Color(0xFF2786C7)]
        : key == 'meteor_shower'
            ? const [Color(0xFF101B3D), Color(0xFF344B78), Color(0xFF8B4A70)]
            : key == 'gravity_mode'
                ? const [Color(0xFF183D56), Color(0xFF286F83)]
                : const [Color(0xFF176B58), Color(0xFF35A887)];

    return AnimatedBuilder(
      animation: motion,
      builder: (context, child) {
        final shift = key == 'rainbow_mode' ? motion.value : 0.0;
        final glow = key == 'spotlight' ? 0.84 + motion.value * 0.16 : 1.0;
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1 + shift, -1),
              end: Alignment(1 - shift, 1),
              colors: colors,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: colors.first.withValues(alpha: 0.18 * glow),
                blurRadius: 18 + motion.value * 5,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              if (key == 'meteor_shower')
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: CustomPaint(painter: _MeteorShowerPainter(progress: motion.value)),
                    ),
                  ),
                ),
              Transform.rotate(
                angle: key == 'gravity_mode' ? (motion.value - .5) * .16 : 0,
                child: Transform.scale(
                  scale: key == 'giant_mode' ? 1.0 + motion.value * .22 : 1.0,
                  child: Row(
                    children: [
                      Icon(
                        key == 'giant_mode'
                            ? Icons.open_in_full_rounded
                            : key == 'gravity_mode'
                                ? Icons.public_rounded
                                : key == 'rainbow_mode'
                                    ? Icons.palette_rounded
                                    : Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: key == 'giant_mode' ? 38 : 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('LIVE • $label', style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
                            const SizedBox(height: 4),
                            Text((live['event_title'] ?? 'Admin Abuse Event').toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                            const SizedBox(height: 3),
                            Text((live['event_message'] ?? '').toString(), style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.4)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MeteorShowerPainter extends CustomPainter {
  const _MeteorShowerPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFE6B3).withValues(alpha: .78)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 7; i++) {
      final x = (size.width * ((i * .173 + .08) % 1));
      final y = ((progress + i * .19) % 1) * size.height;
      canvas.drawLine(Offset(x, y), Offset(x - 17, y + 24), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MeteorShowerPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.user,
    required this.role,
    required this.profile,
  });

  final User user;
  final String role;
  final Map<String, dynamic> profile;

  Future<void> _signOut(BuildContext context) async {
    final client = Supabase.instance.client;
    try {
      // Clear the pending staff-verification choice so it cannot affect
      // the next sign-in after this account has been logged out.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('marawis_pending_staff_role');

      // Explicitly end the local Supabase session (also works for web).
      await client.auth.signOut(scope: SignOutScope.local);

      if (!context.mounted) return;
      if (client.auth.currentSession != null) {
        throw const AuthException('Sesi akun masih aktif. Coba keluar sekali lagi.');
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal keluar: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openProfileEditor(BuildContext context) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(user: user, profile: profile),
      ),
    );
    if (updated == true && context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => _ProfileGate(user: user)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final metadata = user.userMetadata ?? <String, dynamic>{};
    final displayName = (profile['full_name'] ??
            metadata['full_name'] ??
            metadata['name'] ??
            user.email?.split('@').first ??
            'Anggota')
        .toString();
    final avatarUrl = (profile['avatar_url'] ?? metadata['avatar_url'])?.toString();
    final isFounder = user.id == developerAccountId;
    final roleLabel = isFounder
        ? 'Founder'
        : role == 'pengurus'
            ? 'Pengurus'
            : role == 'pembina'
                ? 'Pembina'
                : 'Anggota';
    final isAdmin = role == 'pengurus' || role == 'pembina';
    final haunted = isHauntedNightActive(DateTime.now());
    final dental = DateTime.now().isBefore(DateTime(2026, 12, 1));
    const panel = Color(0xFF102B3C);
    const gold = Color(0xFF75DCE5);
    return Scaffold(
      backgroundColor: haunted ? const Color(0xFF071522) : dental ? const Color(0xFFF0F8FA) : const Color(0xFFF6F9F7),
      appBar: AppBar(
        backgroundColor: haunted ? const Color(0xFF071522) : dental ? const Color(0xFFF0F8FA) : const Color(0xFFF6F9F7),
        foregroundColor: haunted ? const Color(0xFFDDF0F4) : dental ? const Color(0xFF195A68) : const Color(0xFF193B30),
        elevation: 0,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: haunted ? const Color(0xFF16475A) : dental ? const Color(0xFFDDF2F4) : const Color(0xFFE3F2EC),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(Icons.graphic_eq_rounded, color: haunted ? gold : dental ? const Color(0xFF16758A) : const Color(0xFF167D68), size: 22),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('MARAWIS', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                Text('SMPN 99 JAKARTA', style: TextStyle(fontSize: 9, letterSpacing: 1.35, fontWeight: FontWeight.w700, color: Color(0xFF84938A))),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => NotificationsScreen(role: role))),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          PopupMenuButton<String>(
            tooltip: 'Akun',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'profile') _openProfileEditor(context);
              if (value == 'logout') _signOut(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'profile', child: ListTile(leading: Icon(Icons.manage_accounts_outlined), title: Text('Edit profil'), contentPadding: EdgeInsets.zero)),
              PopupMenuItem(value: 'logout', child: ListTile(leading: Icon(Icons.logout_rounded), title: Text('Keluar akun'), contentPadding: EdgeInsets.zero)),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
              children: [
                _LatestEmergencyBanner(role: role),
                _LatestAnnouncementBanner(role: role),
                const _LiveEventBanner(),
                if (haunted) ...[
                  const SizedBox(height: 12),
                  _HauntedDashboardHero(
                    displayName: displayName,
                    roleLabel: roleLabel,
                    onEnter: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => HauntedEventHub(playerName: displayName))),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    gradient: haunted
                        ? const LinearGradient(colors: [Color(0xFF102B3C), Color(0xFF16475A)])
                        : dental ? const LinearGradient(colors: [Color(0xFF126B83), Color(0xFF27A6B4), Color(0xFF70CFCB)])
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF145B49), Color(0xFF167D68), Color(0xFF279579)],
                          ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: haunted ? const [] : const [
                      BoxShadow(color: Color(0x20167D68), blurRadius: 24, offset: Offset(0, 10)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: .65), width: 1.5),
                        ),
                        child: CircleAvatar(
                          radius: 27,
                          backgroundColor: Colors.white.withValues(alpha: .18),
                          backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                          child: avatarUrl == null || avatarUrl.isEmpty
                              ? const Icon(Icons.person_rounded, color: Colors.white, size: 27)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('MARAWIS MEMBER SPACE  •  $roleLabel'.toUpperCase(),
                              style: TextStyle(color: dental ? const Color(0xFFC9F5F4) : const Color(0xFFD6F3E6), fontSize: 9, letterSpacing: 1.05, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 6),
                            Text('Halo, $displayName',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.55)),
                            const SizedBox(height: 4),
                            Text(user.email ?? 'Selamat datang kembali',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: dental ? const Color(0xFFD9F3F4) : const Color(0xFFD4E9DF), fontSize: 11)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.verified_rounded, color: Color(0xFFC9F1DD), size: 23),
                    ],
                  ),
                ),
                if (isFounder) ...[
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => FounderAuthorityScreen(user: user)),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF29251D), Color(0xFF594629), Color(0xFF252334)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFD6AD55).withValues(alpha: .75)),
                          boxShadow: const [BoxShadow(color: Color(0x1FD6AD55), blurRadius: 18, offset: Offset(0, 7))],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.workspace_premium_rounded, color: Color(0xFFE2BD68), size: 29),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('FOUNDER AUTHORITY', style: TextStyle(color: Color(0xFFE2BD68), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                                  SizedBox(height: 3),
                                  Text('Buka Founder Command Center', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                                  SizedBox(height: 2),
                                  Text('Identitas eksklusif dan pusat kendali Developer', style: TextStyle(color: Colors.white70, fontSize: 10)),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFE2BD68), size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                if (isAdmin) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: haunted ? const Color(0xFF173B4B) : dental ? const Color(0xFFE1F3F5) : const Color(0xFFEDF2FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      const Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF4268C5), size: 19),
                      const SizedBox(width: 9),
                      Expanded(child: Text('Mode Admin aktif · Pengurus dan Pembina memiliki akses setara.',
                        style: TextStyle(color: haunted ? const Color(0xFFDDF7FA) : dental ? const Color(0xFF17677A) : const Color(0xFF35549A), fontSize: 11, fontWeight: FontWeight.w700))),
                    ]),
                  ),
                ],
                const SizedBox(height: 30),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: _SectionHeading(
                      title: haunted ? 'RAINY SEASON HUB' : dental ? 'ABBAS DENTAL EVENT' : 'Ruang aktivitas',
                      subtitle: haunted ? 'Tantangan spesial Marawis musim hujan.' : dental ? 'Jelajahi dunia dental spesial Marawis.' : 'Akses cepat ke aktivitas dan kebutuhan organisasi.',
                    )),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: haunted ? const Color(0xFF16475A) : dental ? const Color(0xFFDDF2F4) : const Color(0xFFE7F4EE),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text('MENU UTAMA', style: TextStyle(fontSize: 8, letterSpacing: .8, fontWeight: FontWeight.w900, color: haunted ? gold : const Color(0xFF167D68))),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Builder(
                  builder: (context) {
                    final cards = <Widget>[
                      _MenuCard(icon: Icons.account_balance_wallet_rounded, title: 'Uang kas', subtitle: 'Pembayaran & riwayat', color: const Color(0xFFE7F4EE), iconColor: const Color(0xFF167D68), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CashScreen(role: role)))),
                      _MenuCard(icon: Icons.fact_check_rounded, title: 'Absensi', subtitle: 'Kehadiran latihan', color: const Color(0xFFEAF0FF), iconColor: const Color(0xFF4B6FCB), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AttendanceScreen(role: role)))),
                      _MenuCard(icon: Icons.event_note_rounded, title: 'Jadwal', subtitle: 'Latihan & kegiatan', color: const Color(0xFFE7F4EE), iconColor: const Color(0xFF167D68), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivitiesScreen(role: role)))),
                      _MenuCard(icon: Icons.groups_rounded, title: 'Anggota', subtitle: 'Data & profil anggota', color: const Color(0xFFFFF2E3), iconColor: const Color(0xFFC47A25), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MembersScreen(role: role)))),
                    ];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 760 ? 2 : 1;
                        final cardWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final card in cards)
                              SizedBox(width: cardWidth, height: 82, child: card),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 28),
                _SectionHeading(title: 'Komunitas & pengembangan', subtitle: 'Program, kolaborasi, dan pengembangan anggota.'),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cards = <Widget>[
                      _MenuCard(icon: Icons.leaderboard_rounded, title: 'Peringkat', subtitle: 'Keaktifan & kedisiplinan', color: const Color(0xFFF2EAFE), iconColor: const Color(0xFF8458BD), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaderboardScreen(role: role)))),
                      _MenuCard(icon: Icons.assignment_turned_in_rounded, title: 'Program kerja', subtitle: 'Rencana & pelaksanaan', color: const Color(0xFFE7F4EE), iconColor: const Color(0xFF167D68), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkProgramsScreen(role: role)))),
                      _MenuCard(icon: Icons.account_tree_rounded, title: 'Divisi & Struktur Organisasi', subtitle: 'Kenali empat divisi Marawis 26/27', color: const Color(0xFFEAF4EF), iconColor: const Color(0xFF167D68), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DivisionsScreen()))),
                      _MenuCard(icon: Icons.forum_rounded, title: 'Komunitas', subtitle: 'Kotak saran, Quiz & Game', color: const Color(0xFFEAF4EF), iconColor: const Color(0xFF167D68), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CommunityHubScreen(role: role)))),
                      _MenuCard(icon: Icons.how_to_vote_rounded, title: 'Voting Digital', subtitle: 'Berikan suara & lihat hasil', color: const Color(0xFFEAF0FF), iconColor: const Color(0xFF4268C5), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VotingScreen(role: role)))),
                      _MenuCard(icon: Icons.auto_awesome_rounded, title: 'Marawis Smart', subtitle: 'AI, Challenge, Reminder & Badge', color: const Color(0xFFEAF0FF), iconColor: const Color(0xFF4268C5), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MarawisSmartScreen(role: role)))),
                      _MenuCard(icon: Icons.photo_library_rounded, title: 'Karya & Testimoni', subtitle: 'Buat laporan & kirim kesan acara', color: const Color(0xFFFFF0E4), iconColor: const Color(0xFFE97824), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MemberExtrasScreen(role: role, userId: user.id, displayName: displayName)))),
                      _MenuCard(icon: Icons.badge_rounded, title: 'Kartu Identitas', subtitle: 'Kartu anggota dengan QR', color: const Color(0xFFFFF2E3), iconColor: const Color(0xFFC47A25), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MemberCardsScreen(role: role)))),
                      _MenuCard(icon: Icons.workspace_premium_rounded, title: 'Certificate Center', subtitle: 'Sertifikat & pencapaian anggota', color: const Color(0xFFFFF4D8), iconColor: const Color(0xFFB78A32), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CertificateCenterScreen(role: role, userId: user.id)))),
                    ];
                    final columns = constraints.maxWidth >= 760 ? 2 : 1;
                    final cardWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [for (final card in cards) SizedBox(width: cardWidth, height: 82, child: card)],
                    );
                  },
                ),
                if (isAdmin) ...[
                  const SizedBox(height: 28),
                  _SectionHeading(title: 'Pusat pengelolaan', subtitle: 'Perangkat kerja khusus Pengurus dan Pembina.'),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cards = <Widget>[
                      if (user.id == developerAccountId)
                        _MenuCard(
                          icon: Icons.admin_panel_settings_rounded,
                          title: 'Developer Control',
                          subtitle: 'Kelola pemblokiran akun',
                          color: const Color(0xFFFFE9E7),
                          iconColor: const Color(0xFFB33A32),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DeveloperControlScreen(user: user),
                            ),
                          ),
                        ),
                        _MenuCard(icon: Icons.qr_code_scanner_rounded, title: 'Check-in kegiatan', subtitle: 'Scan QR untuk presensi', color: const Color(0xFFE7F4EE), iconColor: const Color(0xFF167D68), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => QrCheckinScreen(role: role)))),
                        _MenuCard(icon: Icons.analytics_rounded, title: 'Statistik & laporan', subtitle: 'Kehadiran, kas & PDF', color: const Color(0xFFEAF0FF), iconColor: const Color(0xFF4268C5), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OrganizationInsightsScreen()))),
                        _MenuCard(icon: Icons.admin_panel_settings_rounded, title: 'Pusat Pengurus', subtitle: 'Kelola kegiatan & anggota', color: const Color(0xFFEAF0FF), iconColor: const Color(0xFF4268C5), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ManagementHubScreen(role: role)))),
                        
                      ];
                      final columns = constraints.maxWidth >= 760 ? 2 : 1;
                      final cardWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [for (final card in cards) SizedBox(width: cardWidth, height: 82, child: card)],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 28),
                _SectionHeading(title: 'Informasi organisasi', subtitle: 'Pengumuman dan kabar terbaru Marawis.'),
                const SizedBox(height: 14),
                Material(
                  color: haunted ? panel : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AnnouncementsScreen(role: role))),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: haunted ? const Color(0xFF28586C) : const Color(0xFFE5EDE8)),
                      ),
                      child: Row(children: [
                        Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFFE7F4EE), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.campaign_rounded, color: Color(0xFF167D68))),
                        const SizedBox(width: 13),
                        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Pusat pengumuman', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                          SizedBox(height: 4),
                          Text('Baca informasi resmi dan pembaruan organisasi.', style: TextStyle(color: Color(0xFF849188), fontSize: 11, height: 1.4)),
                        ])),
                        const Icon(Icons.arrow_forward_rounded, color: Color(0xFF167D68)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                const Center(child: Text('MARAWIS SMPN 99 JAKARTA  •  2026/2027', style: TextStyle(color: Color(0xFF9AA69F), fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w800))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HauntedDashboardHero extends StatelessWidget {
  const _HauntedDashboardHero({required this.displayName, required this.roleLabel, required this.onEnter});
  final String displayName;
  final String roleLabel;
  final VoidCallback onEnter;
  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFDDF7FA);
    const gold = Color(0xFF75DCE5);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF123D52), Color(0xFF0D2B3D), Color(0xFF081B2A)]),
        border: Border.all(color: const Color(0xFF2D7185), width: 1.1),
        boxShadow: const [BoxShadow(color: Color(0x553EC6D9), blurRadius: 26, offset: Offset(0, 10))],
      ),
      child: Stack(children: [
        Positioned(right: -12, top: -20, child: Icon(Icons.water_drop_rounded, size: 132, color: Colors.white.withValues(alpha: .045))),
        Positioned(right: 10, bottom: 8, child: Text('💧', style: TextStyle(fontSize: 74, color: Colors.white.withValues(alpha: .85)))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7), decoration: BoxDecoration(color: const Color(0xFF16475A).withValues(alpha: .65), borderRadius: BorderRadius.circular(30), border: Border.all(color: const Color(0xFF397F91))), child: const Text('✦  MARAWIS SPECIAL EVENT 2026', style: TextStyle(color: Color(0xFFB6F3F5), fontSize: 9, letterSpacing: 1.25, fontWeight: FontWeight.w900))),
          const SizedBox(height: 18),
          const Text('THE RAIN\\nHAS A RHYTHM', style: TextStyle(color: cream, fontSize: 38, height: .98, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 9),
          const Text('THE RAIN HAS A RHYTHM.', style: TextStyle(color: gold, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Text('Selamat datang, $displayName. Gerbang event sudah terbuka. Siapkan dirimu untuk tantangan spesial Marawis!', style: const TextStyle(color: Color(0xFFC5E0E8), fontSize: 12, height: 1.5)),
          const SizedBox(height: 17),
          Row(children: [const Icon(Icons.calendar_month_rounded, size: 15, color: gold), const SizedBox(width: 7), const Text('RAINY SEASON  •  NOVEMBER 2026', style: TextStyle(color: Color(0xFFB6F3F5), fontSize: 10, letterSpacing: .8, fontWeight: FontWeight.w800)), const Spacer(), Text(roleLabel.toUpperCase(), style: const TextStyle(color: Color(0xFFBFAFC6), fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w800))]),
          const SizedBox(height: 19),
          SizedBox(width: double.infinity, height: 49, child: FilledButton.icon(onPressed: onEnter, style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: const Color(0xFF082331), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), icon: const Icon(Icons.flash_on_rounded, size: 19), label: const Text('ENTER THE EVENT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1)))),
        ]),
      ]),
    );
  }
}

class _DraggableMarwi extends StatefulWidget {
  const _DraggableMarwi({required this.displayName, required this.onTap});
  final String displayName;
  final VoidCallback onTap;
  @override
  State<_DraggableMarwi> createState() => _DraggableMarwiState();
}

class _DraggableMarwiState extends State<_DraggableMarwi> {
  Offset? _position;
  Timer? _typingTimer;
  String _typedGreeting = '';
  late String _fullGreeting;

  @override
  void initState() {
    super.initState();
    _startGreeting();
  }

  @override
  void didUpdateWidget(covariant _DraggableMarwi oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.displayName != widget.displayName) _startGreeting();
  }

  void _startGreeting() {
    _typingTimer?.cancel();
    _fullGreeting = 'Assalamualaikum, ${widget.displayName}! Gimana kabar antum hari ini, sehat?';
    _typedGreeting = '';
    var index = 0;
    _typingTimer = Timer.periodic(const Duration(milliseconds: 38), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (index >= _fullGreeting.length) {
        timer.cancel();
        return;
      }
      setState(() {
        index++;
        _typedGreeting = _fullGreeting.substring(0, index);
      });
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const itemWidth = 224.0;
      const itemHeight = 174.0;
      final maxLeft = (constraints.maxWidth - itemWidth).clamp(0.0, double.infinity).toDouble();
      final maxTop = (constraints.maxHeight - itemHeight).clamp(0.0, double.infinity).toDouble();
      final current = _position ?? Offset(maxLeft - 2, (maxTop - 8).clamp(0.0, double.infinity).toDouble());
      return Stack(children: [
        Positioned(
          left: current.dx.clamp(0.0, maxLeft).toDouble(),
          top: current.dy.clamp(0.0, maxTop).toDouble(),
          child: GestureDetector(
            onPanUpdate: (details) => setState(() {
              _position = Offset(
                (current.dx + details.delta.dx).clamp(0.0, maxLeft).toDouble(),
                (current.dy + details.delta.dy).clamp(0.0, maxTop).toDouble(),
              );
            }),
            child: SizedBox(
              width: itemWidth,
              height: itemHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: 4,
                    child: AnimatedOpacity(
                      opacity: _typedGreeting.isEmpty ? 0 : 1,
                      duration: const Duration(milliseconds: 220),
                      child: Container(
                        width: 166,
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFB9DED1)),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.13), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text("MA'RWI", style: TextStyle(color: Color(0xFF167D68), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                            const SizedBox(height: 3),
                            Text(
                              _typedGreeting.isEmpty ? ' ' : '$_typedGreeting${_typedGreeting.length < _fullGreeting.length ? '▍' : ''}',
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF263B34), fontSize: 11, height: 1.28, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: widget.onTap,
                      child: SizedBox(
                        width: 116,
                        height: 132,
                        child: Image.network(
                          'https://i.ibb.co.com/GB2PJx2/file-000000002fdc82118b577ca6c4e2ba94.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, error, ___) {
                            debugPrint('Ma\'rwi image failed to load: $error');
                            return const Icon(Icons.image_not_supported_outlined, size: 42, color: Color(0xFF167D68));
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ]);
    },
  );
}

class _LatestEmergencyBanner extends StatefulWidget {
  const _LatestEmergencyBanner({required this.role});
  final String role;
  @override State<_LatestEmergencyBanner> createState() => _LatestEmergencyBannerState();
}
class _LatestEmergencyBannerState extends State<_LatestEmergencyBanner> {
  Future<List<Map<String,dynamic>>> _load() async {
    final rows=await Supabase.instance.client.from('marawis_emergency_announcements').select().eq('is_active',true).order('created_at',ascending:false);
    return List<Map<String,dynamic>>.from(rows).where((row) {
      final audience=(row['audience']??'all').toString();
      return audience=='all' || (audience=='anggota' && widget.role=='anggota') || (audience=='admin' && (widget.role=='pengurus'||widget.role=='pembina'));
    }).toList();
  }
  @override Widget build(BuildContext context) => FutureBuilder<List<Map<String,dynamic>>>(future:_load(),builder:(context,snapshot) {
    if(!snapshot.hasData || snapshot.data!.isEmpty) return const SizedBox.shrink();
    final row=snapshot.data!.first;
    return Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xFFFFEEEE),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFFF3CACA))),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Icon(Icons.warning_amber_rounded,color:Color(0xFFB3261E),size:25),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('PENGUMUMAN DARURAT',style:TextStyle(color:Color(0xFFB3261E),fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1)),
        const SizedBox(height:5),Text((row['title']??'Informasi penting').toString(),style:const TextStyle(fontWeight:FontWeight.w900,color:Color(0xFF70201C))),
        const SizedBox(height:4),Text((row['body']??'').toString(),style:const TextStyle(color:Color(0xFF70201C),fontSize:12,height:1.45)),
      ])),
    ]));
  });
}

class _LatestAnnouncementBanner extends StatefulWidget {
  const _LatestAnnouncementBanner({required this.role});

  final String role;

  @override
  State<_LatestAnnouncementBanner> createState() =>
      _LatestAnnouncementBannerState();
}

class _LatestAnnouncementBannerState
    extends State<_LatestAnnouncementBanner> {
  Timer? _refreshTimer;
  Map<String, dynamic>? _announcement;

  bool get _isAdmin =>
      widget.role == 'pengurus' || widget.role == 'pembina';

  @override
  void initState() {
    super.initState();
    _loadLatestAnnouncement();
    // Poll so updates appear even if Supabase Realtime is not enabled.
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadLatestAnnouncement(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLatestAnnouncement() async {
    try {
      final rows = await Supabase.instance.client
          .from('announcements')
          .select('id,title,body,audience,is_published,created_at,updated_at,media_url,media_type')
          .eq('is_published', true)
          .order('updated_at', ascending: false)
          .limit(30);

      final now = DateTime.now().toUtc();
      final cutoff = now.subtract(const Duration(hours: 24));
      Map<String, dynamic>? latest;

      for (final raw in rows) {
        final item = Map<String, dynamic>.from(raw);
        final audience = (item['audience'] ?? 'all').toString();
        final visibleToRole = audience == 'all' ||
            (audience == 'anggota' && widget.role == 'anggota') ||
            (audience == 'admin' && _isAdmin);
        if (!visibleToRole) continue;

        final timestamp = DateTime.tryParse(
          (item['updated_at'] ?? item['created_at'] ?? '').toString(),
        )?.toUtc();
        if (timestamp == null ||
            timestamp.isBefore(cutoff) ||
            timestamp.isAfter(now.add(const Duration(minutes: 1)))) {
          continue;
        }
        latest = item;
        break;
      }

      if (!mounted) return;
      setState(() => _announcement = latest);
    } catch (_) {
      // Keep the current banner visible if a temporary refresh fails.
    }
  }

  String _timeLabel(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (date == null) return 'Baru saja';
    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return 'Baru saja';
    if (difference.inHours < 1) return '${difference.inMinutes} menit lalu';
    if (difference.inHours < 24) return '${difference.inHours} jam lalu';
    return 'Hari ini';
  }

  @override
  Widget build(BuildContext context) {
    final item = _announcement;
    if (item == null) return const SizedBox.shrink();

    final timestamp = item['updated_at'] ?? item['created_at'];
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AnnouncementsScreen(role: widget.role),
          ),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.campaign_rounded,
                      color: Color(0xFF167D68), size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'INFORMASI TERBARU',
                      style: TextStyle(
                        color: Color(0xFF167D68),
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    _timeLabel(timestamp),
                    style: const TextStyle(
                      color: Color(0xFF718078),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                (item['title'] ?? 'Pengumuman').toString(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (item['body'] ?? '').toString(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              if (item['media_url'] != null) ...[
                const SizedBox(height: 10),
                if ((item['media_type'] ?? 'image') == 'video')
                  const Row(
                    children: [
                      Icon(Icons.play_circle_outline_rounded,
                          color: Color(0xFF167D68), size: 18),
                      SizedBox(width: 6),
                      Text('Video terlampir — buka informasi untuk menonton',
                          style: TextStyle(
                            color: Color(0xFF167D68),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          )),
                    ],
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      item['media_url'].toString(),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Lihat informasi',
                    style: TextStyle(
                      color: Color(0xFF167D68),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 5),
                  Icon(Icons.arrow_forward_rounded,
                      color: Color(0xFF167D68), size: 15),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final haunted = isHauntedNightActive(DateTime.now());
    final dental = DateTime.now().isBefore(DateTime(2026, 12, 1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: haunted ? const Color(0xFFDDF7FA) : dental ? const Color(0xFF17677A) : null, letterSpacing: haunted ? 1.1 : dental ? .15 : 0)),
        const SizedBox(height: 4),
        Text(subtitle, style: TextStyle(color: haunted ? const Color(0xFFBCAFC4) : dental ? const Color(0xFF6B929B) : Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
      ],
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final haunted = isHauntedNightActive(DateTime.now());
    final dental = DateTime.now().isBefore(DateTime(2026, 12, 1));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: haunted ? const Color(0xFF102B3C) : dental ? const Color(0xFFFBFEFE) : Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: haunted ? const Color(0xFF28586C) : dental ? const Color(0xFFD7E9EC) : Theme.of(context).dividerColor),
            boxShadow: haunted ? const [] : dental ? const [BoxShadow(color: Color(0x1016869A), blurRadius: 17, offset: Offset(0, 5))] : const [
              BoxShadow(color: Color(0x070F513F), blurRadius: 15, offset: Offset(0, 5)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: dental ? const Color(0xFFE2F4F5) : isDark ? const Color(0xFF2B433B) : color, borderRadius: BorderRadius.circular(15)),
                child: Icon(icon, color: dental ? const Color(0xFF16869A) : iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: haunted ? const Color(0xFFDDF7FA) : dental ? const Color(0xFF195A68) : Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 4),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: haunted ? const Color(0xFFB5CED7) : dental ? const Color(0xFF72929A) : Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: haunted ? const Color(0xFF16475A) : dental ? const Color(0xFFE7F5F6) : (isDark ? const Color(0xFF30443D) : const Color(0xFFF0F6F2)),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_forward_rounded, size: 15,
                  color: haunted ? const Color(0xFF75DCE5) : dental ? const Color(0xFF16869A) : const Color(0xFF167D68)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class BannedAccountScreen extends StatefulWidget {
  const BannedAccountScreen({super.key, required this.reason});
  final String reason;
  @override
  State<BannedAccountScreen> createState() => _BannedAccountScreenState();
}

class _BannedAccountScreenState extends State<BannedAccountScreen> {
  final _message = TextEditingController();
  bool _loading = true, _sending = false;
  Map<String, dynamic>? _appeal;
  String? _error;

  @override
  void initState() { super.initState(); _loadAppeal(); }
  @override
  void dispose() { _message.dispose(); super.dispose(); }

  Future<void> _loadAppeal() async {
    try {
      final row = await Supabase.instance.client.from('account_appeals')
        .select('id,message,status,review_note,created_at,reviewed_at')
        .eq('user_id', Supabase.instance.client.auth.currentUser!.id)
        .order('created_at', ascending: false).limit(1).maybeSingle();
      if (!mounted) return;
      setState(() { _appeal = row; _error = null; });
    } catch (e) { if (mounted) setState(() => _error = e.toString()); }
    finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _submitAppeal() async {
    final text = _message.text.trim();
    if (text.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Jelaskan pengajuan minimal 10 karakter.')));
      return;
    }
    setState(() => _sending = true);
    try {
      await Supabase.instance.client.from('account_appeals').insert({
        'user_id': Supabase.instance.client.auth.currentUser!.id,
        'message': text,
      });
      _message.clear();
      await _loadAppeal();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengajuan peninjauan berhasil dikirim ke Developer.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pengajuan gagal: $e')));
    } finally { if (mounted) setState(() => _sending = false); }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _appeal?['status'] == 'pending';
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F7),
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFF0D9D6))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Icon(Icons.gpp_bad_rounded, color: Color(0xFFB33A32), size: 54),
            const SizedBox(height: 14),
            const Text('AKUN ANDA TELAH DIBLOKIR', textAlign: TextAlign.center, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF9F302A))),
            const SizedBox(height: 10),
            const Text('Akun ini tidak dapat mengakses fitur Marawis selama pemblokiran aktif. Jika merasa keputusan ini keliru, Anda dapat mengajukan peninjauan kepada Developer.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF52645A), height: 1.5, fontSize: 13)),
            const SizedBox(height: 18),
            const Text('ALASAN PEMBLOKIRAN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF9F514A))),
            const SizedBox(height: 6),
            Text(widget.reason, style: const TextStyle(color: Color(0xFF5D514F), height: 1.5)),
            const Divider(height: 28),
            if (_loading) const Center(child: CircularProgressIndicator())
            else if (_error != null) Text('Status banding belum dapat dimuat: $_error')
            else if (_appeal != null) ...[
              Text('STATUS PENGAJUAN: ${(_appeal!['status'] ?? '').toString().toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF167D68))),
              const SizedBox(height: 8),
              Text(_appeal!['message'].toString(), style: const TextStyle(height: 1.4)),
              if ((_appeal!['review_note'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('Catatan Developer: ${_appeal!['review_note']}', style: const TextStyle(color: Color(0xFF52645A))),
              ],
              if (pending) const Padding(padding: EdgeInsets.only(top: 10), child: Text('Pengajuan sedang menunggu pemeriksaan Developer. Akun tetap diblokir selama proses ini.', style: TextStyle(fontSize: 12, color: Color(0xFF8A641B)))),
              if (!pending && _appeal!['status'] == 'rejected') const Padding(padding: EdgeInsets.only(top: 10), child: Text('Pengajuan ditolak. Pemblokiran tetap aktif.', style: TextStyle(fontSize: 12, color: Color(0xFFB33A32)))),
            ] else ...[
              const Text('AJUKAN PENINJAUAN', style: TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              TextField(controller: _message, minLines: 3, maxLines: 6, decoration: const InputDecoration(hintText: 'Jelaskan mengapa akun Anda perlu ditinjau kembali...', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              FilledButton(onPressed: _sending ? null : _submitAppeal, child: Text(_sending ? 'Mengirim...' : 'Ajukan Peninjauan')),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(onPressed: _loadAppeal, icon: const Icon(Icons.refresh), label: const Text('Perbarui status')),
            TextButton.icon(onPressed: () async { await Supabase.instance.client.auth.signOut(); }, icon: const Icon(Icons.logout), label: const Text('Keluar akun')),
          ]),
        )),
      ))),
    );
  }
}

class StaffWarningGate extends StatefulWidget {
  const StaffWarningGate({super.key,required this.user,required this.role,required this.profile});
  final User user;
  final String role;
  final Map<String,dynamic> profile;
  @override State<StaffWarningGate> createState()=>_StaffWarningGateState();
}
class _StaffWarningGateState extends State<StaffWarningGate>{
  Map<String,dynamic>? letter;
  String? letterTable;
  bool loading=true, saving=false;
  String? error;
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    try{
      final client=Supabase.instance.client;
      // SP dapat diterbitkan melalui modul anggota maupun modul pengurus.
      // Periksa kedua tabel untuk semua role agar tidak ada SP yang terlewat.
      final memberRow=await client.from('member_warning_letters')
        .select('id,letter_number,title,body,absence_count,issued_at')
        .eq('member_id',widget.user.id).isFilter('read_at',null).isFilter('revoked_at',null)
        .order('issued_at',ascending:false).limit(1).maybeSingle();
      final staffRow=await client.from('staff_warning_letters')
        .select('id,letter_number,title,body,absence_count,issued_at')
        .eq('staff_id',widget.user.id).isFilter('read_at',null).isFilter('revoked_at',null)
        .order('issued_at',ascending:false).limit(1).maybeSingle();
      Map<String,dynamic>? selected;
      String? selectedTable;
      if(memberRow!=null && staffRow!=null){
        final memberDate=DateTime.tryParse(memberRow['issued_at']?.toString()??'')??DateTime(1970);
        final staffDate=DateTime.tryParse(staffRow['issued_at']?.toString()??'')??DateTime(1970);
        if(memberDate.isAfter(staffDate)){selected=memberRow;selectedTable='member_warning_letters';}
        else{selected=staffRow;selectedTable='staff_warning_letters';}
      }else if(memberRow!=null){selected=memberRow;selectedTable='member_warning_letters';}
      else if(staffRow!=null){selected=staffRow;selectedTable='staff_warning_letters';}
      if(!mounted)return;
      setState(() { letter=selected; letterTable=selectedTable; });
    }catch(e){if(!mounted)return;setState(()=>error='Surat belum dapat diperiksa: $e');}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> _acknowledge() async {
    if(letter==null || letterTable==null)return;setState(()=>saving=true);
    try{
      await Supabase.instance.client.from(letterTable!).update({'read_at':DateTime.now().toUtc().toIso8601String()}).eq('id',letter!['id']).isFilter('read_at',null);
      if(mounted)setState(() { letter=null; letterTable=null; });
      await _loadNextIfAny();
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Gagal mengonfirmasi: $e')));}
    finally{if(mounted)setState(()=>saving=false);}
  }
  Future<void> _loadNextIfAny() async {
    if(!mounted)return;
    setState(()=>loading=true);
    await _load();
  }
  @override Widget build(BuildContext context){
    if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));
    if(error!=null)return Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.error_outline_rounded,size:42),const SizedBox(height:12),Text(error!,textAlign:TextAlign.center),const SizedBox(height:14),FilledButton(onPressed:(){setState(()=>loading=true);_load();},child:const Text('Coba lagi'))]))));
    if(letter==null)return CertificateWelcomeGate(userId:widget.user.id,homeBuilder:()=>HomeScreen(user:widget.user,role:widget.role,profile:widget.profile));
    final date=DateTime.tryParse(letter!['issued_at']?.toString()??'')?.toLocal();
    final dateText=date==null?'': '${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')}/${date.year}';
    return Scaffold(backgroundColor:const Color(0xFFF6F9F7),body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:650),child:ListView(padding:const EdgeInsets.all(22),shrinkWrap:true,children:[
      const SizedBox(height:20),Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(24),border:Border.all(color:const Color(0xFFE4ECE7)),boxShadow:const [BoxShadow(color:Color(0x12000000),blurRadius:22,offset:Offset(0,8))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Center(child:Icon(Icons.mark_email_unread_rounded,size:42,color:Color(0xFFB7791F))),const SizedBox(height:14),
        const Center(child:Text('MARAWIS SMPN 99 JAKARTA',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.1,color:Color(0xFF167D68)))),
        const SizedBox(height:18),const Center(child:Text('SURAT PERINGATAN',style:TextStyle(fontSize:21,fontWeight:FontWeight.w900,color:Color(0xFF193B30)))),
        const SizedBox(height:5),Center(child:Text(letter!['letter_number'].toString(),style:const TextStyle(color:Color(0xFF829087),fontSize:11))),
        const Divider(height:30),
        Text('Kepada: ${widget.profile['full_name']??(widget.role == 'anggota' ? 'Anggota' : 'Pengurus')}',style:const TextStyle(fontWeight:FontWeight.w800)),
        Text('Tanggal: $dateText',style:const TextStyle(color:Color(0xFF829087),fontSize:12)),
        const SizedBox(height:18),Text(letter!['body'].toString(),style:const TextStyle(height:1.6,fontSize:14)),
        const SizedBox(height:16),Text('Catatan absensi: ${letter!['absence_count']} kali Alpa.',style:const TextStyle(fontWeight:FontWeight.w700,color:Color(0xFF9A5B13))),
        const Divider(height:30),const Text('Surat ini diterbitkan oleh Ketua/Pembina Marawis. Silakan baca dan konfirmasi penerimaan surat ini.',style:TextStyle(color:Color(0xFF68786F),height:1.5,fontSize:12)),
        const SizedBox(height:18),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:saving?null:_acknowledge,icon:const Icon(Icons.check_circle_outline_rounded),label:Text(saving?'Menyimpan...':'Saya telah membaca SP'))),
      ]))
    ])))));
  }
}

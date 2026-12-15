import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'screens/admin_dashboard.dart';
import 'screens/intern_dashboard.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';

/// Deep blue used across the app (app bar, buttons, links).
const Color kPrimaryColor = Color(0xFF0D47A1);

Future<void> main() async {
  // Required before Firebase can be used.
  WidgetsFlutterBinding.ensureInitialized();

  // Reads google-services.json (Android) / GoogleService-Info.plist (iOS).
  await Firebase.initializeApp();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // AuthService is a plain class, so a normal Provider is enough.
        Provider<AuthService>(create: (_) => AuthService()),

        // FirestoreService needs AuthService, so it is built with a
        // ProxyProvider that depends on the AuthService above.
        ProxyProvider<AuthService, FirestoreService>(
          update: (_, auth, __) => FirestoreService(auth),
        ),
      ],
      child: MaterialApp(
        title: 'Intern Management System',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: kPrimaryColor,
            primary: kPrimaryColor,
          ),
          scaffoldBackgroundColor: const Color(0xFFF5F7FA),
          textTheme: GoogleFonts.poppinsTextTheme(),
          appBarTheme: const AppBarTheme(
            backgroundColor: kPrimaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kPrimaryColor, width: 1.6),
            ),
          ),
        ),
        home: const AuthGate(),
      ),
    );
  }
}

/// Decides which screen to show, based on the auth state and the user's
/// role stored in Firestore.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Cache the role lookup so it is not re-run on every rebuild.
  String? _roleUid;
  Future<String>? _roleFuture;

  /// Returns a cached role future for [uid], creating it on first use.
  Future<String> _roleFutureFor(String uid) {
    if (_roleUid != uid) {
      _roleUid = uid;
      _roleFuture = context.read<FirestoreService>().getUserRole(uid);
    }
    return _roleFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return StreamBuilder<User?>(
      stream: auth.authStateChanges,
      builder: (context, snapshot) {
        // Firebase is still telling us who is signed in.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final user = snapshot.data;

        // Signed out -> login screen.
        if (user == null) {
          return const LoginScreen();
        }

        // Signed in -> look up the role and show the right dashboard.
        return FutureBuilder<String>(
          future: _roleFutureFor(user.uid),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState != ConnectionState.done) {
              return const _LoadingScreen();
            }

            // If the role cannot be read we fall back to the intern
            // dashboard, which is the least privileged option.
            final role = roleSnapshot.data ?? 'intern';

            if (role == 'admin') return const AdminDashboard();
            return const InternDashboard();
          },
        );
      },
    );
  }
}

/// Simple full-screen loader shown while auth / role is being resolved.
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

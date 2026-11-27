import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/patients/providers/patients_provider.dart';
import 'features/appointments/providers/appointments_provider.dart';
import 'features/lab/providers/lab_provider.dart';
import 'features/pharmacy/providers/pharmacy_provider.dart';
import 'features/nurses/providers/nurses_provider.dart';
import 'features/ambulance/providers/ambulance_provider.dart';
import 'features/messaging/providers/messaging_provider.dart';
import 'features/ai_assistant/providers/ai_assistant_provider.dart';
import 'features/team_doctor/providers/team_doctor_provider.dart';
import 'features/dashboard/screens/main_navigation_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HealthcareApp());
}

class HealthcareApp extends StatelessWidget {
  const HealthcareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const _SessionApp(),
    );
  }
}

class _SessionApp extends StatelessWidget {
  const _SessionApp();

  @override
  Widget build(BuildContext context) {
    final status = context.select((AuthProvider auth) => auth.status);
    final authenticated = status == AuthStatus.authenticated;
    final app = MaterialApp(
      title: 'Healthcare App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00796B),
          primary: const Color(0xFF00796B),
          surface: const Color(0xFFF4F7F6),
        ),
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme),
      ),
      home: switch (status) {
        AuthStatus.authenticating => const Scaffold(
          body: Center(child: SpinKitPulse(color: Color(0xFF00796B), size: 60)),
        ),
        AuthStatus.authenticated => const MainNavigationScreen(),
        AuthStatus.unauthenticated => const LoginScreen(),
      },
    );
    if (!authenticated) return app;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider(),
        ),
        ChangeNotifierProvider<PatientsProvider>(
          create: (_) => PatientsProvider(),
        ),
        ChangeNotifierProvider<AppointmentsProvider>(
          create: (_) => AppointmentsProvider(),
        ),
        ChangeNotifierProvider<LabProvider>(create: (_) => LabProvider()),
        ChangeNotifierProvider<PharmacyProvider>(
          create: (_) => PharmacyProvider(),
        ),
        ChangeNotifierProvider<NursesProvider>(create: (_) => NursesProvider()),
        ChangeNotifierProvider<AmbulanceProvider>(
          create: (_) => AmbulanceProvider(),
        ),
        ChangeNotifierProvider<MessagingProvider>(
          create: (_) => MessagingProvider(),
        ),
        ChangeNotifierProvider<AIAssistantProvider>(
          create: (_) => AIAssistantProvider(),
        ),
        ChangeNotifierProvider<TeamDoctorProvider>(
          create: (_) => TeamDoctorProvider(),
        ),
      ],
      child: app,
    );
  }
}

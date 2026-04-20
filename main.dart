// import 'package:firebase_core/firebase_core.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:intl/date_symbol_data_local.dart';
// import 'package:ticket_app/components/home.dart';
// import 'package:ticket_app/components/owner_screen.dart';
// // import 'package:ticket_app/components/owner_screen.dart';

// // import 'package:ticket_app/auth/login_screen.dart';
// // import 'package:ticket_app/components/owner_screen.dart';
// // Define a Provider for Firebase initialization
// final firebaseInitializationProvider = FutureProvider<FirebaseApp>((ref) async {
//   await Firebase.initializeApp(
//     options: const FirebaseOptions(
//       apiKey: "AIzaSyDE5CgYFpu4x0aULngVF1lvkE1cdHzDTO8",
//       appId: "1:371992582305:android:22e2a055991a7f2c6db8e0",
//       messagingSenderId: "371992582305",
//       projectId: "terry-6cfa6",
//       storageBucket: "terry-6cfa6.appspot.com",
//     ),
//   );
//   return Firebase.app();
// });

// Future<void> main() async {
//   WidgetsFlutterBinding.ensureInitialized(); // Ensure Flutter bindings are initialized
//   await initializeDateFormatting('lo_LA');
//   WidgetsFlutterBinding.ensureInitialized();
//   runApp(const ProviderScope(child: MyApp()));
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'MyApp',
//       theme: ThemeData(useMaterial3: true),
//       home: const FirebaseCheck(),
//     );
//   }
// }

// // Widget to check Firebase initialization
// class FirebaseCheck extends ConsumerWidget {
//   const FirebaseCheck({super.key});
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final firebaseInitialization = ref.watch(firebaseInitializationProvider);
//     return firebaseInitialization.when(
//       data:
//           (_) =>
//                Home(), // Navigate to Home after Firebase is initialized
//       loading:
//           () =>
//               const Scaffold(body: Center(child: CircularProgressIndicator())),
//       error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
//     );
//   }
// }
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ticket_app/auth/login_screen.dart';
import 'package:ticket_app/components/employee_screen.dart';
import 'package:ticket_app/components/home.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:ticket_app/components/owner_screen.dart';
import 'package:ticket_app/pages/outtick.dart';

// Provider for Firebase initialization
final firebaseInitializationProvider = FutureProvider<FirebaseApp>((ref) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyDE5CgYFpu4x0aULngVF1lvkE1cdHzDTO8",
      appId: "1:371992582305:android:22e2a055991a7f2c6db8e0",
      messagingSenderId: "371992582305",
      projectId: "terry-6cfa6",
      storageBucket: "terry-6cfa6.appspot.com",
    ),
  );
  return Firebase.app();
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('lo_LA');

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MyApp',
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', 'US'),
        Locale('lo', 'LA'),
      ],
      localeResolutionCallback: (locale, supportedLocales) {
        for (var supportedLocale in supportedLocales) {
          if (supportedLocale.languageCode == locale?.languageCode &&
              supportedLocale.countryCode == locale?.countryCode) {
            return supportedLocale;
          }
        }
        return supportedLocales.first;
      },
      home: const FirebaseCheck(),
    );
  }
}

// Widget to check Firebase initialization
class FirebaseCheck extends ConsumerWidget {
  const FirebaseCheck({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firebaseInitialization = ref.watch(firebaseInitializationProvider);
    return firebaseInitialization.when(
      data: (_) => const EmployeeScreen(), // Navigate to Home after Firebase is initialized
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
    );
  }
}
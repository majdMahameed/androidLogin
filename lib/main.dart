import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'welcome_screen.dart';
import 'home_page.dart'; // Import your home page

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      // Force reload user when app resumes
      try {
        await FirebaseAuth.instance.currentUser?.reload();
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Architecture Demo',
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final user = snapshot.data;
          if (user != null) {
            // Optionally check keepSignedIn here if you want
            return FutureBuilder<bool>(
              future: _getKeepSignedIn(),
              builder: (context, keepSignedInSnapshot) {
                if (keepSignedInSnapshot.connectionState == ConnectionState.done) {
                  if (keepSignedInSnapshot.data == true) {
                    return NHomePage();
                  } else {
                    return WelcomeScreen();
                  }
                }
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              },
            );
          } else {
            return WelcomeScreen();
          }
        },
      ),
    );
  }

  Future<bool> _getKeepSignedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('keepSignedIn') ?? false;
  }
}




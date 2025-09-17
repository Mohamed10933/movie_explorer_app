import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:movie_explorer/config/firebase_options.dart';
import 'package:movie_explorer/pages/login_screen.dart';
import 'package:movie_explorer/pages/signup_screen.dart';
import 'package:movie_explorer/pages/homepage.dart';
import 'package:movie_explorer/pages/favorites_page.dart';
import 'package:movie_explorer/pages/watchlist_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Movie Explorer',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/home': (context) => const HomePage(),
        '/favorites': (context) => const FavoritesPage(),
        '/watchlist': (context) => const WatchlistPage(), // Added watchlist route
      },
    );
  }
}
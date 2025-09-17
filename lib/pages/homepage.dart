import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:movie_explorer/pages/login_screen.dart';
import 'package:movie_explorer/pages/favorites_page.dart';
import 'package:movie_explorer/pages/watchlist_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<dynamic> _movies = [];
  bool _isLoading = true;
  String _errorMessage = '';
  final Dio _dio = Dio();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _fetchPopularMovies();
  }

  Future<void> _fetchPopularMovies() async {
    try {
      final response = await _dio.get(
        'https://api.themoviedb.org/3/movie/popular',
        queryParameters: {
          'api_key': '6def1fb73352cb6a7224b216652e376d',
          'language': 'en-US',
          'page': 1,
        },
      );
      setState(() {
        _movies = response.data['results'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load movies: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleFavorite(String movieId, String title, bool isFavorite) async {
    final userId = _auth.currentUser!.uid;
    final favoritesRef = _firestore.collection('users').doc(userId).collection('favorites').doc(movieId);

    try {
      if (isFavorite) {
        await favoritesRef.delete();
      } else {
        await favoritesRef.set({
          'movieId': movieId,
          'title': title,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
      setState(() {}); // Refresh UI
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating favorites: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _toggleWatchlist(String movieId, String title, bool isInWatchlist) async {
    final userId = _auth.currentUser!.uid;
    final watchlistRef = _firestore.collection('users').doc(userId).collection('watchlist').doc(movieId);
    final prefs = await SharedPreferences.getInstance();
    List<String> watchlist = prefs.getStringList('watchlist_${userId}') ?? [];

    try {
      if (isInWatchlist) {
        await watchlistRef.delete();
        watchlist.remove(movieId);
      } else {
        await watchlistRef.set({
          'movieId': movieId,
          'title': title,
          'timestamp': FieldValue.serverTimestamp(),
        });
        watchlist.add(movieId);
      }
      await prefs.setStringList('watchlist_${userId}', watchlist);
      setState(() {}); // Refresh UI
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating watchlist: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<bool> _isFavorite(String movieId) async {
    final userId = _auth.currentUser!.uid;
    final doc = await _firestore.collection('users').doc(userId).collection('favorites').doc(movieId).get();
    return doc.exists;
  }

  Future<bool> _isInWatchlist(String movieId) async {
    final userId = _auth.currentUser!.uid;
    final doc = await _firestore.collection('users').doc(userId).collection('watchlist').doc(movieId).get();
    return doc.exists;
  }

  Future<void> _logout() async {
    try {
      await _auth.signOut();
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error logging out: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Movie Explorer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
        backgroundColor: Colors.deepPurple[700],
        foregroundColor: Colors.white,
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite, size: 28),
            onPressed: () => Navigator.pushNamed(context, '/favorites'),
            tooltip: 'Favorites',
          ),
          IconButton(
            icon: const Icon(Icons.bookmark, size: 28),
            onPressed: () => Navigator.pushNamed(context, '/watchlist'),
            tooltip: 'Watchlist',
          ),
          IconButton(
            icon: const Icon(Icons.logout, size: 28),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple[100]!, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Welcome, ${user?.email ?? 'User'}!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple[900],
                    ),
                  ),
                  Icon(Icons.movie_filter, color: Colors.deepPurple[700], size: 30),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.deepPurple))
                  : _errorMessage.isNotEmpty
                      ? Center(
                          child: Text(
                            _errorMessage,
                            style: const TextStyle(color: Colors.red, fontSize: 16),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: GridView.builder(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.65,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                            itemCount: _movies.length,
                            itemBuilder: (context, index) {
                              final movie = _movies[index];
                              final movieId = movie['id'].toString();
                              final title = movie['title'] ?? 'Unknown Title';
                              final posterPath = movie['poster_path'];

                              return FutureBuilder(
                                future: Future.wait([
                                  _isFavorite(movieId),
                                  _isInWatchlist(movieId),
                                ]),
                                builder: (context, AsyncSnapshot<List<bool>> snapshot) {
                                  if (!snapshot.hasData) {
                                    return const SizedBox.shrink();
                                  }
                                  final isFavorite = snapshot.data![0];
                                  final isInWatchlist = snapshot.data![1];

                                  return Card(
                                    elevation: 6,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                                            child: posterPath != null
                                                ? Image.network(
                                                    'https://image.tmdb.org/t/p/w500$posterPath',
                                                    width: double.infinity,
                                                    height: 150,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (context, error, stackTrace) =>
                                                        const Icon(Icons.broken_image, size: 100),
                                                  )
                                                : const Icon(Icons.movie, size: 100, color: Colors.grey),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 1,
                                          child: Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: Text(
                                              title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: Colors.deepPurple[800],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                            child: Text(
                                              movie['overview'] ?? 'No description',
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              IconButton(
                                                icon: Icon(
                                                  isFavorite ? Icons.favorite : Icons.favorite_border,
                                                  color: isFavorite ? Colors.red : Colors.grey,
                                                  size: 24,
                                                ),
                                                onPressed: () => _toggleFavorite(movieId, title, isFavorite),
                                              ),
                                              IconButton(
                                                icon: Icon(
                                                  isInWatchlist ? Icons.bookmark : Icons.bookmark_border,
                                                  color: isInWatchlist ? Colors.deepPurple[600] : Colors.grey,
                                                  size: 24,
                                                ),
                                                onPressed: () => _toggleWatchlist(movieId, title, isInWatchlist),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
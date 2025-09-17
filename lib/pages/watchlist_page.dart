import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:movie_explorer/pages/homepage.dart';

class WatchlistPage extends StatefulWidget {
  const WatchlistPage({super.key});

  @override
  State<WatchlistPage> createState() => _WatchlistPageState();
}

class _WatchlistPageState extends State<WatchlistPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _watchlist = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchWatchlist();
  }

  Future<void> _fetchWatchlist() async {
    try {
      final userId = _auth.currentUser!.uid;
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('watchlist')
          .get();
      setState(() {
        _watchlist = snapshot.docs.map((doc) => doc.data()).toList();
        _isLoading = false;
      });

      // Persist watchlist locally using SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('watchlist_${userId}', _watchlist.map((item) => item['movieId'].toString()).toList());
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load watchlist: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _removeFromWatchlist(String movieId) async {
    try {
      final userId = _auth.currentUser!.uid;
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('watchlist')
          .doc(movieId)
          .delete();
      setState(() {
        _watchlist.removeWhere((item) => item['movieId'] == movieId);
      });

      // Update local storage
      final prefs = await SharedPreferences.getInstance();
      final watchlistIds = prefs.getStringList('watchlist_${userId}') ?? [];
      watchlistIds.remove(movieId);
      await prefs.setStringList('watchlist_${userId}', watchlistIds);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error removing from watchlist: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        backgroundColor: Colors.deepPurple[700],
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomePage()),
          ),
        ),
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
              child: Text(
                'Your Watchlist, ${user?.email ?? 'User'}!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple[800],
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage.isNotEmpty
                      ? Center(child: Text(_errorMessage, style: const TextStyle(color: Colors.red)))
                      : _watchlist.isEmpty
                          ? const Center(child: Text('No items in watchlist yet!'))
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _watchlist.length,
                              itemBuilder: (context, index) {
                                final item = _watchlist[index];
                                final movieId = item['movieId'].toString();
                                final title = item['title'] ?? 'Unknown Title';

                                return Card(
                                  elevation: 4,
                                  margin: const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(16),
                                    title: Text(
                                      title,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.deepPurple[800],
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => _removeFromWatchlist(movieId),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
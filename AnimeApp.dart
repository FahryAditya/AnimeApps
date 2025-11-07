// main.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

// --- 1. MODEL DATA ---
class Anime {
  final int id;
  final String title;
  final String imageUrl;
  final double score;
  final int episodes;
  final String status;
  final String synopsis;
  final List<String> genres;
  final String rank; // Untuk Top Anime
  final String type; // Untuk Seasonal

  Anime({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.score = 0.0,
    this.episodes = 0,
    this.status = 'Unknown',
    this.synopsis = 'No synopsis available.',
    this.genres = const [],
    this.rank = '',
    this.type = '',
  });

  factory Anime.fromJson(Map<String, dynamic> json, {bool isSeasonal = false}) {
    final image = json['images']?['jpg']?['image_url'] ?? '';
    final statusText = json['status'] ?? 'Unknown';

    List<String> genreList = [];
    if (json['genres'] != null) {
      genreList = (json['genres'] as List).map((g) => g['name'].toString()).toList();
    }

    return Anime(
      id: json['mal_id'] ?? 0,
      title: json['title'] ?? 'No Title',
      imageUrl: image,
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      episodes: json['episodes'] ?? 0,
      status: statusText,
      synopsis: json['synopsis'] ?? 'No synopsis available.',
      genres: genreList,
      rank: json['rank'] != null ? '#${json['rank']}' : '',
      type: json['type'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'imageUrl': imageUrl,
        'score': score,
        'episodes': episodes,
        'status': status,
        'synopsis': synopsis,
        'genres': genres,
        'rank': rank,
        'type': type,
      };

  factory Anime.fromLocalJson(Map<String, dynamic> json) {
    return Anime(
      id: json['id'],
      title: json['title'],
      imageUrl: json['imageUrl'],
      score: json['score'],
      episodes: json['episodes'],
      status: json['status'],
      synopsis: json['synopsis'],
      genres: List<String>.from(json['genres']),
      rank: json['rank'] ?? '',
      type: json['type'] ?? '',
    );
  }
}

// --- 2. KONSTANTA TEMA ---
const Color primaryColor = Color(0xFFA77BCA); // Ungu pastel
const Color accentColor = Color(0xFF4FC3F7); // Biru terang
const Color backgroundColor = Color(0xFFF4F4F6); // Latar

const double cardRadius = 20.0;
const double cardElevation = 4.0;

// --- 3. FUNGSI FAVORIT LOKAL ---
class FavoriteService with ChangeNotifier {
  List<Anime> _favorites = [];
  List<Anime> get favorites => _favorites;

  FavoriteService() {
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? favStrings = prefs.getStringList('favoriteAnimes');
    if (favStrings != null) {
      _favorites = favStrings
          .map((s) => Anime.fromLocalJson(jsonDecode(s)))
          .toList();
      notifyListeners();
    }
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> favStrings =
        _favorites.map((a) => jsonEncode(a.toJson())).toList();
    await prefs.setStringList('favoriteAnimes', favStrings);
  }

  bool isFavorite(int animeId) {
    return _favorites.any((anime) => anime.id == animeId);
  }

  Future<void> toggleFavorite(Anime anime) async {
    if (isFavorite(anime.id)) {
      _favorites.removeWhere((a) => a.id == anime.id);
    } else {
      _favorites.add(anime);
    }
    await _saveFavorites();
    notifyListeners();
  }
}

// --- 4. UTILITY WIDGETS ---
class AnimeCard extends StatelessWidget {
  final Anime anime;
  final double width;
  final double height;
  final bool showScore;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const AnimeCard({
    required this.anime,
    required this.onTap,
    this.width = 120,
    this.height = 180,
    this.showScore = true,
    this.onLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        elevation: cardElevation,
        shadowColor: primaryColor.withOpacity(0.3),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(cardRadius),
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: 'poster-${anime.id}',
                  child: CachedNetworkImage(
                    imageUrl: anime.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(color: Colors.white),
                    ),
                    errorWidget: (context, url, error) =>
                        const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
                if (showScore && anime.score > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star, color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            anime.score.toStringAsFixed(2),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                    child: Text(
                      anime.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- 5. JIKAN API SERVICE ---
class JikanApi {
  static const String baseUrl = '';

  static Future<List<Anime>> fetchAnimeList(String endpoint) async {
    final response = await http.get(Uri.parse('$baseUrl/$endpoint'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> animeData = data['data'];

      // Ambil 10 item untuk contoh Carousel dan Seasonal
      final int limit = endpoint.contains('top') ? animeData.length : (endpoint.contains('search') ? animeData.length : 10);

      return animeData
          .take(limit)
          .map((json) => Anime.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to load anime list from $endpoint');
    }
  }

  static Future<Anime> fetchAnimeDetail(int id) async {
    final response = await http.get(Uri.parse('$baseUrl/anime/$id'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)['data'];
      return Anime.fromJson(data);
    } else {
      throw Exception('Failed to load anime detail for ID $id');
    }
  }

  static Future<List<Anime>> searchAnime(String query) async {
    if (query.isEmpty) return [];
    try {
      final response = await http.get(Uri.parse('$baseUrl/anime?q=$query'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> animeData = data['data'];
        return animeData.map((json) => Anime.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load search results');
      }
    } catch (e) {
      // Handle error
      return [];
    }
  }
}

// --- 6. NAVIGATOR UTAMA ---
void _navigateToDetailPage(BuildContext context, Anime anime) {
  Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) =>
          DetailPage(anime: anime),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeOut;

        final tween = Tween(begin: begin, end: end);
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: curve,
        );

        return SlideTransition(
          position: tween.animate(curvedAnimation),
          child: child,
        );
      },
    ),
  );
}

// --- 7. HOME PAGE (Explore Anime) 🏠 ---
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Anime>> _popularAnime;
  late Future<List<Anime>> _seasonalAnime;
  late Future<List<Anime>> _trendingAnime;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      // Menggunakan endpoint top/anime untuk Popular dan Trending (contoh)
      _popularAnime = JikanApi.fetchAnimeList('top/anime?limit=5');
      _seasonalAnime = JikanApi.fetchAnimeList('seasons/now?limit=10');
      _trendingAnime = JikanApi.fetchAnimeList('top/anime?limit=6&filter=bypopularity');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: RefreshIndicator(
        onRefresh: _fetchData,
        color: accentColor,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.transparent,
              expandedHeight: 150.0,
              pinned: false,
              floating: true,
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 20, bottom: 20),
                title: Text(
                  'Explore Anime',
                  style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.bodyLarge!.color,
                  ),
                ),
                centerTitle: false,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: SearchBarWidget(
                  onTap: () {
                    // Navigate to SearchPage (index 1)
                    DefaultTabController.of(context).animateTo(1);
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            SliverToBoxAdapter(
              child: _buildSection(
                context,
                'Anime Populer',
                _popularAnime,
                (list) => CarouselSlider(
                  options: CarouselOptions(
                    height: 220.0,
                    autoPlay: true,
                    enlargeCenterPage: true,
                    aspectRatio: 16 / 9,
                    viewportFraction: 0.8,
                    autoPlayInterval: const Duration(seconds: 5),
                  ),
                  items: list.map((anime) {
                    return Builder(
                      builder: (BuildContext context) {
                        return AnimeCard(
                          anime: anime,
                          width: MediaQuery.of(context).size.width,
                          height: 220,
                          onTap: () => _navigateToDetailPage(context, anime),
                          onLongPress: () => _showFavoritePopup(context, anime),
                        );
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 30)),
            SliverToBoxAdapter(
              child: _buildSection(
                context,
                'Seasonal Anime',
                _seasonalAnime,
                (list) => SizedBox(
                  height: 250,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: list.length,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemBuilder: (context, index) {
                      final anime = list[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: AnimeCard(
                          anime: anime,
                          width: 150,
                          height: 220,
                          onTap: () => _navigateToDetailPage(context, anime),
                          onLongPress: () => _showFavoritePopup(context, anime),
                        ),
                      );
                    },
                  ),
                ),
                isScrollable: false,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 30)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Trending Now',
                  style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
            FutureBuilder<List<Anime>>(
              future: _trendingAnime,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return SliverGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.6,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    children: List.generate(
                      4,
                      (index) => ShimmerCard(height: 250),
                    ),
                  );
                } else if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Text('Gagal memuat: ${snapshot.error}'),
                      ),
                    ),
                  );
                } else if (snapshot.hasData) {
                  return SliverGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.6,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    children: snapshot.data!
                        .map((anime) => AnimeCard(
                              anime: anime,
                              width: double.infinity,
                              height: double.infinity,
                              onTap: () => _navigateToDetailPage(context, anime),
                              onLongPress: () => _showFavoritePopup(context, anime),
                            ))
                        .toList(),
                  );
                } else {
                  return const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text('Tidak ada data anime trending.'),
                      ),
                    ),
                  );
                }
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 50)),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    Future<List<Anime>> future,
    Widget Function(List<Anime>) builder, {
    bool isScrollable = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
          ),
        ),
        const SizedBox(height: 10),
        FutureBuilder<List<Anime>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              if (isScrollable) {
                return SizedBox(
                  height: 250,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: 4,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemBuilder: (context, index) =>
                        Padding(
                          padding: const EdgeInsets.only(right: 15),
                          child: ShimmerCard(width: 150, height: 220),
                        ),
                  ),
                );
              } else {
                return ShimmerCard(height: 220); // Fallback for single item
              }
            } else if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text('Gagal memuat: ${snapshot.error}'),
                ),
              );
            } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
              return builder(snapshot.data!);
            } else {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text('Tidak ada data anime.'),
                ),
              );
            }
          },
        ),
      ],
    );
  }

  void _showFavoritePopup(BuildContext context, Anime anime) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
        title: const Text('Kelola Favorit'),
        content: Text('Tambahkan "${anime.title}" ke daftar favorit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              FavoriteService favoriteService = DefaultTabController.of(context).favoriteService;
              favoriteService.toggleFavorite(anime);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    favoriteService.isFavorite(anime.id)
                        ? '${anime.title} ditambahkan ke favorit! ❤️'
                        : '${anime.title} dihapus dari favorit.',
                  ),
                  backgroundColor: favoriteService.isFavorite(anime.id) ? primaryColor : Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Text('Tambah', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// --- Search Bar Widget (Melayang) ---
class SearchBarWidget extends StatelessWidget {
  final VoidCallback onTap;
  const SearchBarWidget({required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      shadowColor: accentColor.withOpacity(0.3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              const Icon(Icons.search, color: primaryColor),
              const SizedBox(width: 10),
              Text(
                'Cari anime...',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Shimmer Placeholder ---
class ShimmerCard extends StatelessWidget {
  final double width;
  final double height;
  const ShimmerCard({this.width = 100, required this.height, super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        elevation: cardElevation,
        child: SizedBox(
          width: width,
          height: height,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(cardRadius),
            ),
          ),
        ),
      ),
    );
  }
}

// --- 8. DETAIL PAGE (Anime Detail) ---
class DetailPage extends StatefulWidget {
  final Anime anime;

  const DetailPage({required this.anime, super.key});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late Future<Anime> _detailAnime;

  @override
  void initState() {
    super.initState();
    // Fetch detail data for complete synopsis and genres
    _detailAnime = JikanApi.fetchAnimeDetail(widget.anime.id);
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final FavoriteService favoriteService = DefaultTabController.of(context).favoriteService;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: FutureBuilder<Anime>(
        future: _detailAnime,
        builder: (context, snapshot) {
          final displayAnime = snapshot.hasData ? snapshot.data! : widget.anime;

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: size.height * 0.45,
                pinned: true,
                backgroundColor: primaryColor,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  centerTitle: false,
                  titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                  title: Text(
                    displayAnime.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Poster dengan efek blur background
                      ShaderMask(
                        shaderCallback: (rect) {
                          return LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black, Colors.black.withOpacity(0.0)],
                          ).createShader(Rect.fromLTRB(0, 0, rect.width, rect.height));
                        },
                        blendMode: BlendMode.dstIn,
                        child: Hero(
                          tag: 'poster-${widget.anime.id}',
                          child: CachedNetworkImage(
                            imageUrl: widget.anime.imageUrl,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            placeholder: (context, url) => Shimmer.fromColors(
                              baseColor: Colors.grey[300]!,
                              highlightColor: Colors.grey[100]!,
                              child: Container(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      // Poster utama yang lebih kecil
                      Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 20, bottom: 80),
                          child: Card(
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(cardRadius),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(cardRadius),
                              child: Hero(
                                tag: 'poster-small-${widget.anime.id}', // Tag berbeda untuk hero kecil
                                child: CachedNetworkImage(
                                  imageUrl: widget.anime.imageUrl,
                                  width: 100,
                                  height: 150,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Rating & Info
                        Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 24),
                            const SizedBox(width: 5),
                            Text(
                              displayAnime.score.toStringAsFixed(2),
                              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 20),
                            const Icon(Icons.movie, color: accentColor, size: 24),
                            const SizedBox(width: 5),
                            Text(
                              '${displayAnime.episodes} eps',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Status
                        Chip(
                          label: Text(
                            displayAnime.status,
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          backgroundColor:
                              displayAnime.status.contains('Finished') ? primaryColor : accentColor,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        const SizedBox(height: 20),

                        // Tombol Interaktif
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(cardRadius / 2)),
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                ),
                                onPressed: () {
                                  favoriteService.toggleFavorite(displayAnime);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        favoriteService.isFavorite(displayAnime.id)
                                            ? '${displayAnime.title} ditambahkan ke favorit! ❤️'
                                            : '${displayAnime.title} dihapus dari favorit.',
                                      ),
                                      backgroundColor: favoriteService.isFavorite(displayAnime.id) ? primaryColor : Colors.redAccent,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                icon: Icon(
                                  favoriteService.isFavorite(displayAnime.id)
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  favoriteService.isFavorite(displayAnime.id)
                                      ? 'Hapus dari Favorit'
                                      : 'Tambah ke Favorit',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor: accentColor.withOpacity(0.2),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(cardRadius / 2)),
                                padding: const EdgeInsets.all(15),
                              ),
                              onPressed: () {
                                // Dummy action: Open MyAnimeList link (perlu package url_launcher)
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Membuka MyAnimeList... (Implementasi url_launcher)'),
                                    backgroundColor: accentColor,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.link, color: accentColor),
                            ),
                          ],
                        ),
                        const SizedBox(height: 30),

                        // Genre
                        Text(
                          'Genre',
                          style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8.0,
                          runSpacing: 4.0,
                          children: displayAnime.genres.map((genre) => Chip(
                                label: Text(genre),
                                backgroundColor: primaryColor.withOpacity(0.1),
                                side: const BorderSide(color: primaryColor, width: 1),
                              )).toList(),
                        ),
                        const SizedBox(height: 30),

                        // Sinopsis
                        Text(
                          'Sinopsis',
                          style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                        ),
                        const SizedBox(height: 10),
                        snapshot.connectionState == ConnectionState.waiting
                            ? Shimmer.fromColors(
                                baseColor: Colors.grey[300]!,
                                highlightColor: Colors.grey[100]!,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(width: double.infinity, height: 12, color: Colors.white),
                                    const SizedBox(height: 8),
                                    Container(width: double.infinity, height: 12, color: Colors.white),
                                    const SizedBox(height: 8),
                                    Container(width: size.width * 0.7, height: 12, color: Colors.white),
                                  ],
                                ),
                              )
                            : Text(
                                displayAnime.synopsis,
                                style: Theme.of(context).textTheme.bodyLarge,
                                textAlign: TextAlign.justify,
                              ),
                        const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

// --- 9. SEARCH PAGE 🔍 ---
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  List<Anime> _searchResults = [];
  bool _isLoading = false;
  String _currentQuery = '';

  void _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty || query == _currentQuery) return;

    setState(() {
      _isLoading = true;
      _searchResults = []; // Clear previous results
      _currentQuery = query;
    });

    try {
      final results = await JikanApi.searchAnime(query);
      setState(() {
        _searchResults = results;
      });
    } catch (e) {
      // Handle error
      setState(() {
        _searchResults = [];
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          'Search Anime',
          style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: TextField(
              controller: _controller,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Masukkan judul anime...',
                prefixIcon: const Icon(Icons.search, color: primaryColor),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          setState(() {
                            _searchResults = [];
                            _currentQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(cardRadius),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(cardRadius),
                  borderSide: const BorderSide(color: primaryColor, width: 2),
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: primaryColor))
                : _searchResults.isEmpty && _currentQuery.isNotEmpty
                    ? Center(
                        child: Text(
                          'Anime "$_currentQuery" tidak ditemukan',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      )
                    : _buildResultList(context),
          ),
        ],
      ),
    );
  }

  Widget _buildResultList(BuildContext context) {
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.movie_filter, size: 80, color: primaryColor),
            const SizedBox(height: 10),
            Text(
              'Mulai cari anime',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final anime = _searchResults[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: AnimeListItem(
            anime: anime,
            onTap: () => _navigateToDetailPage(context, anime),
          ),
        );
      },
    );
  }
}

// List Item untuk Search dan Favorite
class AnimeListItem extends StatelessWidget {
  final Anime anime;
  final VoidCallback onTap;
  final Widget? trailing;
  final VoidCallback? onLongPress;

  const AnimeListItem({
    required this.anime,
    required this.onTap,
    this.trailing,
    this.onLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      shadowColor: primaryColor.withOpacity(0.2),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(cardRadius / 2),
                child: Hero(
                  tag: 'poster-${anime.id}',
                  child: CachedNetworkImage(
                    imageUrl: anime.imageUrl,
                    width: 60,
                    height: 90,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => ShimmerCard(width: 60, height: 90),
                    errorWidget: (context, url, error) =>
                        const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      anime.title,
                      style: Theme.of(context).textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          anime.score.toStringAsFixed(2),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '| ${anime.episodes} eps',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    if (anime.rank.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          'Rank: ${anime.rank}',
                          style: Theme.of(context).textTheme.bodySmall!.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

// --- 10. FAVORITE PAGE ❤️ ---
class FavoritePage extends StatelessWidget {
  const FavoritePage({super.key});

  void _removeFavorite(BuildContext context, FavoriteService favoriteService, Anime anime) {
    favoriteService.toggleFavorite(anime);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${anime.title} dihapus dari favorit.'),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final FavoriteService favoriteService = DefaultTabController.of(context).favoriteService;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          'My Favorites',
          style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
        ),
      ),
      body: AnimatedBuilder(
        animation: favoriteService,
        builder: (context, child) {
          if (favoriteService.favorites.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.favorite_border, size: 80, color: Colors.grey),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada anime favorit.',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: favoriteService.favorites.length,
            itemBuilder: (context, index) {
              final anime = favoriteService.favorites[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: Dismissible(
                  key: ValueKey(anime.id),
                  direction: DismissDirection.startToEnd,
                  onDismissed: (direction) => _removeFavorite(context, favoriteService, anime),
                  background: Container(
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(cardRadius),
                    ),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  child: AnimeListItem(
                    anime: anime,
                    onTap: () => _navigateToDetailPage(context, anime),
                    trailing: IconButton(
                      icon: const Icon(Icons.favorite, color: Colors.redAccent),
                      onPressed: () => _removeFavorite(context, favoriteService, anime),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// --- 11. TOP ANIME PAGE 🔝 ---
class TopAnimePage extends StatefulWidget {
  const TopAnimePage({super.key});

  @override
  State<TopAnimePage> createState() => _TopAnimePageState();
}

class _TopAnimePageState extends State<TopAnimePage> {
  late Future<List<Anime>> _topAnime;

  @override
  void initState() {
    super.initState();
    _fetchTopAnime();
  }

  Future<void> _fetchTopAnime() async {
    setState(() {
      _topAnime = JikanApi.fetchAnimeList('top/anime');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          'Top Anime',
          style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: primaryColor),
            onPressed: _fetchTopAnime,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchTopAnime,
        color: accentColor,
        child: FutureBuilder<List<Anime>>(
          future: _topAnime,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: 10,
                itemBuilder: (context, index) => const Padding(
                  padding: EdgeInsets.only(bottom: 15),
                  child: ShimmerCard(height: 110, width: double.infinity),
                ),
              );
            } else if (snapshot.hasError) {
              return Center(
                child: Text('Gagal memuat Top Anime: ${snapshot.error}', textAlign: TextAlign.center),
              );
            } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final anime = snapshot.data![index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: TopAnimeListItem(
                      anime: anime,
                      rank: index + 1,
                      onTap: () => _navigateToDetailPage(context, anime),
                    ),
                  );
                },
              );
            } else {
              return const Center(child: Text('Tidak ada data Top Anime.'));
            }
          },
        ),
      ),
    );
  }
}

// List Item untuk Top Anime
class TopAnimeListItem extends StatelessWidget {
  final Anime anime;
  final int rank;
  final VoidCallback onTap;

  const TopAnimeListItem({
    required this.anime,
    required this.rank,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      shadowColor: accentColor.withOpacity(0.2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Peringkat
              Container(
                width: 30,
                alignment: Alignment.center,
                child: Text(
                  '#$rank',
                  style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                        fontWeight: FontWeight.w900,
                        color: accentColor,
                      ),
                ),
              ),
              const SizedBox(width: 15),
              // Poster
              ClipRRect(
                borderRadius: BorderRadius.circular(cardRadius / 2),
                child: Hero(
                  tag: 'poster-${anime.id}',
                  child: CachedNetworkImage(
                    imageUrl: anime.imageUrl,
                    width: 60,
                    height: 90,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => ShimmerCard(width: 60, height: 90),
                    errorWidget: (context, url, error) =>
                        const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              // Judul & Skor
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      anime.title,
                      style: Theme.of(context).textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Skor: ${anime.score.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- 12. SEASONAL PAGE 📊 ---
class SeasonalPage extends StatefulWidget {
  const SeasonalPage({super.key});

  @override
  State<SeasonalPage> createState() => _SeasonalPageState();
}

class _SeasonalPageState extends State<SeasonalPage> {
  late Future<List<Anime>> _seasonalAnime;

  @override
  void initState() {
    super.initState();
    _fetchSeasonalAnime();
  }

  Future<void> _fetchSeasonalAnime() async {
    setState(() {
      _seasonalAnime = JikanApi.fetchAnimeList('seasons/now');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          'Seasonal Anime',
          style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: primaryColor),
            onPressed: _fetchSeasonalAnime,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchSeasonalAnime,
        color: accentColor,
        child: FutureBuilder<List<Anime>>(
          future: _seasonalAnime,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: 10,
                itemBuilder: (context, index) => const Padding(
                  padding: EdgeInsets.only(bottom: 15),
                  child: ShimmerCard(height: 110, width: double.infinity),
                ),
              );
            } else if (snapshot.hasError) {
              return Center(
                child: Text('Gagal memuat Seasonal Anime: ${snapshot.error}', textAlign: TextAlign.center),
              );
            } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final anime = snapshot.data![index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: SeasonalListItem(
                      anime: anime,
                      onTap: () => _navigateToDetailPage(context, anime),
                    ),
                  );
                },
              );
            } else {
              return const Center(child: Text('Tidak ada data Seasonal Anime saat ini.'));
            }
          },
        ),
      ),
    );
  }
}

// List Item bergaya LiveChart untuk Seasonal
class SeasonalListItem extends StatelessWidget {
  final Anime anime;
  final VoidCallback onTap;

  const SeasonalListItem({
    required this.anime,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      shadowColor: primaryColor.withOpacity(0.2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(cardRadius / 2),
                child: Hero(
                  tag: 'poster-${anime.id}',
                  child: CachedNetworkImage(
                    imageUrl: anime.imageUrl,
                    width: 70,
                    height: 100,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => ShimmerCard(width: 70, height: 100),
                    errorWidget: (context, url, error) =>
                        const Icon(Icons.broken_image, size: 50, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      anime.title,
                      style: Theme.of(context).textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.live_tv, color: accentColor, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          anime.type,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          anime.score.toStringAsFixed(2),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Status/Jadwal Rilis (Contoh)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: primaryColor),
                      ),
                      child: Text(
                        anime.status.contains('Currently Airing') ? 'Airing Now' : 'Finished',
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- 13. MAIN APPLICATION & NAVIGASI (DefaultTabController untuk State Management) ---

extension FavoriteServiceExtension on DefaultTabController {
  FavoriteService get favoriteService => FavoriteService.instance;
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wibuku LiveChart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.light,
          primary: primaryColor,
          secondary: accentColor,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto', // Menggunakan Roboto (atau Poppins jika ditambahkan)
        scaffoldBackgroundColor: backgroundColor,
        cardTheme: const CardTheme(
          elevation: cardElevation,
          shadowColor: Color(0xFFC0C0C0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
          primary: primaryColor,
          secondary: accentColor,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardTheme: const CardTheme(
          elevation: cardElevation,
          shadowColor: Color(0xFF282828),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
          ),
        ),
      ),
      themeMode: ThemeMode.system, // Mode gelap otomatis
      home: const MainNavigator(),
    );
  }
}

class MainNavigator extends StatefulWidget {
  const MainNavigator({super.key});

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> with TickerProviderStateMixin {
  late TabController _tabController;
  final List<Widget> _pages = [
    const HomePage(),
    const SearchPage(),
    const TopAnimePage(),
    const SeasonalPage(),
    const FavoritePage(),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Inisialisasi FavoriteService sebagai singleton
    FavoriteService.instance;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        body: TabBarView(
          controller: _tabController,
          physics: const NeverScrollableScrollPhysics(), // Nonaktifkan swipe
          children: _pages,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(cardRadius),
              topRight: Radius.circular(cardRadius),
            ),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.2),
                spreadRadius: 2,
                blurRadius: 10,
              ),
            ],
          ),
          child: TabBar(
            controller: _tabController,
            indicatorSize: TabBarIndicatorSize.label,
            indicator: UnderlineTabIndicator(
              borderSide: BorderSide(color: accentColor, width: 4.0),
              insets: const EdgeInsets.fromLTRB(50.0, 0.0, 50.0, 60.0), // Pindah ke atas
            ),
            labelColor: primaryColor,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(icon: Icon(Icons.home), text: 'Home'),
              Tab(icon: Icon(Icons.search), text: 'Search'),
              Tab(icon: Icon(Icons.leaderboard), text: 'Top'),
              Tab(icon: Icon(Icons.calendar_month), text: 'Season'),
              Tab(icon: Icon(Icons.favorite), text: 'Favorite'),
            ],
          ),
        ),
      ),
    );
  }
}

// Singleton untuk FavoriteService agar mudah diakses di seluruh aplikasi
class FavoriteService {
  static final FavoriteService _instance = FavoriteService._internal();
  static FavoriteService get instance => _instance;
  final _service = _FavoriteNotifier();

  FavoriteService._internal();

  List<Anime> get favorites => _service.favorites;
  bool isFavorite(int id) => _service.isFavorite(id);
  Future<void> toggleFavorite(Anime anime) => _service.toggleFavorite(anime);
  void addListener(VoidCallback listener) => _service.addListener(listener);
  void removeListener(VoidCallback listener) => _service.removeListener(listener);
}

class _FavoriteNotifier extends ChangeNotifier {
  List<Anime> _favorites = [];

  _FavoriteNotifier() {
    _loadFavorites();
  }

  List<Anime> get favorites => _favorites;

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? favStrings = prefs.getStringList('favoriteAnimes');
    if (favStrings != null) {
      _favorites = favStrings
          .map((s) => Anime.fromLocalJson(jsonDecode(s)))
          .toList();
      notifyListeners();
    }
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> favStrings =
        _favorites.map((a) => jsonEncode(a.toJson())).toList();
    await prefs.setStringList('favoriteAnimes', favStrings);
  }

  bool isFavorite(int animeId) {
    return _favorites.any((anime) => anime.id == animeId);
  }

  Future<void> toggleFavorite(Anime anime) async {
    if (isFavorite(anime.id)) {
      _favorites.removeWhere((a) => a.id == anime.id);
    } else {
      // Pastikan objek anime memiliki detail lengkap sebelum disimpan
      Anime fullAnime = anime;
      if (anime.synopsis == 'No synopsis available.') {
        try {
           fullAnime = await JikanApi.fetchAnimeDetail(anime.id);
        } catch (e) {
          // Gagal fetch, pakai data seadanya
        }
      }
      _favorites.add(fullAnime);
    }
    await _saveFavorites();
    notifyListeners();
  }
}

// Main function
void main() {
  runApp(const MainApp());
}

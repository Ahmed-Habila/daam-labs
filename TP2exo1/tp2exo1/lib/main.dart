import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MovieApp());
}

class Movie {
  const Movie({
    required this.title,
    required this.genre,
    required this.description,
    required this.duration,
    required this.year,
  });

  final String title;
  final String genre;
  final String description;
  final String duration;
  final int year;
}

const movies = [
  Movie(
    title: 'Summer Wars',
    genre: 'Science fiction',
    description: 'A student tries to fix a problem he accidentally caused in OZ, a digital world, while pretending to be the fiancé of his friend at her grandmother\'s 90th birthday.',
    duration: '1h 54min',
    year: 2009,
  ),
  Movie(
    title: 'Whisper of the Heart',
    genre: 'Slice of life',
    description: 'A love story between a girl who loves reading books and a boy who has previously checked out all of the library books she chooses.',
    duration: '1h 51min',
    year: 1995,
  ),
  Movie(
    title: 'Project Hail Mary',
    genre: 'Science fiction',
    description: 'A science teacher wakes up alone on a spaceship. As his memory returns, he uncovers a mission to stop a mysterious substance killing Earth\'s sun, and realizes that an unexpected friendship may be the key.',
    duration: '2h 36min',
    year: 2026,
  ),
];

class MovieApp extends StatelessWidget {
  const MovieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Movies',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 74, 146, 110)),
        scaffoldBackgroundColor: const Color.fromARGB(255, 245, 242, 228),
        useMaterial3: true,
      ),
      home: const MovieListScreen(),
    );
  }
}

class MovieListScreen extends StatelessWidget {
  const MovieListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Movies'), centerTitle: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SizedBox(height: 16),
          ...movies.map(
            (movie) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MovieCard(movie: movie),
            ),
          ),
        ],
      ),
    );
  }
}

class MovieCard extends StatelessWidget {
  const MovieCard({required this.movie, super.key});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => MovieDetailsScreen(movie: movie),
            ),
          );
        },
        child: ListTile(
          title: Text(
            movie.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          trailing: const Icon(Icons.chevron_right),
        ),
      ),
    );
  }
}

class MovieDetailsScreen extends StatelessWidget {
  const MovieDetailsScreen({required this.movie, super.key});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Movie details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              movie.title,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              '${movie.genre}  •  ${movie.year}  •  ${movie.duration}',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: const Color.fromARGB(255, 26, 66, 99)),
            ),
            const SizedBox(height: 24),
            Text(
              movie.description,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                label: const Text('Back'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

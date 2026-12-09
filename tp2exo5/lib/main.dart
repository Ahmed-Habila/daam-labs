import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const RegistrationApp());
}

class RegistrationApp extends StatelessWidget {
  const RegistrationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Registration',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 74, 146, 110)),
        scaffoldBackgroundColor: const Color.fromARGB(255, 245, 242, 228),
        useMaterial3: true,
      ),
      home: const RegistrationScreen(),
    );
  }
}

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  static const eventName = 'Flutter Day';
  final _nameController = TextEditingController(text: 'Ahmed');
  final _emailController = TextEditingController(text: 'ahmed@gmail.com');
  int _places = 1;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _changePlaces(int change) {
    setState(() {
      _places = (_places + change).clamp(1, 5);
    });
  }

  void _register() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RegistrationSummaryScreen(
          eventName: eventName,
          name: _nameController.text,
          email: _emailController.text,
          places: _places,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(eventName), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 8),
            _PlacesRow(
              places: _places,
              onDecrease: _places > 1 ? () => _changePlaces(-1) : null,
              onIncrease: _places < 5 ? () => _changePlaces(1) : null,
            ),
            const SizedBox(height: 42),
            SizedBox(
              height: 40,
              child: FilledButton(
                onPressed: _register,
                child: const Text('Register'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlacesRow extends StatelessWidget {
  const _PlacesRow({
    required this.places,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int places;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('Places:'),
        const Spacer(),
        IconButton(
          onPressed: onDecrease,
          tooltip: 'Decrease places',
          icon: const Icon(Icons.remove, size: 16),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('$places'),
        ),
        IconButton(
          onPressed: onIncrease,
          tooltip: 'Increase places',
          icon: const Icon(Icons.add, size: 16),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}

class RegistrationSummaryScreen extends StatelessWidget {
  const RegistrationSummaryScreen({
    required this.eventName,
    required this.name,
    required this.email,
    required this.places,
    super.key,
  });

  final String eventName;
  final String name;
  final String email;
  final int places;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registration'), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          children: [
            Text(eventName),
            const SizedBox(height: 8),
            Text(name),
            const SizedBox(height: 8),
            Text(email),
            const SizedBox(height: 8),
            Text('Places: $places'),
            const SizedBox(height: 42),
            SizedBox(
              height: 40,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

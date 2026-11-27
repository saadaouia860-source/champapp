import 'package:material_ui/material_ui.dart';
import 'screens/clubs_screen.dart';
import 'screens/joueurs_screen.dart';
import 'screens/market_screen.dart';
import 'widgets/app_drawer.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ChampionshipApp());
}

class ChampionshipApp extends StatefulWidget {
  const ChampionshipApp({super.key});

  @override
  State<ChampionshipApp> createState() => _ChampionshipAppState();
}

class _ChampionshipAppState extends State<ChampionshipApp> {
  AppSection _section = AppSection.clubs;

  Widget _buildCurrentScreen() {
    switch (_section) {
      case AppSection.clubs:
        return ClubsScreen(
          onNavigateSection: (sec) => setState(() => _section = sec),
        );
      case AppSection.joueurs:
        return JoueursScreen(
          onNavigateSection: (sec) => setState(() => _section = sec),
        );
      case AppSection.market:
        return MarketScreen(
          onNavigateSection: (sec) => setState(() => _section = sec),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Championship Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: _buildCurrentScreen(),
    );
  }
}
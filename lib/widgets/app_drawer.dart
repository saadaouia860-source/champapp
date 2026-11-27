import 'package:material_ui/material_ui.dart';

enum AppSection { clubs, joueurs, market }

class AppDrawer extends StatelessWidget {
  final AppSection currentSection;
  final ValueChanged<AppSection> onSelectSection;

  const AppDrawer({
    super.key,
    required this.currentSection,
    required this.onSelectSection,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.emoji_events, size: 36),
                SizedBox(height: 8),
                Text(
                  'Championship Manager',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text('Clubs, Players & Market'),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.groups),
            title: const Text('Clubs'),
            selected: currentSection == AppSection.clubs,
            onTap: () {
              Navigator.pop(context);
              onSelectSection(AppSection.clubs);
            },
          ),
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Players'),
            selected: currentSection == AppSection.joueurs,
            onTap: () {
              Navigator.pop(context);
              onSelectSection(AppSection.joueurs);
            },
          ),
          ListTile(
            leading: const Icon(Icons.storefront),
            title: const Text('Player Market'),
            selected: currentSection == AppSection.market,
            onTap: () {
              Navigator.pop(context);
              onSelectSection(AppSection.market);
            },
          ),
        ],
      ),
    );
  }
}
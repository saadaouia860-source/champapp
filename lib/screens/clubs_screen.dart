import 'package:material_ui/material_ui.dart';
import '../db/sql_helper.dart';
import '../models/club.dart';
import '../widgets/app_drawer.dart';
import 'joueurs_screen.dart';

class ClubsScreen extends StatefulWidget {
  final ValueChanged<AppSection> onNavigateSection;

  const ClubsScreen({super.key, required this.onNavigateSection});

  @override
  State<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends State<ClubsScreen> {
  List<Club> _clubs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadClubs();
  }

  Future<void> _loadClubs() async {
    setState(() => _loading = true);
    try {
      final clubs = await SQLHelper.instance.getClubs();
      if (!mounted) return;
      setState(() => _clubs = clubs);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load clubs: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openClubDialog({Club? club}) async {
    final controller = TextEditingController(text: club?.libelle ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(club == null ? 'Add Club' : 'Edit Club'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Club Name',
              border: OutlineInputBorder(),
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Please enter a club name'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final name = controller.text.trim();
      if (club == null) {
        await SQLHelper.instance.insertClub(Club(libelle: name));
      } else {
        await SQLHelper.instance.updateClub(Club(id: club.id, libelle: name));
      }
      _loadClubs();
    }
  }

  Future<void> _deleteClub(Club club) async {
    if (club.id == null) return;
    await SQLHelper.instance.deleteClub(club.id!);
    _loadClubs();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted "${club.libelle}"')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clubs')),
      drawer: AppDrawer(
        currentSection: AppSection.clubs,
        onSelectSection: widget.onNavigateSection,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openClubDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Club'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _clubs.isEmpty
              ? const Center(
                  child: Text('No clubs found. Tap "Add Club" to create one.'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _clubs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final club = _clubs[index];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.shield)),
                        title: Text(club.libelle),
                        subtitle: const Text('Tap to view players in this club'),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => JoueursScreen(
                                initialClubId: club.id,
                                initialClubName: club.libelle,
                                onNavigateSection: widget.onNavigateSection,
                              ),
                            ),
                          );
                        },
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(Icons.edit),
                              onPressed: () => _openClubDialog(club: club),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteClub(club),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
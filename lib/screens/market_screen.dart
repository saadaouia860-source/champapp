import 'package:material_ui/material_ui.dart';
import '../db/sql_helper.dart';
import '../models/club.dart';
import '../models/joueur.dart';
import '../widgets/app_drawer.dart';

class MarketScreen extends StatefulWidget {
  final ValueChanged<AppSection> onNavigateSection;

  const MarketScreen({super.key, required this.onNavigateSection});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Joueur> _freeAgents = [];
  List<Club> _clubs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMarket();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMarket() async {
    setState(() => _loading = true);
    try {
      final clubs = await SQLHelper.instance.getClubs();
      final players = await SQLHelper.instance.getJoueurs(
        freeAgentsOnly: true,
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _clubs = clubs;
        _freeAgents = players;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load market: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _buyFreeAgent(Joueur player) async {
    if (player.id == null) return;
    if (_clubs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a club first to sign players.')),
      );
      return;
    }

    int targetClubId = _clubs.first.id!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Sign ${player.fullName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Role: ${player.role}'),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                key: ValueKey('buy_club_$targetClubId'),
                initialValue: targetClubId,
                decoration: const InputDecoration(
                  labelText: 'Select Team',
                  border: OutlineInputBorder(),
                ),
                items: _clubs
                    .map(
                      (c) => DropdownMenuItem<int>(
                        value: c.id,
                        child: Text(c.libelle),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => targetClubId = val);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Buy / Sign'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await SQLHelper.instance.signFreeAgent(player.id!, targetClubId);
      final targetClubName =
          _clubs.firstWhere((c) => c.id == targetClubId).libelle;
      _loadMarket();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${player.fullName} signed for $targetClubName'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Player Market (Free Agents)')),
      drawer: AppDrawer(
        currentSection: AppSection.market,
        onSelectSection: widget.onNavigateSection,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search free agents by name or role...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadMarket();
                        },
                      ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => _loadMarket(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _freeAgents.isEmpty
                    ? const Center(
                        child: Text('No free agents available in the market.'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _freeAgents.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final p = _freeAgents[index];
                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person_search),
                              ),
                              title: Text('${p.fullName} (${p.role})'),
                              subtitle: Text(
                                'Free Agent • Birth: ${p.dateNaiss}\nPhone: ${p.tel}',
                              ),
                              isThreeLine: true,
                              trailing: FilledButton.icon(
                                onPressed: () => _buyFreeAgent(p),
                                icon: const Icon(Icons.how_to_reg, size: 18),
                                label: const Text('Buy'),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
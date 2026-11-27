import 'package:material_ui/material_ui.dart';
import '../db/sql_helper.dart';
import '../models/club.dart';
import '../models/joueur.dart';
import '../widgets/app_drawer.dart';

class JoueursScreen extends StatefulWidget {
  final int? initialClubId;
  final String? initialClubName;
  final ValueChanged<AppSection> onNavigateSection;

  const JoueursScreen({
    super.key,
    this.initialClubId,
    this.initialClubName,
    required this.onNavigateSection,
  });

  @override
  State<JoueursScreen> createState() => _JoueursScreenState();
}

class _JoueursScreenState extends State<JoueursScreen> {
  static const List<String> _playerRoles = [
    'Goalkeeper',
    'Defender',
    'Midfielder',
    'Forward',
    'Captain',
  ];

  // Sentinel value -1 represents "Free Agents only" in the filter dropdown.
  static const int _freeAgentFilterValue = -1;

  final TextEditingController _searchController = TextEditingController();
  List<Club> _clubs = [];
  List<Joueur> _joueurs = [];
  int? _selectedClubId;
  bool _freeAgentsOnly = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedClubId = widget.initialClubId;
    _refreshData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    setState(() => _loading = true);
    try {
      final clubs = await SQLHelper.instance.getClubs();
      final joueurs = await SQLHelper.instance.getJoueurs(
        clubId: _freeAgentsOnly ? null : _selectedClubId,
        freeAgentsOnly: _freeAgentsOnly,
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _clubs = clubs;
        _joueurs = joueurs;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load players: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _buildAvatar(String photoPath) {
    final trimmed = photoPath.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return CircleAvatar(
        backgroundImage: NetworkImage(trimmed),
        onBackgroundImageError: (_, __) {},
      );
    }
    if (trimmed.isNotEmpty) {
      return CircleAvatar(
        backgroundImage: AssetImage(trimmed),
        onBackgroundImageError: (_, __) {},
      );
    }
    return const CircleAvatar(child: Icon(Icons.person));
  }

  Future<void> _openJoueurDialog({Joueur? joueur}) async {
    final nomCtrl = TextEditingController(text: joueur?.nom ?? '');
    final prenomCtrl = TextEditingController(text: joueur?.prenom ?? '');
    final dateCtrl =
        TextEditingController(text: joueur?.dateNaiss ?? '2001-01-01');
    final telCtrl = TextEditingController(text: joueur?.tel ?? '');
    final photoCtrl = TextEditingController(text: joueur?.photo ?? '');
    String selectedRole =
        (joueur != null && _playerRoles.contains(joueur.role))
            ? joueur.role
            : 'Midfielder';
    int? clubId = joueur?.clubId ??
        (_freeAgentsOnly
            ? null
            : (_selectedClubId ?? (_clubs.isNotEmpty ? _clubs.first.id : null)));
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(joueur == null ? 'Add Player' : 'Edit Player'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nomCtrl,
                    decoration: const InputDecoration(labelText: 'Last Name'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: prenomCtrl,
                    decoration: const InputDecoration(labelText: 'First Name'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: dateCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Birth Date (YYYY-MM-DD)',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: telCtrl,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: photoCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Photo URL or Asset Path (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('dialog_role_$selectedRole'),
                    initialValue: selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Role / Position',
                      border: OutlineInputBorder(),
                    ),
                    items: _playerRoles
                        .map(
                          (r) => DropdownMenuItem<String>(
                            value: r,
                            child: Text(r),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedRole = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    key: ValueKey('dialog_club_${clubId ?? 'free'}'),
                    initialValue: clubId,
                    decoration: const InputDecoration(
                      labelText: 'Club / Status',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Free Agent (Market)'),
                      ),
                      ..._clubs.map(
                        (c) => DropdownMenuItem<int?>(
                          value: c.id,
                          child: Text(c.libelle),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      setDialogState(() => clubId = val);
                    },
                  ),
                ],
              ),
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
      ),
    );

    if (saved == true) {
      final item = Joueur(
        id: joueur?.id,
        nom: nomCtrl.text.trim(),
        prenom: prenomCtrl.text.trim(),
        dateNaiss: dateCtrl.text.trim(),
        tel: telCtrl.text.trim(),
        photo: photoCtrl.text.trim(),
        role: selectedRole,
        clubId: clubId,
      );
      if (joueur == null) {
        await SQLHelper.instance.insertJoueur(item);
      } else {
        await SQLHelper.instance.updateJoueur(item);
      }
      _refreshData();
    }
  }

  Future<void> _removeJoueurFromTeam(Joueur joueur) async {
    if (joueur.id == null) return;

    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${joueur.fullName}'),
        content: Text(
          joueur.isFreeAgent
              ? 'This player is already a Free Agent. Do you want to retire (delete) them?'
              : 'How should ${joueur.fullName} leave ${joueur.clubDisplayName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'cancel'),
            child: const Text('Cancel'),
          ),
          if (!joueur.isFreeAgent)
            TextButton(
              onPressed: () => Navigator.pop(context, 'free_agent'),
              child: const Text('Free Agent'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'retired'),
            child: const Text('Retired (Delete)'),
          ),
        ],
      ),
    );

    if (action == 'free_agent') {
      await SQLHelper.instance.releaseToFreeMarket(joueur.id!);
      _refreshData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${joueur.fullName} moved to Player Market'),
        ),
      );
    } else if (action == 'retired') {
      await SQLHelper.instance.deleteJoueur(joueur.id!);
      _refreshData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${joueur.fullName} retired and removed')),
      );
    }
  }

  void _callJoueur(Joueur joueur) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Call Player'),
        content: Text('Calling ${joueur.fullName} at ${joueur.tel}...'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  int? get _currentFilterDropdownValue {
    if (_freeAgentsOnly) return _freeAgentFilterValue;
    return _selectedClubId;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.initialClubName != null
        ? 'Players - ${widget.initialClubName}'
        : 'Players';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      drawer: widget.initialClubId == null
          ? AppDrawer(
              currentSection: AppSection.joueurs,
              onSelectSection: widget.onNavigateSection,
            )
          : null,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openJoueurDialog(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Player'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, club, role, or phone...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _refreshData();
                        },
                      ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => _refreshData(),
            ),
          ),
          if (widget.initialClubId == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: DropdownButtonFormField<int?>(
                key: ValueKey('filter_club_$_currentFilterDropdownValue'),
                initialValue: _currentFilterDropdownValue,
                decoration: const InputDecoration(
                  labelText: 'Filter by Club or Free Agent',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All Players'),
                  ),
                  const DropdownMenuItem<int?>(
                    value: _freeAgentFilterValue,
                    child: Text('Free Agents Only'),
                  ),
                  ..._clubs.map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text(c.libelle),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() {
                    if (val == _freeAgentFilterValue) {
                      _freeAgentsOnly = true;
                      _selectedClubId = null;
                    } else {
                      _freeAgentsOnly = false;
                      _selectedClubId = val;
                    }
                  });
                  _refreshData();
                },
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _joueurs.isEmpty
                    ? const Center(child: Text('No matching players found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _joueurs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final j = _joueurs[index];
                          return Card(
                            child: ListTile(
                              leading: _buildAvatar(j.photo),
                              title: Text('${j.fullName} (${j.role})'),
                              subtitle: Text(
                                'Club: ${j.clubDisplayName} • Birth: ${j.dateNaiss}\nPhone: ${j.tel}',
                              ),
                              isThreeLine: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Call',
                                    icon: const Icon(Icons.call),
                                    onPressed: () => _callJoueur(j),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit',
                                    icon: const Icon(Icons.edit),
                                    onPressed: () => _openJoueurDialog(joueur: j),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove (Free Agent / Retire)',
                                    icon: const Icon(Icons.person_remove),
                                    onPressed: () => _removeJoueurFromTeam(j),
                                  ),
                                ],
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
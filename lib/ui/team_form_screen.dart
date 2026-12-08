import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/player.dart';
import '../data/models/team.dart';
import '../data/repositories/player_repository.dart';
import '../data/repositories/team_repository.dart';
import '../logic/app_providers.dart';

class TeamFormScreen extends StatefulWidget {
  const TeamFormScreen({this.team, super.key});
  final Team? team;

  @override
  State<TeamFormScreen> createState() => _TeamFormScreenState();
}

class _TeamFormScreenState extends State<TeamFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  final Set<int> _selectedIds = {};
  final TextEditingController _playerSearch = TextEditingController();
  List<Player> _allPlayers = [];
  bool _loading = true;
  bool _saving = false;
  int? _captainId;
  int? _viceCaptainId;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.team?.teamName);
    _captainId = widget.team?.captainId;
    _viceCaptainId = widget.team?.viceCaptainId;
    _load();
  }

  Future<void> _load() async {
    final playerRepository = context.read<PlayerRepository>();
    final teamRepository = context.read<TeamRepository>();
    final players = await playerRepository.getAll();
    final squad = widget.team == null
        ? <Player>[]
        : await teamRepository.playersOfTeam(widget.team!.teamId!);
    if (!mounted) return;
    setState(() {
      _allPlayers = players;
      _selectedIds.addAll(squad.map((player) => player.playerId!));
      if (_captainId != null && !_selectedIds.contains(_captainId)) {
        _captainId = null;
      }
      if (_viceCaptainId != null && !_selectedIds.contains(_viceCaptainId)) {
        _viceCaptainId = null;
      }
      _loading = false;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _playerSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedPlayers = _allPlayers
        .where((player) => _selectedIds.contains(player.playerId))
        .toList();
    final query = _playerSearch.text.trim().toLowerCase();
    final visiblePlayers = _allPlayers.where((player) {
      return query.isEmpty || player.name.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.team == null ? 'Create Team' : 'Edit Team'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration:
                        const InputDecoration(labelText: 'Team name'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Team name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _playerSearch,
                    decoration: const InputDecoration(
                      labelText: 'Search players',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Selected players: ${_selectedIds.length}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  if (_allPlayers.isEmpty)
                    const Card(
                      child: ListTile(
                        title: Text('No players available'),
                        subtitle:
                            Text('Add players before creating a team.'),
                      ),
                    )
                  else
                    ...visiblePlayers.map(
                      (player) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: CheckboxListTile(
                          value: _selectedIds.contains(player.playerId),
                          activeColor: CricketHubTheme.volt,
                          checkColor: CricketHubTheme.carbon,
                          title: Text(player.name),
                          subtitle: Text(
                            '${player.role}  #${player.jerseyNumber ?? '-'}',
                          ),
                          onChanged: (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedIds.add(player.playerId!);
                              } else {
                                _selectedIds.remove(player.playerId);
                                if (_captainId == player.playerId) {
                                  _captainId = null;
                                }
                                if (_viceCaptainId == player.playerId) {
                                  _viceCaptainId = null;
                                }
                              }
                            });
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _captainId,
                    decoration:
                        const InputDecoration(labelText: 'Captain (optional)'),
                    items: selectedPlayers
                        .map((player) => DropdownMenuItem(
                              value: player.playerId,
                              child: Text(player.name),
                            ))
                        .toList(),
                    onChanged: (value) => setState(() => _captainId = value),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _viceCaptainId,
                    decoration: const InputDecoration(
                      labelText: 'Vice-captain (optional)',
                    ),
                    items: selectedPlayers
                        .map((player) => DropdownMenuItem(
                              value: player.playerId,
                              child: Text(player.name),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _viceCaptainId = value),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving...' : 'Save Team'),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_captainId != null && !_selectedIds.contains(_captainId)) {
      _showError('Captain must belong to the selected squad');
      return;
    }
    if (_viceCaptainId != null && !_selectedIds.contains(_viceCaptainId)) {
      _showError('Vice-captain must belong to the selected squad');
      return;
    }
    if (_captainId != null && _captainId == _viceCaptainId) {
      _showError('Captain and vice-captain must be different people');
      return;
    }

    setState(() => _saving = true);
    final team = Team(
      teamId: widget.team?.teamId,
      teamName: _name.text.trim(),
      captainId: _captainId,
      viceCaptainId: _viceCaptainId,
    );
    try {
      await context.read<TeamProvider>().saveTeam(
            team: team,
            playerIds: _selectedIds.toList(),
          );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team saved successfully')),
      );
    } catch (error) {
      if (mounted) _showError(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message.replaceFirst('Invalid argument(s): ', ''))),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../data/models/player.dart';
import '../logic/app_providers.dart';

class PlayerFormScreen extends StatefulWidget {
  const PlayerFormScreen({this.player, super.key});

  final Player? player;

  @override
  State<PlayerFormScreen> createState() => _PlayerFormScreenState();
}

class _PlayerFormScreenState extends State<PlayerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _age;
  late final TextEditingController _jersey;
  String? _role;
  String? _battingStyle;
  String? _bowlingStyle;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final player = widget.player;
    _name = TextEditingController(text: player?.name);
    _age = TextEditingController(text: player?.age?.toString());
    _jersey = TextEditingController(text: player?.jerseyNumber?.toString());
    _role = player?.role;
    _battingStyle = player?.battingStyle;
    _bowlingStyle = player?.bowlingStyle;
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _jersey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.player == null ? 'Add Player' : 'Edit Player'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _age,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Age'),
              validator: (value) {
                final age = int.tryParse(value?.trim() ?? '');
                if (age == null || age < 10 || age > 70) {
                  return 'Age must be between 10 and 70';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _jersey,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Jersey number'),
              validator: (value) {
                final jersey = int.tryParse(value?.trim() ?? '');
                if (jersey == null || jersey < 1 || jersey > 99) {
                  return 'Jersey number must be between 1 and 99';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Player role'),
              items: CricketConstants.playerRoles
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _role = value),
              validator: (value) =>
                  value == null ? 'Please select a player role' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _battingStyle,
              decoration:
                  const InputDecoration(labelText: 'Batting style'),
              items: CricketConstants.battingStyles
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ))
                  .toList(),
              onChanged: (value) =>
                  setState(() => _battingStyle = value),
              validator: (value) =>
                  value == null ? 'Please select a batting style' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _bowlingStyle,
              decoration:
                  const InputDecoration(labelText: 'Bowling style'),
              items: CricketConstants.bowlingStyles
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ))
                  .toList(),
              onChanged: (value) =>
                  setState(() => _bowlingStyle = value),
              validator: (value) =>
                  value == null ? 'Please select a bowling style' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save Player'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final player = Player(
      playerId: widget.player?.playerId,
      name: _name.text.trim(),
      age: int.parse(_age.text.trim()),
      jerseyNumber: int.parse(_jersey.text.trim()),
      role: _role!,
      battingStyle: _battingStyle,
      bowlingStyle: _bowlingStyle,
    );
    try {
      final provider = context.read<PlayerProvider>();
      if (widget.player == null) {
        await provider.addPlayer(player);
      } else {
        await provider.updatePlayer(player);
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Player saved successfully')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _friendlyError(Object error) =>
      error.toString().replaceFirst('Invalid argument(s): ', '');
}

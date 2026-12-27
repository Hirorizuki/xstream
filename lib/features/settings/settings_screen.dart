import 'package:flutter/material.dart';

import '../../core/services/push_service.dart';
import '../../core/settings/app_settings.dart';
import '../../core/update/check_update.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (_, __) => ListView(
          padding: const EdgeInsets.all(8),
          children: [
            ListTile(
              title: const Text('Kualitas video'),
              trailing: DropdownButton<String>(
                value: settings.quality,
                underline: const SizedBox(),
                items: [
                  for (final q in AppSettings.qualities)
                    DropdownMenuItem(value: q, child: Text(q)),
                ],
                onChanged: (v) {
                  if (v != null) settings.setQuality(v);
                },
              ),
            ),
            SwitchListTile(
              title: const Text('Otomatis lanjut episode'),
              value: settings.autoNext,
              onChanged: settings.setAutoNext,
            ),
            SwitchListTile(
              title: const Text('Hemat data'),
              subtitle: const Text('Utamakan 360p'),
              value: settings.dataSaver,
              onChanged: settings.setDataSaver,
            ),
            const Divider(),
            const _PushSwitch(
              title: 'Notifikasi anime baru',
              read: PushService.releasesEnabled,
              write: PushService.setReleases,
            ),
            const _PushSwitch(
              title: 'Notifikasi tag & balasan komunitas',
              read: PushService.communityEnabled,
              write: PushService.setCommunity,
            ),
            ListTile(
              leading: const Icon(Icons.system_update_rounded),
              title: const Text('Cek update'),
              onTap: () => checkForUpdate(context, manual: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _PushSwitch extends StatefulWidget {
  const _PushSwitch(
      {required this.title, required this.read, required this.write});

  final String title;
  final Future<bool> Function() read;
  final Future<void> Function(bool) write;

  @override
  State<_PushSwitch> createState() => _PushSwitchState();
}

class _PushSwitchState extends State<_PushSwitch> {
  bool _value = true;

  @override
  void initState() {
    super.initState();
    widget.read().then((v) {
      if (mounted) setState(() => _value = v);
    });
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
        title: Text(widget.title),
        value: _value,
        onChanged: (v) {
          setState(() => _value = v);
          widget.write(v);
        },
      );
}

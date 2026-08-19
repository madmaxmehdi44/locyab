import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../application/app_runtime_state.dart';
import '../application/application_runtime.dart';
import '../domain/app_mode.dart';
import '../domain/transmission_interval.dart';

/// Minimal mode selection screen shown at application startup.
class ModeSelectionScreen extends StatefulWidget {
  final ApplicationRuntime app;

  const ModeSelectionScreen({super.key, required this.app});

  @override
  State<ModeSelectionScreen> createState() => _ModeSelectionScreenState();
}

class _ModeSelectionScreenState extends State<ModeSelectionScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Locyab')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Choose your mode', style: TextStyle(fontSize: 20)),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => _selectMode(context, AppMode.client),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              child: const Text('Client'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _selectMode(context, AppMode.server),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              child: const Text('Server'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectMode(BuildContext context, AppMode mode) async {
    await widget.app.switchToClient();
    if (mode == AppMode.client) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ClientScreen(app: widget.app)),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ServerScreen(app: widget.app)),
      );
    }
  }
}

/// Minimal Client mode screen — exercises the real Client runtime.
class ClientScreen extends StatefulWidget {
  final ApplicationRuntime app;

  const ClientScreen({super.key, required this.app});

  @override
  State<ClientScreen> createState() => _ClientScreenState();
}

class _ClientScreenState extends State<ClientScreen> {
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPhoneNumber();
    widget.app.stateStream.listen((_) => setState(() {}));
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadPhoneNumber() async {
    final phone = await widget.app.getServerPhoneNumber();
    if (phone != null && mounted) {
      _phoneController.text = phone;
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientState = widget.app.clientState;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Client'),
        actions: [
          TextButton(
            onPressed: () => _showModeSwitchDialog(context),
            child: const Text('Switch to Server'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPhoneSection(),
            const SizedBox(height: 16),
            _buildLocationSection(clientState),
            const SizedBox(height: 16),
            _buildIntervalSection(),
            const SizedBox(height: 16),
            _buildControlSection(clientState),
            const SizedBox(height: 16),
            _buildStatusSection(clientState),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Server phone number',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            hintText: '+1234567890',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _savePhone(),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: _savePhone, child: const Text('Save')),
      ],
    );
  }

  Widget _buildLocationSection(ClientTransmissionState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Current location',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: state.lastKnownLocation != null
              ? Text(
                  '${state.lastKnownLocation!.latitude.toStringAsFixed(6)},'
                  '${state.lastKnownLocation!.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(fontSize: 16),
                )
              : const Text(
                  'No location available',
                  style: TextStyle(color: Colors.grey),
                ),
        ),
      ],
    );
  }

  Widget _buildIntervalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Transmission interval',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StatefulBuilder(
          builder: (context, setInnerState) {
            final current = widget.app.getTransmissionInterval();
            return Wrap(
              spacing: 8,
              children: [
                _intervalOption(
                  '5 min',
                  TransmissionInterval.fromMinutes(5),
                  current,
                  setInnerState,
                ),
                _intervalOption(
                  '15 min',
                  TransmissionInterval.fromMinutes(15),
                  current,
                  setInnerState,
                ),
                _intervalOption(
                  '30 min',
                  TransmissionInterval.fromMinutes(30),
                  current,
                  setInnerState,
                ),
                _intervalOption(
                  '1 hour',
                  TransmissionInterval.fromMinutes(60),
                  current,
                  setInnerState,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _intervalOption(
    String label,
    TransmissionInterval interval,
    TransmissionInterval? current,
    void Function() onChanged,
  ) {
    final isSelected = current != null && current.seconds == interval.seconds;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        if (!isSelected) {
          widget.app.setTransmissionInterval(interval);
          onChanged();
        }
      },
    );
  }

  Widget _buildControlSection(ClientTransmissionState state) {
    final isActive = state.isActive;
    final isTransmitting = state.isTransmitting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Control', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            ElevatedButton(
              onPressed: isActive && !isTransmitting
                  ? () => widget.app.stopTransmission()
                  : null,
              child: const Text('Stop'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: !isActive ? () => widget.app.startTransmission() : null,
              child: const Text('Start'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusSection(ClientTransmissionState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Status', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _statusColor(state),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_statusLabel(state),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 4),
                Text(state.errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
              if (state.lastSentAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Last sent: ${state.lastSentAt}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Color _statusColor(ClientTransmissionState state) {
    switch (state.kind) {
      case ClientTransmissionStateKind.idle:
        return Colors.green.shade100;
      case ClientTransmissionStateKind.acquiringLocation:
      case ClientTransmissionStateKind.sendingSms:
        return Colors.blue.shade100;
      case ClientTransmissionStateKind.sent:
        return Colors.green.shade100;
      case ClientTransmissionStateKind.failed:
        return Colors.red.shade100;
      case ClientTransmissionStateKind.stopped:
        return Colors.grey.shade200;
      case ClientTransmissionStateKind.configurationError:
        return Colors.orange.shade100;
    }
  }

  String _statusLabel(ClientTransmissionState state) {
    switch (state.kind) {
      case ClientTransmissionStateKind.idle:
        return 'Idle — ready to transmit';
      case ClientTransmissionStateKind.acquiringLocation:
        return 'Acquiring location...';
      case ClientTransmissionStateKind.sendingSms:
        return 'Sending SMS...';
      case ClientTransmissionStateKind.sent:
        return 'Sent successfully';
      case ClientTransmissionStateKind.failed:
        return 'Transmission failed';
      case ClientTransmissionStateKind.stopped:
        return 'Stopped';
      case ClientTransmissionStateKind.configurationError:
        return 'Configuration error';
    }
  }

  Future<void> _savePhone() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) return;
    await widget.app.setServerPhoneNumber(phone);
    setState(() {});
  }

  void _showModeSwitchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Switch mode'),
        content: const Text('Switch to Server mode?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.app.switchToServer();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ServerScreen(app: widget.app)),
              );
            },
            child: const Text('Switch'),
          ),
        ],
      ),
    );
  }
}

/// Minimal Server mode screen — exercises the real Server runtime.
class ServerScreen extends StatefulWidget {
  final ApplicationRuntime app;

  const ServerScreen({super.key, required this.app});

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen> {
  @override
  void initState() {
    super.initState();
    widget.app.stateStream.listen((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final serverState = widget.app.serverState;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Server'),
        actions: [
          TextButton(
            onPressed: () => _showModeSwitchDialog(context),
            child: const Text('Switch to Client'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusSection(serverState),
            const SizedBox(height: 16),
            _buildLocationSection(serverState),
            const SizedBox(height: 16),
            _buildStatsSection(serverState),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSection(ServerReceiveState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Receive status',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _statusColor(state),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(state.statusMessage, style: const TextStyle(fontSize: 14)),
        ),
      ],
    );
  }

  Widget _buildLocationSection(ServerReceiveState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Latest Client location',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: state.lastValidLocation != null
              ? Column(
                  children: [
                    Text(
                      'Latitude: ${state.lastValidLocation!.latitude.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Text(
                      'Longitude: ${state.lastValidLocation!.longitude.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                )
              : const Text(
                  'No location received yet',
                  style: TextStyle(color: Colors.grey),
                ),
        ),
      ],
    );
  }

  Widget _buildStatsSection(ServerReceiveState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Statistics', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('Valid messages received: ${state.validMessagesReceived}'),
        if (state.lastReceivedAt != null)
          Text('Last received: ${state.lastReceivedAt}'),
        if (state.lastSender != null) Text('Last sender: ${state.lastSender}'),
      ],
    );
  }

  Color _statusColor(ServerReceiveState state) {
    switch (state.kind) {
      case ServerReceiveStateKind.listening:
        return Colors.blue.shade100;
      case ServerReceiveStateKind.validLocationReceived:
        return Colors.green.shade100;
      case ServerReceiveStateKind.invalidMessage:
        return Colors.orange.shade100;
      case ServerReceiveStateKind.receiveError:
        return Colors.red.shade100;
    }
  }

  void _showModeSwitchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Switch mode'),
        content: const Text('Switch to Client mode?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.app.switchToClient();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ClientScreen(app: widget.app)),
              );
            },
            child: const Text('Switch'),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../application/application_runtime.dart';
import '../domain/app_mode.dart';
import '../domain/transmission_interval.dart';

class LocyabHomeScreen extends StatelessWidget {
  final ApplicationRuntime application;

  const LocyabHomeScreen({super.key, required this.application});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Locyab'),
        actions: [
          TextButton(
            onPressed: () => application.switchToClient(),
            child: const Text('Client'),
          ),
          TextButton(
            onPressed: () => application.switchToServer(),
            child: const Text('Server'),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (application.mode == AppMode.client) {
      return _buildClient(context);
    } else {
      return _buildServer(context);
    }
  }

  Widget _buildClient(BuildContext context) {
    final state = application.clientState;
    final interval = application.transmissionInterval;
    final serverPhone = application.serverPhoneNumber;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mode: Client',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text('Status: ${state.statusMessage}'),
          const SizedBox(height: 8),
          if (state.lastKnownLocation != null)
            Text(
              'Location: ${state.lastKnownLocation!.latitude.toStringAsFixed(6)}, '
              '${state.lastKnownLocation!.longitude.toStringAsFixed(6)}',
            ),
          const SizedBox(height: 8),
          Text('Last sent: ${state.lastSentAt?.toString() ?? "never"}'),
          const SizedBox(height: 16),
          const Text(
            'Server Phone Number:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: TextEditingController(text: serverPhone ?? ''),
                  decoration: const InputDecoration(
                    hintText: '+123****7890',
                    prefixText: '+',
                  ),
                  onSubmitted: (value) {
                    application.updateServerPhoneNumber(value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: serverPhone != null && serverPhone.isNotEmpty
                    ? () => application.updateServerPhoneNumber('')
                    : null,
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Transmission Interval:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          DropdownButton<TransmissionInterval>(
            value: _intervalOption(interval),
            isExpanded: true,
            items: [
              _dropdownItem(TransmissionInterval.fromMinutes(1), '1 min'),
              _dropdownItem(TransmissionInterval.fromMinutes(5), '5 min'),
              _dropdownItem(TransmissionInterval.fromMinutes(15), '15 min'),
              _dropdownItem(TransmissionInterval.fromMinutes(30), '30 min'),
              _dropdownItem(TransmissionInterval.fromMinutes(60), '1 hour'),
              _dropdownItem(TransmissionInterval.fromMinutes(120), '2 hours'),
              _dropdownItem(TransmissionInterval.fromMinutes(600), '10 hours'),
              _dropdownItem(TransmissionInterval.fromMinutes(1440), '1 day'),
            ],
            onChanged: (TransmissionInterval? value) {
              if (value != null) {
                application.updateTransmissionInterval(value);
              }
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () => application.startTransmission(),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => application.stopTransmission(),
                icon: const Icon(Icons.stop),
                label: const Text('Stop'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServer(BuildContext context) {
    final state = application.serverState;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mode: Server',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text('Status: ${state.statusMessage}'),
          const SizedBox(height: 8),
          if (state.lastValidLocation != null)
            Text(
              'Latest Location: ${state.lastValidLocation!.latitude.toStringAsFixed(6)}, '
              '${state.lastValidLocation!.longitude.toStringAsFixed(6)}',
            ),
          const SizedBox(height: 8),
          if (state.lastReceivedAt != null)
            Text('Last Received: ${_formatDateTime(state.lastReceivedAt!)}'),
          const SizedBox(height: 8),
          Text('Messages Received: ${state.validMessagesReceived}'),
          const SizedBox(height: 8),
          if (state.lastSender != null) Text('From: ${state.lastSender}'),
          const SizedBox(height: 16),
          const Text(
            'Listen for SMS:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            title: const Text('Enable Listening'),
            value: state.isListening,
            onChanged: (value) {
              if (value) {
                application.startListening();
              } else {
                application.stopListening();
              }
            },
          ),
        ],
      ),
    );
  }

  TransmissionInterval _intervalOption(TransmissionInterval? current) {
    return current ?? TransmissionInterval.fromMinutes(5);
  }

  DropdownMenuItem<TransmissionInterval> _dropdownItem(
    TransmissionInterval value,
    String label,
  ) {
    return DropdownMenuItem<TransmissionInterval>(
      value: value,
      child: Text(label),
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}/${dt.month}/${dt.day} ${dt.hour}:${dt.minute}:${dt.second}';
  }
}

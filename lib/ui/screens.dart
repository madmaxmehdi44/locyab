import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../application/application_runtime.dart';
import '../application/app_runtime_state.dart';
import '../domain/app_mode.dart';
import '../domain/lat_lng.dart';
import '../domain/transmission_interval.dart';
import '../theme/app_theme.dart';
import 'components.dart';
import 'status_colors.dart';

class LocyabPages extends StatefulWidget {
  final ApplicationRuntime application;

  const LocyabPages({super.key, required this.application});

  @override
  State<LocyabPages> createState() => _LocyabPagesState();
}

class _LocyabPagesState extends State<LocyabPages>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _showStartup = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await widget.application.initialize();
      if (!mounted) return;
      setState(() {
        _showStartup =
            widget.application.mode != AppMode.client &&
            widget.application.mode != AppMode.server;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _showStartup = true;
      });
    }
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) return;
    final index = _tabController.index;
    if (index == 0) {
      if (widget.application.mode != AppMode.client) {
        widget.application.switchToClient();
      }
    } else if (index == 1) {
      if (widget.application.mode != AppMode.server) {
        widget.application.switchToServer();
      }
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    widget.application.dispose();
    super.dispose();
  }

  bool get _isClientMode => widget.application.mode == AppMode.client;

  bool get _isServerMode => widget.application.mode == AppMode.server;

  @override
  Widget build(BuildContext context) {
    final color = context.surfaceTint;
    return Scaffold(
      body: Stack(
        children: [
          TabBarView(
            controller: _tabController,
            children: [
              _buildClientTab(),
              _buildServerTab(),
              _buildSettingsTab(),
            ],
          ),
          if (_showStartup) _buildStartupOverlay(context),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(color),
    );
  }

  Widget _buildStartupOverlay(BuildContext context) {
    final color = context.primary;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => _selectMode(context, AppMode.client),
      child: Container(
        color: context.scaffoldBackgroundColor.withAlpha(0xE6),
        child: SafeArea(
          child: FadeInWidget(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: spacingX24,
                vertical: spacingX32,
              ),
              child: SizedBox(
                width: 340,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: spacingX16),
                    Text(
                      'Locyab',
                      style: context.display.copyWith(
                        color: context.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: spacingX8),
                    Text(
                      'Location sharing via SMS.\nTwo phones. One connection.',
                      style: context.body.copyWith(
                        color: context.textSecondary,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: spacingX32),
                    Container(
                      decoration: BoxDecoration(
                        color: context.surface,
                        borderRadius: BorderRadius.circular(radiusX24),
                        boxShadow: [
                          BoxShadow(
                            color: color.withAlpha(15),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _modeCard(
                            context,
                            icon: Icons.location_on_outlined,
                            title: 'Client',
                            subtitle: 'Send your location',
                            description:
                                'Transmit GPS coordinates to a Server phone via SMS on a configurable interval.',
                            color: color,
                            onTap: () => _selectMode(context, AppMode.client),
                          ),
                          const SizedBox(height: spacingX16),
                          const Divider(height: 1, color: Colors.transparent),
                          const SizedBox(height: spacingX16),
                          _modeCard(
                            context,
                            icon: Icons.map_outlined,
                            title: 'Server',
                            subtitle: 'Receive locations',
                            description:
                                'Listen for incoming SMS from Clients and display their location.',
                            color: color,
                            onTap: () => _selectMode(context, AppMode.server),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: spacingX24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radiusX20),
        child: Padding(
          padding: const EdgeInsets.all(spacingX16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(radiusX12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: spacingX14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.title.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: spacingX2),
                    Text(
                      subtitle,
                      style: context.body.copyWith(
                        color: color.withAlpha(200),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: spacingX6),
                    Text(
                      description,
                      style: context.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.textTertiary, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(Color color) {
    return Container(
      decoration: BoxDecoration(
        color: context.surface,
        border: Border(top: BorderSide(color: context.divider, width: 1)),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxTabIndicator(
          color: color,
          borderRadius: BorderRadius.circular(radiusX32),
        ),
        labelColor: color,
        unselectedLabelColor: context.textTertiary,
        tabs: [
          _buildTab('Client', Icons.location_on_outlined),
          _buildTab('Server', Icons.map_outlined),
          _buildTab('Settings', Icons.settings_outlined),
        ],
      ),
    );
  }

  Widget _buildTab(String label, IconData icon) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: spacingX6),
          Text(
            label,
            style: context.label.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientTab() => ConsumerClient(application: widget.application);
  Widget _buildServerTab() => ConsumerServer(application: widget.application);
  Widget _buildSettingsTab() =>
      ConsumerSettings(application: widget.application);

  Future<void> _selectMode(BuildContext context, AppMode mode) async {
    await widget.application.switchToMode(mode);
    if (!mounted) return;
    setState(() {
      _showStartup = false;
      if (mode == AppMode.client) {
        _tabController.animateTo(0);
      } else {
        _tabController.animateTo(1);
      }
    });
  }
}

class FadeInWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  const FadeInWidget({
    super.key,
    required this.child,
    this.duration = motionEntrance,
  });
  @override
  State<FadeInWidget> createState() => _FadeInWidgetState();
}

class _FadeInWidgetState extends State<FadeInWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.5, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, child) {
        return Opacity(opacity: _opacity.value, child: child);
      },
      child: widget.child,
    );
  }
}

class BoxTabIndicator extends Decoration {
  final Color color;
  final BorderRadius borderRadius;
  const BoxTabIndicator({
    required this.color,
    this.borderRadius = BorderRadius.zero,
  });
  @override
  BoxPainter createBoxPainter([VoidCallback? onRequestPaint]) {
    return _BoxTabPainter(
      color: color,
      borderRadius: borderRadius,
      onRequestPaint: onRequestPaint,
    );
  }
}

class _BoxTabPainter extends BoxPainter {
  final Color color;
  final BorderRadius borderRadius;
  _BoxTabPainter({
    required this.color,
    required this.borderRadius,
    VoidCallback? onRequestPaint,
  }) : super(onRequestPaint);
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final s = configuration.size;
    if (s == null || s.isEmpty) return;
    final rect = RRect.fromRectAndRadius(offset & s, borderRadius.topLeft);
    canvas.drawRRect(rect, Paint()..color = color);
  }
}

class ConsumerClient extends StatelessWidget {
  final ApplicationRuntime application;
  const ConsumerClient({super.key, required this.application});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Client'),
        backgroundColor: context.surface,
        foregroundColor: context.textPrimary,
      ),
      body: StreamBuilder<AppRuntimeState>(
        stream: application.stateStream,
        initialData: application.state,
        builder: (context, snapshot) {
          final state = snapshot.data?.clientState;
          if (state == null) return const Center(child: Text('Loading...'));
          return _buildClientBody(context, state);
        },
      ),
    );
  }

  Widget _buildClientBody(BuildContext context, ClientTransmissionState state) {
    final isIdle = state.kind == ClientTransmissionStateKind.idle;
    final isSending = state.kind == ClientTransmissionStateKind.sendingSms;
    final isSmsBlocked = state.errorMessage != null &&
        state.errorMessage!.contains('SMS BLOCKED FOR DIAGNOSTIC VERIFICATION');
    final canStart =
        state.kind == ClientTransmissionStateKind.stopped ||
        state.kind == ClientTransmissionStateKind.idle ||
        state.kind == ClientTransmissionStateKind.configurationError;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(spacingX16),
        children: [
          // Status header row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Send location', style: context.headline),
                    const SizedBox(height: spacingX4),
                    Text(
                      state.statusMessage,
                      style: context.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: state.statusMessage,
                dotColor: _statusColor(state.kind, 'dot'),
                bgColor: _statusColor(state.kind, 'bg'),
                textColor: _statusColor(state.kind, 'fg'),
              ),
            ],
          ),
          const SizedBox(height: spacingX20),
          // Hero location card
          if (state.lastKnownLocation != null)
            HeroLocationAction(
              location: state.lastKnownLocation!,
              kind: state.kind,
              statusText: state.statusMessage,
              isAcquiring:
                  state.kind == ClientTransmissionStateKind.acquiringLocation,
              isSending: isSending,
              canStart: canStart,
              onStart: () => application.startTransmission(),
              onStop: () => application.stopTransmission(),
            )
          else
            _locationCard(context, state),
          const SizedBox(height: spacingX16),
          // Transmission card
          _transmissionCard(context, state),
          const SizedBox(height: spacingX16),
          // Last sent card
          if (state.lastSentAt != null) _lastSentCard(context, state),
          const SizedBox(height: spacingX8),
        ],
      ),
    );
  }

  Color _statusColor(ClientTransmissionStateKind kind, String channel) {
    final color = switch (channel) {
      'dot' => ClientStatusColors.dot(kind),
      'bg' => ClientStatusColors.bg(kind),
      'fg' => ClientStatusColors.fg(kind),
      _ => Colors.transparent,
    };
    return color;
  }

  Widget _statusPill(BuildContext context, ClientTransmissionState state) {
    final config = _clientStatusConfig(state.kind);
    return AnimatedContainer(
      duration: motionNormal,
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(
        horizontal: spacingX10,
        vertical: spacingX6,
      ),
      decoration: BoxDecoration(
        color: config.bg,
        borderRadius: BorderRadius.circular(radiusXLarge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: config.dot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: spacingX6),
          Text(
            config.label,
            style: context.label.copyWith(
              color: config.fg,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  static _StatusConfig _clientStatusConfig(ClientTransmissionStateKind kind) {
    switch (kind) {
      case ClientTransmissionStateKind.idle:
        return const _StatusConfig(
          label: 'Ready',
          dot: Color(0xFF2E7D6B),
          bg: Color(0xFFD7EBE6),
          fg: Color(0xFF2E7D6B),
        );
      case ClientTransmissionStateKind.acquiringLocation:
        return const _StatusConfig(
          label: 'Acquiring',
          dot: Color(0xFFB8732A),
          bg: Color(0xFFF4E4D1),
          fg: Color(0xFFB8732A),
        );
      case ClientTransmissionStateKind.sendingSms:
        return const _StatusConfig(
          label: 'Sending',
          dot: Color(0xFF15395C),
          bg: Color(0xFFD6E2EE),
          fg: Color(0xFF15395C),
        );
      case ClientTransmissionStateKind.sent:
        return const _StatusConfig(
          label: 'Sent',
          dot: Color(0xFF2E7D6B),
          bg: Color(0xFFD7EBE6),
          fg: Color(0xFF2E7D6B),
        );
      case ClientTransmissionStateKind.failed:
        return const _StatusConfig(
          label: 'Failed',
          dot: Color(0xFFC4392B),
          bg: Color(0xFFF9DEDC),
          fg: Color(0xFFC4392B),
        );
      case ClientTransmissionStateKind.stopped:
        return const _StatusConfig(
          label: 'Stopped',
          dot: Color(0xFF5A6573),
          bg: Color(0xFFF0F3F6),
          fg: Color(0xFF5A6573),
        );
      case ClientTransmissionStateKind.configurationError:
        return const _StatusConfig(
          label: 'Error',
          dot: Color(0xFFC4392B),
          bg: Color(0xFFF9DEDC),
          fg: Color(0xFFC4392B),
        );
      case ClientTransmissionStateKind.smsBlockedForDiagnosticVerification:
        return const _StatusConfig(
          label: 'SMS BLOCKED',
          dot: Color(0xFFC4392B),
          bg: Color(0xFFF9DEDC),
          fg: Color(0xFFC4392B),
        );
    }
  }

  Widget _locationCard(BuildContext context, ClientTransmissionState state) {
    final hasLocation = state.lastKnownLocation != null;
    return Container(
      padding: const EdgeInsets.all(spacingX16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(radiusX16),
        boxShadow: [
          BoxShadow(
            color: context.primary.withAlpha(8),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.primary.withAlpha(15),
                  borderRadius: BorderRadius.circular(radiusX8),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  color: context.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: spacingX10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Location',
                      style: context.label.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: spacingX4),
                    if (hasLocation) ...[
                      _coordinateRow(context, state.lastKnownLocation!),
                    ] else ...[
                      Text(
                        state.kind ==
                                ClientTransmissionStateKind.acquiringLocation
                            ? 'Acquiring...'
                            : 'No location yet',
                        style: context.bodySmall.copyWith(
                          color: context.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _coordinateRow(BuildContext context, LatLng loc) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: spacingX10,
        vertical: spacingX6,
      ),
      decoration: BoxDecoration(
        color: context.surfaceVariant,
        borderRadius: BorderRadius.circular(radiusX8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LAT',
                  style: context.label.copyWith(
                    color: context.textTertiary,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: spacingX2),
                Text(
                  loc.latitude.toStringAsFixed(6),
                  style: context.mono.copyWith(
                    color: context.textPrimary,
                    fontSize: 14,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: spacingX12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LNG',
                  style: context.label.copyWith(
                    color: context.textTertiary,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: spacingX2),
                Text(
                  loc.longitude.toStringAsFixed(6),
                  style: context.mono.copyWith(
                    color: context.textPrimary,
                    fontSize: 14,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _transmissionCard(
    BuildContext context,
    ClientTransmissionState state,
  ) {
    final isSending = state.kind == ClientTransmissionStateKind.sendingSms;
    final canStart =
        state.kind == ClientTransmissionStateKind.stopped ||
        state.kind == ClientTransmissionStateKind.idle ||
        state.kind == ClientTransmissionStateKind.configurationError;
    return Container(
      padding: const EdgeInsets.all(spacingX16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(radiusX16),
        boxShadow: [
          BoxShadow(
            color: context.primary.withAlpha(8),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.secondary.withAlpha(15),
                  borderRadius: BorderRadius.circular(radiusX8),
                ),
                child: Icon(
                  Icons.sms_outlined,
                  color: context.secondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: spacingX10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transmission',
                      style: context.label.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: spacingX4),
                    Text(
                      state.currentInterval?.description ?? '15 min',
                      style: context.title.copyWith(color: context.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: spacingX12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Server phone',
                  style: context.label.copyWith(color: context.textSecondary),
                ),
              ),
              const SizedBox(width: spacingX8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: context.surfaceVariant,
                    borderRadius: BorderRadius.circular(radiusX10),
                  ),
                  child: TextField(
                    controller: TextEditingController(
                      text: application.serverPhoneNumber ?? '',
                    ),
                    decoration: const InputDecoration(
                      hintText: '+123****7890',
                      hintStyle: TextStyle(fontSize: 13),
                      border: InputBorder.none,
                    ),
                    style: context.body.copyWith(fontFamily: 'monospace'),
                    onSubmitted: (v) => application.updateServerPhoneNumber(v),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: spacingX12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Interval',
                  style: context.label.copyWith(color: context.textSecondary),
                ),
              ),
              const SizedBox(width: spacingX8),
              Expanded(
                child: DropdownButton<TransmissionInterval>(
                  value: application.transmissionInterval,
                  underline: const SizedBox(),
                  items:
                      [
                            TransmissionInterval.fromMinutes(1),
                            TransmissionInterval.fromMinutes(5),
                            TransmissionInterval.fromMinutes(15),
                            TransmissionInterval.fromMinutes(30),
                            TransmissionInterval.fromMinutes(60),
                            TransmissionInterval.fromMinutes(120),
                            TransmissionInterval.fromMinutes(600),
                            TransmissionInterval.fromMinutes(1440),
                          ]
                          .map(
                            (iv) => DropdownMenuItem(
                              value: iv,
                              child: Text(iv.description),
                            ),
                          )
                          .toList(),
                  onChanged: (v) {
                    if (v != null) application.updateTransmissionInterval(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: spacingX16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: canStart
                      ? () => application.startTransmission()
                      : null,
                  icon: isSending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_arrow),
                  label: Text(isSending ? '' : 'Start'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
              const SizedBox(width: spacingX10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => application.stopTransmission(),
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lastSentCard(BuildContext context, ClientTransmissionState state) {
    return Container(
      margin: const EdgeInsets.only(top: spacingX8),
      padding: const EdgeInsets.all(spacingX12),
      decoration: BoxDecoration(
        color: context.success.withAlpha(12),
        borderRadius: BorderRadius.circular(radiusX12),
        border: Border.all(color: context.success.withAlpha(30)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: context.success, size: 14),
          const SizedBox(width: spacingX8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last sent',
                  style: context.label.copyWith(color: context.textSecondary),
                ),
                const SizedBox(height: spacingX2),
                Text(
                  _formatDateTime(state.lastSentAt!),
                  style: context.bodySmall.copyWith(fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
          const SizedBox(width: spacingX8),
          Text(
            'OK',
            style: context.label.copyWith(
              color: context.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}/${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _StatusConfig {
  final String label;
  final Color dot;
  final Color bg;
  final Color fg;
  const _StatusConfig({
    required this.label,
    required this.dot,
    required this.bg,
    required this.fg,
  });
}

class ConsumerServer extends StatelessWidget {
  final ApplicationRuntime application;
  const ConsumerServer({super.key, required this.application});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Server'),
        backgroundColor: context.surface,
        foregroundColor: context.textPrimary,
      ),
      body: StreamBuilder<AppRuntimeState>(
        stream: application.stateStream,
        initialData: application.state,
        builder: (context, snapshot) {
          final state = snapshot.data?.serverState;
          if (state == null) return const Center(child: Text('Loading...'));
          return _buildServerBody(context, state);
        },
      ),
    );
  }

  Widget _buildServerBody(BuildContext context, ServerReceiveState state) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(spacingX16),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Receive locations', style: context.headline),
                    const SizedBox(height: spacingX4),
                    Text(
                      state.statusMessage,
                      style: context.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SMSWaitingIndicator(
                isActive: state.isListening,
                lastSender: state.lastSender,
                messagesReceived: state.validMessagesReceived,
              ),
            ],
          ),
          const SizedBox(height: spacingX20),
          if (state.lastValidLocation != null)
            _receivedLocationCard(context, state),
          const SizedBox(height: spacingX16),
          _receiveStatusCard(context, state),
          const SizedBox(height: spacingX16),
          _listenCard(context, state),
        ],
      ),
    );
  }

  static _StatusConfig _serverStatusConfig(ServerReceiveStateKind kind) {
    switch (kind) {
      case ServerReceiveStateKind.notListening:
        return const _StatusConfig(
          label: 'Not listening',
          dot: Color(0xFF5A6573),
          bg: Color(0xFFF0F3F6),
          fg: Color(0xFF5A6573),
        );
      case ServerReceiveStateKind.listening:
        return const _StatusConfig(
          label: 'Listening',
          dot: Color(0xFF2E7D6B),
          bg: Color(0xFFD7EBE6),
          fg: Color(0xFF2E7D6B),
        );
      case ServerReceiveStateKind.validLocationReceived:
        return const _StatusConfig(
          label: 'Received',
          dot: Color(0xFF15395C),
          bg: Color(0xFFD6E2EE),
          fg: Color(0xFF15395C),
        );
      case ServerReceiveStateKind.invalidMessage:
        return const _StatusConfig(
          label: 'Ignored',
          dot: Color(0xFFB8732A),
          bg: Color(0xFFF4E4D1),
          fg: Color(0xFFB8732A),
        );
      case ServerReceiveStateKind.receiveError:
        return const _StatusConfig(
          label: 'Error',
          dot: Color(0xFFC4392B),
          bg: Color(0xFFF9DEDC),
          fg: Color(0xFFC4392B),
        );
    }
  }

  Widget _receivedLocationCard(BuildContext context, ServerReceiveState state) {
    final loc = state.lastValidLocation!;
    return Container(
      padding: const EdgeInsets.all(spacingX16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(radiusX16),
        boxShadow: [
          BoxShadow(
            color: context.primary.withAlpha(8),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.primary.withAlpha(15),
                  borderRadius: BorderRadius.circular(radiusX8),
                ),
                child: Icon(
                  Icons.location_on,
                  color: context.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: spacingX10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latest location',
                      style: context.label.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: spacingX6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: spacingX12,
                        vertical: spacingX8,
                      ),
                      decoration: BoxDecoration(
                        color: context.surfaceVariant,
                        borderRadius: BorderRadius.circular(radiusX8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'LAT',
                                style: context.label.copyWith(
                                  color: context.textTertiary,
                                  fontSize: 9,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'LNG',
                                style: context.label.copyWith(
                                  color: context.textTertiary,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: spacingX4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  loc.latitude.toStringAsFixed(6),
                                  style: context.mono.copyWith(
                                    color: context.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(width: spacingX12),
                              Expanded(
                                child: Text(
                                  loc.longitude.toStringAsFixed(6),
                                  style: context.mono.copyWith(
                                    color: context.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 1, color: Colors.transparent),
          Padding(
            padding: const EdgeInsets.all(spacingX16),
            child: Row(
              children: [
                Icon(Icons.access_time, color: context.textTertiary, size: 13),
                const SizedBox(width: spacingX4),
                Expanded(
                  child: Text(
                    'Received: ${_formatDateTime(state.lastReceivedAt!)}',
                    style: context.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(spacingX16),
            child: Row(
              children: [
                Icon(
                  Icons.person_outline,
                  color: context.textTertiary,
                  size: 13,
                ),
                const SizedBox(width: spacingX4),
                Expanded(
                  child: Text(
                    'From: ${state.lastSender ?? 'unknown'}',
                    style: context.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiveStatusCard(BuildContext context, ServerReceiveState state) {
    return Row(
      children: [
        Expanded(
          child: _statTile(
            context,
            'Valid messages',
            '${state.validMessagesReceived}',
            Icons.check_circle_outline,
            Color(0xFF2E7D6B),
          ),
        ),
        const SizedBox(width: spacingX12),
        Expanded(
          child: _statTile(
            context,
            'Last update',
            state.lastReceivedAt != null
                ? _formatDateTime(state.lastReceivedAt!)
                : '—',
            Icons.access_time,
            Color(0xFF5A6573),
          ),
        ),
      ],
    );
  }

  Widget _statTile(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(spacingX10),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(radiusX10),
        border: Border.all(color: context.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withAlpha(15),
              borderRadius: BorderRadius.circular(radiusX6),
            ),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: spacingX8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: context.label.copyWith(
                    color: context.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: spacingX2),
                Text(
                  value,
                  style: context.body.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _listenCard(BuildContext context, ServerReceiveState state) {
    return Container(
      padding: const EdgeInsets.all(spacingX16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(radiusX16),
        boxShadow: [
          BoxShadow(
            color: context.primary.withAlpha(8),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.secondary.withAlpha(15),
                  borderRadius: BorderRadius.circular(radiusX8),
                ),
                child: Icon(
                  Icons.notification_important_outlined,
                  color: context.secondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: spacingX10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SMS listening',
                      style: context.label.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: spacingX2),
                    Text(
                      state.isListening
                          ? 'Receiving incoming SMS'
                          : 'Tap to start receiving',
                      style: context.body.copyWith(
                        color: state.isListening
                            ? context.secondary
                            : context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: spacingX12),
          Row(
            children: [
              Expanded(
                child: CupertinoSwitch(
                  value: state.isListening,
                  activeTrackColor: context.secondary,
                  onChanged: (v) {
                    if (v) {
                      application.startListening();
                    } else {
                      application.stopListening();
                    }
                  },
                ),
              ),
              const SizedBox(width: spacingX8),
              Text(
                state.isListening ? 'On' : 'Off',
                style: context.title.copyWith(
                  color: state.isListening
                      ? context.secondary
                      : context.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) =>
      '${dt.year}/${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
}

class ConsumerSettings extends StatelessWidget {
  final ApplicationRuntime application;
  const ConsumerSettings({super.key, required this.application});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: context.surface,
        foregroundColor: context.textPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(spacingX16),
        children: [
          _sectionHeader(context, 'Connection'),
          _settingsRow(
            context,
            icon: Icons.numbers,
            title: 'Server phone number',
            subtitle: application.serverPhoneNumber ?? 'Not configured',
          ),
          _settingsRow(
            context,
            icon: Icons.timer,
            title: 'Transmission interval',
            subtitle: application.transmissionInterval?.description ?? '15 min',
          ),
          const SizedBox(height: spacingX20),
          _sectionHeader(context, 'Appearance'),
          _settingsRow(
            context,
            icon: Icons.palette_outlined,
            title: 'Theme',
            subtitle: 'System',
          ),
          const SizedBox(height: spacingX20),
          _sectionHeader(context, 'About'),
          _settingsRow(
            context,
            icon: Icons.info_outlined,
            title: 'Diagnostics',
            subtitle: 'Version 1.0.0',
          ),
          const SizedBox(height: spacingX32),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        spacingX16,
        spacingX16,
        spacingX16,
        spacingX8,
      ),
      child: Text(
        title,
        style: context.label.copyWith(
          color: context.primary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _settingsRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radiusX10),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: spacingX16,
            vertical: spacingX10,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.primary.withAlpha(12),
                  borderRadius: BorderRadius.circular(radiusX8),
                ),
                child: Icon(icon, color: context.primary, size: 16),
              ),
              const SizedBox(width: spacingX12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.body.copyWith(
                        color: context.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: spacingX1),
                      Text(
                        subtitle,
                        style: context.bodySmall.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.textTertiary, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

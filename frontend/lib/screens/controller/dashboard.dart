import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/config_provider.dart';
import 'alert_history.dart';
import 'config_edit_screen.dart';

class ControllerDashboard extends StatefulWidget {
  const ControllerDashboard({super.key});

  @override
  State<ControllerDashboard> createState() => _ControllerDashboardState();
}

class _ControllerDashboardState extends State<ControllerDashboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final configProvider = Provider.of<ConfigProvider>(context, listen: false);
    await configProvider.loadDevices();
    await configProvider.fetchEvents();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('婴儿监护控制端'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AlertHistoryScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
          ),
        ],
      ),
      body: Consumer2<AuthProvider, ConfigProvider>(
        builder: (context, auth, config, child) {
          final unacknowledgedCount = config.events.where((e) => !e.acknowledged).length;
          
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        '欢迎，${auth.user?.nickname ?? auth.user?.phone}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '已绑定 ${config.devices.length} 个设备',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              ),
              
              if (unacknowledgedCount > 0)
                Card(
                  color: Colors.red.shade50,
                  child: ListTile(
                    leading: const Icon(Icons.warning, color: Colors.red),
                    title: Text('有 $unacknowledgedCount 条未确认警报'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AlertHistoryScreen()),
                    ),
                  ),
                ),
              
              const SizedBox(height: 24),
              
              const Text('我的设备', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              
              if (config.devices.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.add_circle, size: 48, color: Colors.grey),
                        const SizedBox(height: 8),
                        const Text('暂无设备，请添加监控设备'),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => _showAddDeviceDialog(context),
                          icon: const Icon(Icons.add),
                          label: const Text('添加设备'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...config.devices.map((device) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        device.deviceType == 'monitor' ? Icons.camera_alt : Icons.phone_android,
                      ),
                      title: Text(device.deviceName ?? '未命名设备'),
                      subtitle: Text('${device.deviceType == 'monitor' ? '监控端' : '控制端'} • ${device.status}'),
                      trailing: device.deviceType == 'monitor'
                          ? ElevatedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ConfigEditScreen(deviceId: device.id),
                                ),
                              ),
                              child: const Text('配置'),
                            )
                          : null,
                    ),
                  );
                }),
              
              const SizedBox(height: 24),
              
              const Text('最近警报', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              
              if (config.events.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(Icons.notifications_none, size: 48, color: Colors.grey),
                          const SizedBox(height: 8),
                          Text('暂无警报', style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...config.events.take(5).map((event) {
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _getAlertColor(event.alertLevel),
                        child: Icon(
                          _getAlertIcon(event.scenarioId),
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      title: Text(event.scenarioName),
                      subtitle: Text('${_formatTime(event.createdAt)} • ${event.alertLevel}'),
                      trailing: event.acknowledged
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : TextButton(
                              onPressed: () => config.acknowledgeEvent(event.id),
                              child: const Text('确认'),
                            ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDeviceDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('添加设备'),
      ),
    );
  }

  void _showAddDeviceDialog(BuildContext context) {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('添加监控设备'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: '监控设备ID',
            hintText: '输入监控设备的ID',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          ElevatedButton(
            onPressed: () => _bindDevice(context, controller.text),
            child: const Text('绑定'),
          ),
        ],
      ),
    );
  }

  Future<void> _bindDevice(BuildContext context, String deviceId) async {
    Navigator.pop(context);
  }

  Color _getAlertColor(String level) {
    switch (level) {
      case 'urgent':
        return Colors.red;
      case 'warning':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  IconData _getAlertIcon(String scenarioId) {
    if (scenarioId.contains('crying')) return Icons.mic;
    if (scenarioId.contains('pose')) return Icons.accessibility_new;
    return Icons.warning;
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
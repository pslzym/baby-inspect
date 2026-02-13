import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/config_provider.dart';
import 'settings/performance_settings.dart';

class MonitorHomeScreen extends StatefulWidget {
  const MonitorHomeScreen({super.key});

  @override
  State<MonitorHomeScreen> createState() => _MonitorHomeScreenState();
}

class _MonitorHomeScreenState extends State<MonitorHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initMonitor();
    });
  }

  Future<void> _initMonitor() async {
    final configProvider = Provider.of<ConfigProvider>(context, listen: false);
    await configProvider.loadDevices();
    
    if (configProvider.devices.isNotEmpty) {
      final monitor = configProvider.devices.firstWhere(
        (d) => d.deviceType == 'monitor',
        orElse: () => configProvider.devices.first,
      );
      
      await configProvider.fetchConfig(monitor.id);
      configProvider.startPolling(monitor.id);
    }
  }

  @override
  void dispose() {
    Provider.of<ConfigProvider>(context, listen: false).stopPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('监控端'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PerformanceSettingsScreen()),
            ),
          ),
        ],
      ),
      body: Consumer<ConfigProvider>(
        builder: (context, config, child) {
          if (config.devices.isEmpty) {
            return const Center(child: Text('请先绑定设备'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.monitor_camera, size: 48),
                      const SizedBox(height: 8),
                      Text(
                        config.isMonitoring ? '监控运行中' : '监控已停止',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('状态: '),
                          Icon(
                            config.isMonitoring ? Icons.check_circle : Icons.cancel,
                            color: config.isMonitoring ? Colors.green : Colors.red,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              const Text('监控场景', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              
              ...config.config.scenarios.map((scenario) {
                return Card(
                  child: ListTile(
                    leading: Icon(
                      scenario.id == 'crying_detection' 
                          ? Icons.mic 
                          : Icons.accessibility_new,
                    ),
                    title: Text(scenario.name),
                    subtitle: Text('置信度阈值: ${scenario.sensitivity}'),
                    trailing: Switch(
                      value: scenario.enabled,
                      onChanged: (v) async {
                        scenario.enabled = v;
                        final deviceId = config.devices.firstWhere(
                          (d) => d.deviceType == 'monitor',
                        ).id;
                        await config.updateConfig(deviceId, config.config);
                      },
                    ),
                  ),
                );
              }),
              
              const SizedBox(height: 16),
              
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('性能统计', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text('检测帧率: ${performanceManager.settings.frameRate} fps'),
                      Text('模型质量: ${performanceManager.settings.modelQuality}'),
                      Text('省电模式: ${performanceManager.settings.powerSavingMode ? '开启' : '关闭'}'),
                      Text('平均推理时间: ${performanceManager.getPerformanceStats()['avg_inference_ms']}ms'),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
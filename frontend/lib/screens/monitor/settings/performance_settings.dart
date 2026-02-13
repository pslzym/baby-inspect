import 'package:flutter/material.dart';

class PerformanceSettingsScreen extends StatefulWidget {
  const PerformanceSettingsScreen({super.key});

  @override
  State<PerformanceSettingsScreen> createState() => _PerformanceSettingsScreenState();
}

class _PerformanceSettingsScreenState extends State<PerformanceSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('性能设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('检测帧率', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Slider(
            value: performanceManager.settings.frameRate.toDouble(),
            min: 5,
            max: 30,
            divisions: 5,
            label: '${performanceManager.settings.frameRate}fps',
            onChanged: (v) {
              setState(() => performanceManager.settings.frameRate = v.toInt());
            },
          ),
          
          const SizedBox(height: 24),
          
          const Text('模型质量', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'low', label: Text('低功耗')),
              ButtonSegment(value: 'balanced', label: Text('均衡')),
              ButtonSegment(value: 'high', label: Text('高精度')),
            ],
            selected: {performanceManager.settings.modelQuality},
            onSelectionChanged: (Set<String> newValue) {
              setState(() => performanceManager.settings.modelQuality = newValue.first);
            },
          ),
          
          const SizedBox(height: 24),
          
          SwitchListTile(
            title: const Text('省电模式'),
            subtitle: const Text('电量低于20%自动开启，降低帧率以节省电量'),
            value: performanceManager.settings.powerSavingMode,
            onChanged: (v) {
              setState(() {
                performanceManager.settings.powerSavingMode = v;
                if (v) {
                  performanceManager.enablePowerSavingMode();
                }
              });
            },
          ),
          
          const SizedBox(height: 24),
          
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('实时性能监控', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...performanceManager.getPerformanceStats().entries.map((e) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(e.key),
                          Text(e.value.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          ElevatedButton(
            onPressed: () {
              performanceManager.settings = PerformanceSettings();
              setState(() {});
            },
            child: const Text('恢复默认设置'),
          ),
        ],
      ),
    );
  }
}
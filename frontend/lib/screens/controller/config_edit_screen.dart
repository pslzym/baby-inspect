import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/config_provider.dart';
import '../../models/config.dart';

class ConfigEditScreen extends StatefulWidget {
  final String deviceId;
  
  const ConfigEditScreen({super.key, required this.deviceId});

  @override
  State<ConfigEditScreen> createState() => _ConfigEditScreenState();
}

class _ConfigEditScreenState extends State<ConfigEditScreen> {
  late MonitorConfig _config;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final configProvider = Provider.of<ConfigProvider>(context, listen: false);
    await configProvider.fetchConfig(widget.deviceId);
    setState(() {
      _config = configProvider.config;
    });
  }

  Future<void> _saveConfig() async {
    setState(() => _isSaving = true);
    
    final configProvider = Provider.of<ConfigProvider>(context, listen: false);
    final success = await configProvider.updateConfig(widget.deviceId, _config);
    
    setState(() => _isSaving = false);
    
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('配置已保存')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存失败')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('监控配置'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveConfig,
            child: _isSaving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('启用监控'),
            subtitle: const Text('关闭后将停止所有AI检测'),
            value: _config.enableMonitoring,
            onChanged: (v) => setState(() => _config.enableMonitoring = v),
          ),
          
          const Divider(),
          
          const Text('监控场景', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          
          ..._config.scenarios.map((scenario) => _buildScenarioTile(scenario)),
          
          const Divider(),
          
          const Text('通知设置', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          
          SwitchListTile(
            title: const Text('APP推送通知'),
            value: _config.notificationSettings.pushEnabled,
            onChanged: (v) => setState(() => _config.notificationSettings.pushEnabled = v),
          ),
          
          SwitchListTile(
            title: const Text('短信通知'),
            subtitle: const Text('重要警报将通过短信发送'),
            value: _config.notificationSettings.smsEnabled,
            onChanged: (v) => setState(() => _config.notificationSettings.smsEnabled = v),
          ),
          
          if (_config.notificationSettings.smsEnabled)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: const InputDecoration(
                  labelText: '紧急联系电话',
                  hintText: '+86138xxxxxxxx',
                ),
                keyboardType: TextInputType.phone,
                onChanged: (v) => _config.notificationSettings.emergencyPhone = v,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScenarioTile(ScenarioConfig scenario) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(scenario.name),
        subtitle: Text('通知方式: ${scenario.alertMethods.join(", ")}'),
        initiallyExpanded: false,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  title: const Text('启用该场景'),
                  value: scenario.enabled,
                  onChanged: (v) => setState(() => scenario.enabled = v),
                ),
                
                const SizedBox(height: 8),
                
                const Text('通知方式:', style: TextStyle(fontWeight: FontWeight.bold)),
                Wrap(
                  spacing: 8,
                  children: ['push', 'sms', 'call'].map((method) {
                    return FilterChip(
                      label: Text(_getMethodName(method)),
                      selected: scenario.alertMethods.contains(method),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            scenario.alertMethods.add(method);
                          } else {
                            scenario.alertMethods.remove(method);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                
                const SizedBox(height: 16),
                
                const Text('灵敏度:', style: TextStyle(fontWeight: FontWeight.bold)),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'low', label: Text('低')),
                    ButtonSegment(value: 'medium', label: Text('中')),
                    ButtonSegment(value: 'high', label: Text('高')),
                  ],
                  selected: {scenario.sensitivity},
                  onSelectionChanged: (Set<String> newValue) {
                    setState(() => scenario.sensitivity = newValue.first);
                  },
                ),
                
                const SizedBox(height: 16),
                
                SwitchListTile(
                  title: const Text('启用免打扰时段'),
                  subtitle: const Text('夜间22:00-07:00'),
                  value: scenario.quietHours?['enabled'] ?? false,
                  onChanged: (v) {
                    setState(() {
                      if (scenario.quietHours == null) {
                        scenario.quietHours = {'enabled': false, 'start': '22:00', 'end': '07:00'};
                      }
                      scenario.quietHours!['enabled'] = v;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getMethodName(String method) {
    switch (method) {
      case 'push': return 'APP推送';
      case 'sms': return '短信';
      case 'call': return '电话';
      default: return method;
    }
  }
}
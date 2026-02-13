import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/config_provider.dart';
import '../../models/event.dart';

class AlertHistoryScreen extends StatefulWidget {
  const AlertHistoryScreen({super.key});

  @override
  State<AlertHistoryScreen> createState() => _AlertHistoryScreenState();
}

class _AlertHistoryScreenState extends State<AlertHistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  int _offset = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadEvents();
    _scrollController.addListener(_loadMore);
  }

  Future<void> _loadEvents() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    
    final configProvider = Provider.of<ConfigProvider>(context, listen: false);
    await configProvider.fetchEvents(limit: 20, offset: 0);
    
    setState(() {
      _offset = 0;
      _isLoading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading) {
        setState(() => _isLoading = true);
        
        final configProvider = Provider.of<ConfigProvider>(context, listen: false);
        final newEvents = await configProvider.fetchEvents(
          limit: 20,
          offset: configProvider.events.length,
        );
        
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('警报历史')),
      body: Consumer<ConfigProvider>(
        builder: (context, config, child) {
          if (config.events.isEmpty && !_isLoading) {
            return const Center(child: Text('暂无警报记录'));
          }

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: config.events.length + (_isLoading ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= config.events.length) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ));
              }

              final event = config.events[index];
              return _buildEventCard(context, event);
            },
          );
        },
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, AlertEvent event) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _getAlertColor(event.alertLevel).withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: CardTheme.of(context).borderRadius?.resolve(TextDirection.ltr)?.topLeft ?? BorderRadius.circular(4)),
            ),
            child: Row(
              children: [
                Icon(_getAlertIcon(event.scenarioId), color: _getAlertColor(event.alertLevel)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.scenarioName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        _formatDateTime(event.createdAt),
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getAlertColor(event.alertLevel),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    event.alertLevel,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (event.eventData != null)
                  Text('置信度: ${(event.eventData!['confidence'] ?? 0.0).toStringAsFixed(2)}'),
                
                const SizedBox(height: 12),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (event.hasVideo && event.videoUrl != null)
                      OutlinedButton.icon(
                        onPressed: () => _viewVideo(event.videoUrl!),
                        icon: const Icon(Icons.videocam),
                        label: const Text('查看视频'),
                      ),
                    
                    if (!event.acknowledged)
                      ElevatedButton(
                        onPressed: () => config.acknowledgeEvent(event.id),
                        child: const Text('确认已读'),
                      )
                    else
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 16),
                          SizedBox(width: 4),
                          Text('已确认', style: TextStyle(color: Colors.green)),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getAlertColor(String level) {
    switch (level) {
      case 'urgent': return Colors.red;
      case 'warning': return Colors.orange;
      default: return Colors.blue;
    }
  }

  IconData _getAlertIcon(String scenarioId) {
    if (scenarioId.contains('crying')) return Icons.mic;
    if (scenarioId.contains('pose')) return Icons.accessibility_new;
    return Icons.warning;
  }

  String _formatDateTime(DateTime time) {
    return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  void _viewVideo(String url) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('视频回放'),
        content: const Text('视频播放功能开发中'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
        ],
      ),
    );
  }
}
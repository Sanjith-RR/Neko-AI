import 'package:flutter/material.dart';
import '../task_service.dart';
import '../voice_service.dart';
import 'plugin_base.dart';
import 'control_overlay.dart';

class TaskPlugin extends NekoPlugin {
  @override
  String get id => "tasks";
  @override
  String get title => "Local Tasks";
  @override
  IconData get icon => Icons.check_circle_outline;
  @override
  Color get color => Colors.greenAccent;

  final NekoTaskService _service = NekoTaskService();
  final NekoVoiceService _voice = NekoVoiceService();

  @override
  void triggerUI(BuildContext context, {Map<String, dynamic>? initialData}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => NekoControlOverlay(
        title: "Personal Tasks",
        accentColor: color,
        child: _TaskOverlayContent(plugin: this, initialData: initialData),
      ),
    );
  }

  @override
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data) async {
    switch (action.toUpperCase()) {
      case 'CREATE_TASK':
      case 'ADD':
      case 'TASK_ADD':
        final title = data['title'] ?? data['task'] ?? data['query'];
        if (title != null) {
          await _service.insertTask(NekoTask(title: title));
          return true;
        }
        break;
      case 'UPDATE_TASK':
        final task = data['task'] as NekoTask?;
        if (task != null) {
          await _service.updateTask(task);
          return true;
        }
        break;
      case 'DELETE_TASK':
        final id = data['id'] as int?;
        if (id != null) {
          await _service.deleteTask(id);
          return true;
        }
        break;
      case 'READ':
      case 'SUMMARY':
      case 'READ_TASKS':
        await readTasksAloud();
        return true;
    }
    return null;
  }

  Future<void> readTasksAloud() async {
    final tasks = await _service.getTasks();
    if (tasks.isEmpty) {
      _voice.speak("You have no tasks right now, boss.");
      return;
    }
    String summary = "You have ${tasks.length} tasks. ";
    for (var t in tasks) {
      summary += "${t.title}. ";
    }
    _voice.speak(summary);
  }
}

class _TaskOverlayContent extends StatefulWidget {
  final TaskPlugin plugin;
  final Map<String, dynamic>? initialData;
  const _TaskOverlayContent({required this.plugin, this.initialData});

  @override
  State<_TaskOverlayContent> createState() => _TaskOverlayContentState();
}

class _TaskOverlayContentState extends State<_TaskOverlayContent> {
  final _controller = TextEditingController();
  List<NekoTask> _tasks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null && widget.initialData!['title'] != null) {
      _controller.text = widget.initialData!['title'];
    }
    _load();
  }

  void _load() async {
    setState(() => _isLoading = true);
    final t = await widget.plugin._service.getTasks();
    if (mounted) {
      setState(() {
        _tasks = t;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: "What needs to be done?",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  prefixIcon: const Icon(Icons.add_task),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              onPressed: () async {
                if (_controller.text.isNotEmpty) {
                  await widget.plugin.handleIntent('CREATE_TASK', {'title': _controller.text});
                  _controller.clear();
                  _load();
                }
              },
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(backgroundColor: Colors.greenAccent, foregroundColor: Colors.black),
            )
          ],
        ),
        const SizedBox(height: 20),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (_tasks.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40.0),
            child: Text("No tasks found. Yay! Freedom!", style: TextStyle(fontStyle: FontStyle.italic)),
          )
        else
          SizedBox(
            height: 350,
            child: ListView.builder(
              itemCount: _tasks.length,
              itemBuilder: (context, i) {
                final task = _tasks[i];
                return ListTile(
                  leading: Checkbox(
                    value: task.isCompleted,
                    activeColor: Colors.greenAccent,
                    onChanged: (val) async {
                      final updated = NekoTask(
                        id: task.id,
                        title: task.title,
                        description: task.description,
                        isCompleted: val ?? false,
                        dueDate: task.dueDate,
                      );
                      await widget.plugin.handleIntent('UPDATE_TASK', {'task': updated});
                      _load();
                    },
                  ),
                  title: Text(
                    task.title,
                    style: TextStyle(
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted ? Colors.grey : null,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () async {
                      await widget.plugin.handleIntent('DELETE_TASK', {'id': task.id});
                      _load();
                    },
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () => widget.plugin.handleIntent('READ_TASKS', {}),
          icon: const Icon(Icons.volume_up),
          label: const Text("Read Summary"),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.greenAccent, 
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        )
      ],
    );
  }
}

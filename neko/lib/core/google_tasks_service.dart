import 'package:google_sign_in/google_sign_in.dart' show GoogleSignIn, GoogleSignInAccount;
import 'package:googleapis/tasks/v1.dart' as tasks;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';

class GoogleTasksService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      tasks.TasksApi.tasksScope,
    ],
  );

  tasks.TasksApi? _tasksApi;

  Future<bool> signIn() async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account != null) {
        final httpClient = (await _googleSignIn.authenticatedClient())!;
        _tasksApi = tasks.TasksApi(httpClient);
        return true;
      }
    } catch (e) {
      print("Google Sign-In Error: $e");
    }
    return false;
  }

  Future<List<tasks.Task>> getTasks() async {
    if (_tasksApi == null) {
      final success = await signIn();
      if (!success) return [];
    }

    final taskLists = await _tasksApi!.tasklists.list();
    if (taskLists.items == null || taskLists.items!.isEmpty) return [];

    final firstListId = taskLists.items!.first.id!;
    final tasksList = await _tasksApi!.tasks.list(firstListId);
    return tasksList.items ?? [];
  }

  Future<void> addTask(String title) async {
    if (_tasksApi == null) await signIn();
    if (_tasksApi == null) return;

    final taskLists = await _tasksApi!.tasklists.list();
    final firstListId = taskLists.items!.first.id!;
    
    await _tasksApi!.tasks.insert(tasks.Task(title: title), firstListId);
  }

  Future<void> updateTaskStatus(String taskId, bool isCompleted) async {
    if (_tasksApi == null) await signIn();
    if (_tasksApi == null) return;

    final taskLists = await _tasksApi!.tasklists.list();
    final firstListId = taskLists.items!.first.id!;

    final task = await _tasksApi!.tasks.get(firstListId, taskId);
    task.status = isCompleted ? 'completed' : 'needsAction';
    
    await _tasksApi!.tasks.update(task, firstListId, taskId);
  }

  Future<void> deleteTask(String taskId) async {
    if (_tasksApi == null) await signIn();
    if (_tasksApi == null) return;

    final taskLists = await _tasksApi!.tasklists.list();
    final firstListId = taskLists.items!.first.id!;

    await _tasksApi!.tasks.delete(firstListId, taskId);
  }
}

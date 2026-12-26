import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'storage.dart';

void main() => runApp(const GoalApp());

class GoalApp extends StatelessWidget {
  const GoalApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Goal Widget',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff0d9488)),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xff0d9488),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const Dashboard(),
      );
}

Color categoryColor(String hex) =>
    Color(int.parse('ff${hex.replaceFirst('#', '')}', radix: 16));
String newId() => DateTime.now().microsecondsSinceEpoch.toString();

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with WidgetsBindingObserver {
  final storage = Storage();
  final title = TextEditingController();
  final goalTitle = TextEditingController();
  final goalWhy = TextEditingController();
  GoalData data = GoalData.empty();
  String selected = 'health';
  bool ready = false, saving = false, editingGoal = false;
  String today = dayKey(DateTime.now());
  Timer? clock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Storage.channel.setMethodCallHandler((call) async {
      if (call.method == 'quickAdd' && mounted && ready) {
        await storage.takeQuickAdd();
        if (mounted) await quickAdd();
      }
    });
    load();
    clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final day = dayKey(DateTime.now());
      if (mounted && day != today) setState(() => today = day);
    });
  }

  void error(Object e) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not complete action: $e')));
    }
  }

  Future<void> load() async {
    try {
      final next = await storage.load();
      final add = await storage.takeQuickAdd();
      if (!mounted) return;
      setState(() {
        data = next;
        today = dayKey(DateTime.now());
        if (!data.categories.any((c) => c.id == selected)) {
          selected = data.categories.first.id;
        }
        ready = true;
      });
      if (add) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) quickAdd();
        });
      }
    } catch (e) {
      error(e);
      if (mounted) setState(() => ready = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !saving) load();
  }

  Future<bool> save(GoalData next) async {
    if (saving) return false;
    setState(() => saving = true);
    try {
      await storage.save(next);
      if (mounted) setState(() => data = next);
      return true;
    } catch (e) {
      error(e);
      return false;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  GoalData changed({
    Goal? goal,
    List<Category>? categories,
    List<Task>? tasks,
  }) =>
      GoalData(
        goal ?? data.goal,
        categories ?? data.categories,
        tasks ?? data.tasks,
      );

  Future<void> addTask() async {
    final value = title.text.trim();
    if (value.isEmpty) return;
    if (await save(
      changed(
        tasks: [...data.tasks, Task(newId(), value, selected, false, today)],
      ),
    )) {
      title.clear();
    }
  }

  Future<void> toggle(Task task) => save(
        changed(
          tasks: data.tasks
              .map((t) =>
                  t.id == task.id ? t.copy(isCompleted: !t.isCompleted) : t)
              .toList(),
        ),
      );

  Future<void> editTask(Task task) async {
    final input = TextEditingController(text: task.title);
    var category = task.categoryId;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Edit task'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: input,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Task title'),
              ),
              DropdownButtonFormField<String>(
                initialValue: category,
                isExpanded: true,
                items: data.categories
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: (v) => update(() => category = v!),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (input.text.trim().isNotEmpty) Navigator.pop(context, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == true && mounted) {
      await save(
        changed(
          tasks: data.tasks
              .map(
                (t) => t.id == task.id
                    ? t.copy(title: input.text.trim(), categoryId: category)
                    : t,
              )
              .toList(),
        ),
      );
    }
    input.dispose();
  }

  void editGoal() {
    goalTitle.text = data.goal.title;
    goalWhy.text = data.goal.why;
    setState(() => editingGoal = true);
  }

  Future<void> saveGoal() async {
    if (goalTitle.text.trim().isEmpty) return;
    if (await save(
          changed(
            goal: Goal(
              goalTitle.text.trim(),
              goalWhy.text.trim(),
              '${DateTime.now().year}-12-31',
            ),
          ),
        ) &&
        mounted) {
      setState(() => editingGoal = false);
    }
  }

  Future<void> categories() async {
    final name = TextEditingController();
    const colors = [
      '#168579',
      '#4969C4',
      '#A16B19',
      '#8055B5',
      '#B64E73',
      '#C14A32',
      '#536878',
    ];
    var color = colors.first;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Categories'),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final c in data.categories)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: categoryColor(c.colorHex),
                        radius: 10,
                      ),
                      title: Text(c.name),
                      trailing: IconButton(
                        tooltip: 'Delete ${c.name}',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: data.categories.length <= 1 || saving
                            ? null
                            : () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text('Delete ${c.name}?'),
                                    content: const Text(
                                      'Tasks in this category will move to the first remaining category.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Cancel'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true || !context.mounted) {
                                  return;
                                }
                                final rest = data.categories
                                    .where((x) => x.id != c.id)
                                    .toList();
                                if (await save(
                                  changed(
                                    categories: rest,
                                    tasks: data.tasks
                                        .map(
                                          (t) => t.categoryId == c.id
                                              ? t.copy(
                                                  categoryId: rest.first.id,
                                                )
                                              : t,
                                        )
                                        .toList(),
                                  ),
                                )) {
                                  if (selected == c.id) {
                                    selected = rest.first.id;
                                  }
                                  if (context.mounted) update(() {});
                                }
                              },
                      ),
                    ),
                  const Divider(),
                  TextField(
                    controller: name,
                    maxLength: 24,
                    decoration: const InputDecoration(
                      labelText: 'New category',
                    ),
                  ),
                  Wrap(
                    children: [
                      for (final hex in colors)
                        IconButton(
                          tooltip: 'Color $hex',
                          onPressed: () => update(() => color = hex),
                          icon: CircleAvatar(
                            backgroundColor: categoryColor(hex),
                            child: color == hex
                                ? const Icon(Icons.check, color: Colors.white)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            final value = name.text.trim();
                            if (value.isEmpty ||
                                data.categories.any(
                                  (c) =>
                                      c.name.toLowerCase() ==
                                      value.toLowerCase(),
                                )) {
                              return;
                            }
                            if (await save(
                              changed(
                                categories: [
                                  ...data.categories,
                                  Category(newId(), value, color),
                                ],
                              ),
                            )) {
                              name.clear();
                              if (context.mounted) update(() {});
                            }
                          },
                    icon: const Icon(Icons.add),
                    label: const Text('Add category'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
  }

  Future<void> pin() async {
    try {
      if (await storage.pin() || !mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Add the widget manually'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.touch_app),
                title: Text('Hold an empty area of your home screen'),
              ),
              ListTile(
                leading: Icon(Icons.widgets_outlined),
                title: Text('Tap Widgets'),
              ),
              ListTile(
                leading: Icon(Icons.drag_indicator),
                title: Text('Drag Goal Widget onto the screen'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      error(e);
    }
  }

  Future<void> quickAdd() async {
    final input = TextEditingController();
    var choice = selected;
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quick add task',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              TextField(
                controller: input,
                autofocus: true,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Task title'),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c in data.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c.name),
                          selected: choice == c.id,
                          onSelected: (_) => update(() => choice = c.id),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (input.text.trim().isNotEmpty) {
                    Navigator.pop(context, input.text.trim());
                  }
                },
                child: const Text('Add task'),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null && mounted) {
      await save(
        changed(
          tasks: [
            ...data.tasks,
            Task(newId(), result, choice, false, dayKey(DateTime.now())),
          ],
        ),
      );
    }
    input.dispose();
  }

  @override
  void dispose() {
    clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    Storage.channel.setMethodCallHandler(null);
    title.dispose();
    goalTitle.dispose();
    goalWhy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tasks = data.tasks.where((t) => t.date == today).toList();
    final done = tasks.where((t) => t.isCompleted).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Goal Widget'),
        actions: [
          IconButton(
            tooltip: 'Manage categories',
            onPressed: ready ? categories : null,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: !ready
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Card.filled(
                    color: theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.track_changes,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(child: Text('NORTH STAR')),
                              if (!editingGoal)
                                IconButton(
                                  tooltip: 'Edit yearly goal',
                                  onPressed: editGoal,
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                            ],
                          ),
                          if (editingGoal) ...[
                            TextField(
                              controller: goalTitle,
                              maxLength: 100,
                              decoration: const InputDecoration(
                                labelText: 'End-of-year goal',
                              ),
                            ),
                            TextField(
                              controller: goalWhy,
                              maxLength: 160,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Why it matters (optional)',
                              ),
                            ),
                            Row(
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      setState(() => editingGoal = false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: saving ? null : saveGoal,
                                  child: const Text('Save goal'),
                                ),
                              ],
                            ),
                          ] else
                            Text(
                              data.goal.title.isEmpty
                                  ? 'Set your yearly goal'
                                  : data.goal.title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          if (!editingGoal && data.goal.why.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                data.goal.why,
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Today’s tasks',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      Text('$done / ${tasks.length} done'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: tasks.isEmpty ? 0 : done / tasks.length,
                  ),
                  const SizedBox(height: 12),
                  if (tasks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('No tasks today. Add one below.'),
                    ),
                  for (final t in tasks)
                    Dismissible(
                      key: ValueKey(t.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: theme.colorScheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.all(16),
                        child: const Icon(Icons.delete),
                      ),
                      confirmDismiss: (_) async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete task?'),
                            content: Text(t.title),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (ok != true || !mounted) return false;
                        return save(
                          changed(
                            tasks:
                                data.tasks.where((x) => x.id != t.id).toList(),
                          ),
                        );
                      },
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Checkbox(
                          value: t.isCompleted,
                          onChanged: saving ? null : (_) => toggle(t),
                        ),
                        title: Text(
                          t.title,
                          style: TextStyle(
                            decoration: t.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: Builder(
                          builder: (_) {
                            final c = data.categories.firstWhere(
                              (c) => c.id == t.categoryId,
                              orElse: () => data.categories.first,
                            );
                            return Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 10,
                                  color: categoryColor(c.colorHex),
                                ),
                                const SizedBox(width: 6),
                                Text(c.name),
                              ],
                            );
                          },
                        ),
                        trailing: IconButton(
                          tooltip: 'Edit task',
                          onPressed: () => editTask(t),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ),
                    ),
                  const Divider(height: 32),
                  TextField(
                    controller: title,
                    maxLength: 100,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => addTask(),
                    decoration: const InputDecoration(
                      labelText: 'New task',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final c in data.categories)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              avatar: Icon(
                                Icons.circle,
                                size: 10,
                                color: categoryColor(c.colorHex),
                              ),
                              label: Text(c.name),
                              selected: selected == c.id,
                              onSelected: (_) =>
                                  setState(() => selected = c.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: saving ? null : addTask,
                    icon: const Icon(Icons.add),
                    label: const Text('Add task'),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: pin,
                    icon: const Icon(Icons.widgets_outlined),
                    label: const Text('Pin Widget to Home Screen'),
                  ),
                ],
              ),
            ),
    );
  }
}

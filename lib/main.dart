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
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: const Color(0xff7ca992),
            brightness: Brightness.light,
          ).copyWith(
            surface: const Color(0xfff7eed7),
            onSurface: const Color(0xff111111),
            primary: const Color(0xff7ca992),
            secondary: const Color(0xfff26a4b),
          ),
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xfff7eed7),
      cardTheme: CardThemeData(
        color: const Color(0xfffaf3e0),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xff111111), width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xff7ca992),
          foregroundColor: const Color(0xff111111),
          side: const BorderSide(color: Color(0xff111111), width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          elevation: 3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: Color(0xff111111), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: Color(0xff111111), width: 2),
        ),
      ),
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
  GoalData data = GoalData.empty();
  String selected = 'health';
  bool ready = false, saving = false;
  String today = dayKey(DateTime.now());
  Timer? clock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Storage.channel.setMethodCallHandler((call) async {
      if (call.method == 'quickAdd' && ready && mounted) {
        await storage.takeQuickAdd();
        if (mounted) await taskEditor();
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
          if (mounted) taskEditor();
        });
      }
    } catch (e) {
      error(e);
      // Do not allow edits after a failed load.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !saving) load();
  }

  GoalData changed({
    List<Goal>? goals,
    List<Category>? categories,
    List<Task>? tasks,
  }) => GoalData(
    goals ?? data.goals,
    categories ?? data.categories,
    tasks ?? data.tasks,
  );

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

  Future<void> goalEditor([Goal? goal]) async {
    final title = TextEditingController(text: goal?.title ?? '');
    final why = TextEditingController(text: goal?.why ?? '');
    final current = TextEditingController(text: '${goal?.currentValue ?? 0}');
    final target = TextEditingController(text: '${goal?.targetValue ?? 100}');
    final unit = TextEditingController(text: goal?.unit ?? '%');
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(goal == null ? 'Add yearly goal' : 'Edit yearly goal'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'End-of-year goal',
                ),
              ),
              TextField(
                controller: why,
                maxLength: 160,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Why it matters (optional)',
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: current,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Progress'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: target,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Target'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 84,
                    child: TextField(
                      controller: unit,
                      maxLength: 10,
                      decoration: const InputDecoration(
                        labelText: 'Unit',
                        counterText: '',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          if (goal != null)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Delete'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (title.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (result == true) {
      final next = Goal(
        title.text.trim(),
        why.text.trim(),
        goal?.targetDate ?? Goal.empty().targetDate,
        goal?.id ?? newId(),
        double.tryParse(target.text) ?? 100,
        double.tryParse(current.text) ?? 0,
        unit.text.trim(),
      );
      await save(
        changed(goals: [...data.goals.where((g) => g.id != next.id), next]),
      );
    } else if (result == false && goal != null) {
      final confirmed = await confirmDelete(
        'Delete goal and its linked tasks?',
      );
      if (confirmed && mounted) {
        await save(
          changed(
            goals: data.goals.where((g) => g.id != goal.id).toList(),
            tasks: data.tasks.where((t) => t.goalId != goal.id).toList(),
          ),
        );
      }
    }
    title.dispose();
    why.dispose();
    current.dispose();
    target.dispose();
    unit.dispose();
  }

  Future<bool> confirmDelete(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(message),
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
      ) ??
      false;

  Future<void> taskEditor([Task? task]) async {
    final title = TextEditingController(text: task?.title ?? '');
    String category = task?.categoryId ?? selected;
    String goal =
        task?.goalId ?? (data.goals.isEmpty ? '' : data.goals.first.id);
    int repeat = task?.repeatDays ?? 1;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(task == null ? 'Add task' : 'Edit task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Task title'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: goal,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Goal'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('No goal')),
                    for (final g in data.goals)
                      DropdownMenuItem(value: g.id, child: Text(g.title)),
                  ],
                  onChanged: (v) => update(() => goal = v!),
                ),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in data.categories)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => update(() => category = v!),
                ),
                DropdownButtonFormField<int>(
                  initialValue: repeat,
                  decoration: const InputDecoration(labelText: 'Repeat'),
                  items: [
                    for (final n in {0, 1, 2, 3, 7, 14, 30, repeat})
                      DropdownMenuItem(
                        value: n,
                        child: Text(
                          n == 0
                              ? 'Once'
                              : n == 1
                              ? 'Every day'
                              : 'Every $n days',
                        ),
                      ),
                  ],
                  onChanged: (v) => update(() => repeat = v!),
                ),
              ],
            ),
          ),
          actions: [
            if (task != null)
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Delete'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isNotEmpty) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      final next = task == null
          ? Task(
              newId(),
              title.text.trim(),
              category,
              false,
              today,
              goalId: goal,
              repeatDays: repeat,
            )
          : task.copy(
              title: title.text.trim(),
              categoryId: category,
              goalId: goal,
              repeatDays: repeat,
            );
      await save(
        changed(tasks: [...data.tasks.where((t) => t.id != next.id), next]),
      );
    } else if (result == false && task != null) {
      if (await confirmDelete('Delete this task and its recurrence?') &&
          mounted) {
        await save(
          changed(tasks: data.tasks.where((t) => t.id != task.id).toList()),
        );
      }
    }
    title.dispose();
  }

  Future<void> toggle(Task task) async {
    await save(
      changed(
        tasks: data.tasks
            .map((t) => t.id == task.id ? t.toggleOn(today) : t)
            .toList(),
      ),
    );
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

  @override
  void dispose() {
    clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    Storage.channel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = data.tasks.where((t) => t.dueOn(today)).toList();
    final done = tasks.where((t) => t.completedOn(today)).length;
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
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Yearly goals',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => goalEditor(),
                        icon: const Icon(Icons.add),
                        label: const Text('Goal'),
                      ),
                    ],
                  ),
                  for (final g in data.goals)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.track_changes),
                              title: Text(g.title),
                              subtitle: Text(
                                '${g.currentValue.toStringAsFixed(0)} / ${g.targetValue.toStringAsFixed(0)} ${g.unit}${g.why.isEmpty ? '' : '\n${g.why}'}',
                              ),
                              trailing: IconButton(
                                tooltip: 'Edit goal',
                                onPressed: () => goalEditor(g),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Decrease progress',
                                  onPressed: saving
                                      ? null
                                      : () => save(
                                          changed(
                                            goals: data.goals
                                                .map(
                                                  (x) => x.id == g.id
                                                      ? Goal(
                                                          x.title,
                                                          x.why,
                                                          x.targetDate,
                                                          x.id,
                                                          x.targetValue,
                                                          (x.currentValue - 1)
                                                              .clamp(
                                                                0,
                                                                x.targetValue,
                                                              )
                                                              .toDouble(),
                                                          x.unit,
                                                        )
                                                      : x,
                                                )
                                                .toList(),
                                          ),
                                        ),
                                  icon: const Icon(Icons.remove),
                                ),
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: g.targetValue <= 0
                                        ? 0
                                        : (g.currentValue / g.targetValue)
                                              .clamp(0, 1)
                                              .toDouble(),
                                    minHeight: 12,
                                    borderRadius: BorderRadius.circular(2),
                                    color: const Color(0xfff26a4b),
                                    backgroundColor: const Color(0xffc9a7eb),
                                  ),
                                ),
                                Text(
                                  ' ${(g.targetValue <= 0 ? 0 : (100 * g.currentValue / g.targetValue).clamp(0, 100)).toStringAsFixed(0)}% ',
                                ),
                                IconButton(
                                  tooltip: 'Increase progress',
                                  onPressed: saving
                                      ? null
                                      : () => save(
                                          changed(
                                            goals: data.goals
                                                .map(
                                                  (x) => x.id == g.id
                                                      ? Goal(
                                                          x.title,
                                                          x.why,
                                                          x.targetDate,
                                                          x.id,
                                                          x.targetValue,
                                                          (x.currentValue + 1)
                                                              .clamp(
                                                                0,
                                                                x.targetValue,
                                                              )
                                                              .toDouble(),
                                                          x.unit,
                                                        )
                                                      : x,
                                                )
                                                .toList(),
                                          ),
                                        ),
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Divider(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Today tasks',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Text('$done / ${tasks.length} done'),
                    ],
                  ),
                  LinearProgressIndicator(
                    value: tasks.isEmpty ? 0 : done / tasks.length,
                  ),
                  if (tasks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No tasks today. Add one below.'),
                    ),
                  for (final t in tasks)
                    ListTile(
                      leading: Checkbox(
                        value: t.completedOn(today),
                        onChanged: saving ? null : (_) => toggle(t),
                      ),
                      title: Text(
                        t.title,
                        style: TextStyle(
                          decoration: t.completedOn(today)
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        [
                          if (t.goalId.isNotEmpty)
                            data.goals
                                    .where((g) => g.id == t.goalId)
                                    .map((g) => g.title)
                                    .firstOrNull ??
                                'Goal',
                          data.categories
                              .firstWhere(
                                (c) => c.id == t.categoryId,
                                orElse: () => data.categories.first,
                              )
                              .name,
                          if (t.repeatDays > 0)
                            t.repeatDays == 1
                                ? 'Daily'
                                : 'Every ${t.repeatDays} days',
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        tooltip: 'Edit task',
                        onPressed: () => taskEditor(t),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: () => taskEditor(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add task'),
                  ),
                  if (data.tasks.any((t) => !t.dueOn(today)))
                    ExpansionTile(
                      title: const Text('Other tasks'),
                      children: [
                        for (final t in data.tasks.where(
                          (t) => !t.dueOn(today),
                        ))
                          ListTile(
                            title: Text(t.title),
                            subtitle: Text(
                              t.repeatDays > 0
                                  ? 'Every ${t.repeatDays} days from ${t.date}'
                                  : t.date,
                            ),
                            trailing: IconButton(
                              tooltip: 'Edit task',
                              onPressed: () => taskEditor(t),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 20),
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


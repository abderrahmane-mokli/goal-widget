import 'dart:async';
import 'dart:convert';
import 'dart:io' show gzip;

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
    themeMode: ThemeMode.light,
    home: const Dashboard(),
  );
}

class FeatureSettingsPage extends StatefulWidget {
  final Storage storage;
  final Future<void> Function() onShowTutorial;
  const FeatureSettingsPage({
    super.key,
    required this.storage,
    required this.onShowTutorial,
  });
  @override
  State<FeatureSettingsPage> createState() => _FeatureSettingsPageState();
}

class _FeatureSettingsPageState extends State<FeatureSettingsPage> {
  bool enabled = false, loading = true, saving = false;
  TimeOfDay time = const TimeOfDay(hour: 20, minute: 0);
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final value = await widget.storage.reminderSettings();
      if (mounted) {
        setState(() {
          enabled = value['enabled'] as bool? ?? false;
          time = TimeOfDay(
            hour: value['hour'] as int? ?? 20,
            minute: value['minute'] as int? ?? 0,
          );
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> updateReminder(bool value, TimeOfDay at) async {
    setState(() => saving = true);
    try {
      await widget.storage.setReminder(value, at.hour, at.minute);
      if (mounted) {
        setState(() {
          enabled = value;
          time = at;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings & feature guide')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Daily task reminder'),
                subtitle: Text(
                  'At ${time.format(context)}, remind me if due tasks are still open.',
                ),
                value: enabled,
                onChanged: loading || saving
                    ? null
                    : (value) => updateReminder(value, time),
              ),
              ListTile(
                enabled: enabled && !saving,
                title: const Text('Reminder time'),
                trailing: TextButton(
                  onPressed: !enabled || saving
                      ? null
                      : () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: time,
                          );
                          if (picked != null) updateReminder(enabled, picked);
                        },
                  child: Text(time.format(context)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('FEATURES', style: Theme.of(context).textTheme.labelLarge),
        _feature(
          Icons.flag_outlined,
          'Goals and progress',
          'Set a target, unit, and optional reason. Adjust progress manually or connect tasks to a goal.',
        ),
        _feature(
          Icons.checklist,
          'Tasks and widgets',
          'Tasks can repeat. Check them off in the app or the goal widget; changes sync through local storage.',
        ),
        _feature(
          Icons.category_outlined,
          'Categories',
          'Create and color-code categories to organize tasks.',
        ),
        _feature(
          Icons.local_fire_department,
          'Perfect-day streaks',
          'A day counts when at least one task is due and every due task is complete. Pin the second widget for totals and streaks.',
        ),
        _feature(
          Icons.ios_share,
          'Templates',
          'Share compressed links for goals, reasons, categories, and recurring task definitions. Import with preview, merge, or replace.',
        ),
        _feature(
          Icons.groups_outlined,
          'Rooms',
          'Rooms share progress snapshots. Import friends’ latest snapshots to compare; there is no live cloud sync.',
        ),
        _feature(
          Icons.notifications_outlined,
          'Notifications',
          'The optional daily reminder only appears when due tasks remain. Android may ask for notification permission.',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: widget.onShowTutorial,
          icon: const Icon(Icons.school_outlined),
          label: const Text('Replay interactive tutorial'),
        ),
      ],
    ),
  );
  Widget _feature(IconData icon, String title, String detail) => Card(
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(detail),
    ),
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
      if (call.method == 'incomingLink' &&
          ready &&
          mounted &&
          call.arguments is String) {
        await importTemplate(call.arguments as String);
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
      final incoming = await storage.takeIncomingLink();
      if (!mounted) return;
      setState(() {
        data = next;
        today = dayKey(DateTime.now());
        if (!data.categories.any((c) => c.id == selected)) {
          selected = data.categories.first.id;
        }
        ready = true;
      });
      await Storage.channel.invokeMethod<void>('updateWidget');
      if (add) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) taskEditor();
        });
      }
      if (incoming != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) importTemplate(incoming);
        });
      }
      if (incoming == null &&
          !add &&
          !await storage.tutorialSeen() &&
          mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) showTutorial();
        });
      }
    } catch (e) {
      error(e);
      // Do not allow edits after a failed load.
    }
  }

  Future<void> showTutorial() async {
    const steps = [
      (
        Icons.flag_outlined,
        'Set a goal',
        'Give it a title, why, target, unit, and current progress. Use + / − for quick adjustments.',
      ),
      (
        Icons.checklist,
        'Build today',
        'Add daily or repeating tasks, link them to goals, and check them off in the app or the home-screen widget.',
      ),
      (
        Icons.local_fire_department,
        'Keep the streak',
        'A perfect day means every task due that day is done. Pin the second widget to see total perfect days and your streak.',
      ),
      (
        Icons.ios_share,
        'Share and compare',
        'Share compressed goal/task templates. Rooms share progress snapshots you can import; they update when people share again.',
      ),
    ];
    var page = 0;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final step = steps[page];
          return AlertDialog(
            title: Text('Quick tour · ${page + 1}/${steps.length}'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(step.$1, size: 44, color: const Color(0xfff26a4b)),
                  const SizedBox(height: 12),
                  Text(step.$2, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(step.$3, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Icon(
                            Icons.circle,
                            size: 9,
                            color: i == page
                                ? const Color(0xfff26a4b)
                                : const Color(0xffb5aa94),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await storage.markTutorialSeen();
                },
                child: const Text('Skip tour'),
              ),
              if (page > 0)
                TextButton(
                  onPressed: () => update(() => page--),
                  child: const Text('Back'),
                ),
              FilledButton(
                onPressed: () async {
                  if (page < steps.length - 1) {
                    update(() => page++);
                  } else {
                    Navigator.pop(context);
                    await storage.markTutorialSeen();
                  }
                },
                child: Text(page == steps.length - 1 ? 'Done' : 'Next'),
              ),
            ],
          );
        },
      ),
    );
  }

  void openSettings() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => FeatureSettingsPage(
        storage: storage,
        onShowTutorial: () => showTutorial(),
      ),
    ),
  );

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
    rooms: data.rooms,
    activeRoomId: data.activeRoomId,
  );

  Future<bool> save(GoalData next) async {
    if (saving) return false;
    if (next.rooms.any((r) => r.isOwner)) {
      final goal = next.goals.firstOrNull ?? Goal.empty();
      next = GoalData(
        next.goals,
        next.categories,
        next.tasks,
        rooms: next.rooms
            .map(
              (r) => r.isOwner
                  ? LocalRoom(
                      r.id,
                      r.name,
                      goal.title,
                      r.memberName,
                      DateTime.now().toIso8601String(),
                      goal.currentValue,
                      goal.targetValue,
                      goal.unit,
                      next.streakStats.perfectDaysCount,
                      next.streakStats.currentPerfectStreak,
                      isOwner: true,
                    )
                  : r,
            )
            .toList(),
        activeRoomId: next.activeRoomId,
      );
    }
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

  String templateLink() {
    final categoryNames = {for (final c in data.categories) c.id: c.name};
    final goalIndexes = {
      for (var i = 0; i < data.goals.length; i++) data.goals[i].id: i,
    };
    final bundle = {
      'version': 1,
      'goals': data.goals
          .map(
            (g) => {
              'title': g.title,
              'why': g.why,
              'targetValue': g.targetValue,
              'currentValue': g.currentValue,
              'unit': g.unit,
            },
          )
          .toList(),
      'categories': data.categories
          .map((c) => {'name': c.name, 'colorHex': c.colorHex})
          .toList(),
      'tasks': data.tasks
          .map(
            (t) => {
              'title': t.title,
              'categoryName': categoryNames[t.categoryId] ?? 'Personal',
              'goalIndex': goalIndexes[t.goalId],
              'repeatDays': t.repeatDays,
            },
          )
          .toList(),
    };
    return 'goalwidget://template?data=${base64Url.encode(gzip.encode(utf8.encode(jsonEncode(bundle)))).replaceAll('=', '')}';
  }

  Future<void> shareTemplate() async {
    try {
      await storage.shareText(templateLink());
    } catch (e) {
      error(e);
    }
  }

  Future<void> importTemplate([String? incoming]) async {
    final input = TextEditingController(text: incoming ?? '');
    final link =
        incoming ??
        await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Paste template link or code'),
            content: TextField(
              controller: input,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Template link / code',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, input.text.trim()),
                child: const Text('Preview'),
              ),
            ],
          ),
        );
    input.dispose();
    if (link == null || link.isEmpty || !mounted) return;
    try {
      final encoded = link.contains('data=')
          ? Uri.parse(link).queryParameters['data']!
          : link;
      final padded = encoded.padRight((encoded.length + 3) ~/ 4 * 4, '=');
      final decoded = jsonDecode(
        utf8.decode(gzip.decode(base64Url.decode(padded))),
      ) as Map<String, dynamic>;
      if (decoded['kind'] == 'room-snapshot') {
        final room = LocalRoom.fromJson(
          decoded['room'] as Map<String, dynamic>,
        );
        await save(
          GoalData(
            data.goals,
            data.categories,
            data.tasks,
            rooms: [...data.rooms.where((r) => r.id != room.id), room],
            activeRoomId: data.activeRoomId,
          ),
        );
        return;
      }
      if (decoded['version'] != 1 ||
          decoded['goals'] is! List ||
          decoded['tasks'] is! List ||
          decoded['categories'] is! List) {
        throw const FormatException('Unsupported template.');
      }
      final gs = (decoded['goals'] as List).cast<Map<String, dynamic>>();
      final ts = (decoded['tasks'] as List).cast<Map<String, dynamic>>();
      final cs = (decoded['categories'] as List).cast<Map<String, dynamic>>();
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Template preview'),
          content: Text(
            '${gs.length} goals\n${ts.length} tasks\n${cs.length} categories\n\n${gs.take(3).map((g) => '${g['title']}${(g['why'] as String? ?? '').isEmpty ? '' : '\nWhy: ${g['why']}'}').join('\n\n')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Merge'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (replace == null || !mounted) return;
      final categories = replace
          ? <Category>[]
          : List<Category>.of(data.categories);
      final categoryMap = <String, String>{};
      for (final c in cs) {
        final name = (c['name'] as String? ?? '').trim();
        if (name.isEmpty) continue;
        final existing = categories
            .where((x) => x.name.toLowerCase() == name.toLowerCase())
            .firstOrNull;
        final category =
            existing ??
            Category(newId(), name, c['colorHex'] as String? ?? '#7CA992');
        if (existing == null) categories.add(category);
        categoryMap[name] = category.id;
      }
      if (categories.isEmpty) categories.addAll(Category.defaults);
      final goals = replace ? <Goal>[] : List<Goal>.of(data.goals);
      final addedGoals = gs
          .map(
            (g) => Goal(
              g['title'] as String? ?? '',
              g['why'] as String? ?? '',
              Goal.empty().targetDate,
              newId(),
              (g['targetValue'] as num?)?.toDouble() ?? 100,
              (g['currentValue'] as num?)?.toDouble() ?? 0,
              g['unit'] as String? ?? '%',
            ),
          )
          .toList();
      goals.addAll(addedGoals);
      final tasks = replace ? <Task>[] : List<Task>.of(data.tasks);
      for (final t in ts) {
        final index = t['goalIndex'] as int?;
        final goalTitle = t['goalTitle'] as String?;
        final goal = index != null && index >= 0 && index < addedGoals.length
            ? addedGoals[index].id
            : addedGoals
                      .where((g) => g.title == goalTitle)
                      .map((g) => g.id)
                      .firstOrNull ??
                  '';
        tasks.add(
          Task(
            newId(),
            t['title'] as String? ?? '',
            categoryMap[t['categoryName']] ?? categories.first.id,
            false,
            today,
            goalId: goal,
            repeatDays: (t['repeatDays'] as num?)?.toInt() ?? 1,
          ),
        );
      }
      await save(
        GoalData(
          goals,
          categories,
          tasks,
          rooms: data.rooms,
          activeRoomId: data.activeRoomId,
        ),
      );
    } catch (e) {
      error(e);
    }
  }

  Future<void> createRoom() async {
    final name = TextEditingController();
    final member = TextEditingController(text: 'Me');
    final values = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create a local room'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'Room name'),
            ),
            TextField(
              controller: member,
              maxLength: 24,
              decoration: const InputDecoration(labelText: 'Your display name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => name.text.trim().isEmpty
                ? null
                : Navigator.pop(context, [
                    name.text.trim(),
                    member.text.trim(),
                  ]),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    name.dispose();
    member.dispose();
    if (values == null || !mounted) return;
    final goal = data.goals.firstOrNull ?? Goal.empty();
    final room = LocalRoom(
      newId(),
      values[0],
      goal.title,
      values[1].isEmpty ? 'Me' : values[1],
      DateTime.now().toIso8601String(),
      goal.currentValue,
      goal.targetValue,
      goal.unit,
      data.streakStats.perfectDaysCount,
      data.streakStats.currentPerfectStreak,
      isOwner: true,
    );
    await save(
      GoalData(
        data.goals,
        data.categories,
        data.tasks,
        rooms: [...data.rooms, room],
        activeRoomId: data.activeRoomId,
      ),
    );
  }

  Future<void> shareRoom(LocalRoom room) async {
    final encoded = base64Url
        .encode(
          gzip.encode(
            utf8.encode(
              jsonEncode({'kind': 'room-snapshot', 'room': room.toJson()}),
            ),
          ),
        )
        .replaceAll('=', '');
    try {
      await storage.shareText('goalwidget://template?data=$encoded');
    } catch (e) {
      error(e);
    }
  }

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
          IconButton(
            tooltip: 'Settings and feature guide',
            onPressed: ready ? openSettings : null,
            icon: const Icon(Icons.settings_outlined),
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
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: shareTemplate,
                        icon: const Icon(Icons.ios_share),
                        label: const Text('Share template'),
                      ),
                      OutlinedButton.icon(
                        onPressed: importTemplate,
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Import link'),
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
                  Card(
                    color: const Color(0xff141414),
                    child: ListTile(
                      leading: const Icon(
                        Icons.local_fire_department,
                        color: Color(0xfff2c94c),
                      ),
                      title: Text(
                        '${data.streakStats.perfectDaysCount} PERFECT DAYS',
                        style: const TextStyle(
                          color: Color(0xfffaf3e0),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Current ${data.streakStats.currentPerfectStreak} day streak · Best ${data.streakStats.bestPerfectStreak}',
                        style: const TextStyle(color: Color(0xfffaf3e0)),
                      ),
                      trailing: IconButton(
                        tooltip: 'Pin perfect-day streak widget',
                        onPressed: () async {
                          try {
                            await storage.pinStreak();
                          } catch (e) {
                            error(e);
                          }
                        },
                        icon: const Icon(
                          Icons.widgets_outlined,
                          color: Color(0xfffaf3e0),
                        ),
                      ),
                    ),
                  ),
                  if (data.rooms.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue:
                          data.rooms.any((r) => r.id == data.activeRoomId)
                          ? data.activeRoomId
                          : '',
                      decoration: const InputDecoration(
                        labelText: 'Widget goal',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Personal goal'),
                        ),
                        for (final room in data.rooms)
                          DropdownMenuItem(
                            value: room.id,
                            child: Text(room.name),
                          ),
                      ],
                      onChanged: saving
                          ? null
                          : (value) {
                              if (value == null) return;
                              save(
                                GoalData(
                                  data.goals,
                                  data.categories,
                                  data.tasks,
                                  rooms: data.rooms,
                                  activeRoomId: value,
                                ),
                              );
                            },
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Rooms · offline snapshots',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Create room',
                                onPressed: createRoom,
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                          const Text(
                            'Share a progress snapshot with friends. Import their latest snapshot to compare; updates are not live.',
                          ),
                          for (final room in data.rooms)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(room.name),
                              subtitle: Text(
                                '${room.memberName} · ${room.goalTitle}\n${room.progress.toStringAsFixed(0)} / ${room.target.toStringAsFixed(0)} ${room.unit} · ${room.perfectDays} perfect days · ${room.streak} streak',
                              ),
                              trailing: IconButton(
                                tooltip: 'Share room snapshot',
                                onPressed: () => shareRoom(room),
                                icon: const Icon(Icons.ios_share),
                              ),
                            ),
                          OutlinedButton.icon(
                            onPressed: importTemplate,
                            icon: const Icon(Icons.group_add_outlined),
                            label: const Text('Import friend snapshot'),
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


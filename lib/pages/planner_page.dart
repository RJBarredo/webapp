import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../constants/app_colors.dart';

class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key});

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> tasks = [];
  DateTime currentMonth = DateTime.now();
  DateTime? selectedDate;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();
    loadTasks();
  }

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<void> loadTasks() async {
    final userId = currentUserId;
    if (userId == null) {
      setState(() => loading = false);
      return;
    }

    try {
      final data = await _supabase
          .from('planner_tasks')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      setState(() {
        // FIX 1: Properly cast List<dynamic> to List<Map<String, dynamic>>
        tasks = (data as List<dynamic>)
            .cast<Map<String, dynamic>>();
        loading = false;
      });
    } catch (e) {
      print("Error loading tasks: $e");
      setState(() => loading = false);
    }
  }

  Future<void> saveTask(String task, String time, DateTime date) async {
    final userId = currentUserId;
    if (userId == null) return;

    try {
      await _supabase.from('planner_tasks').insert({
        'user_id': userId,
        'date': DateFormat('yyyy-MM-dd').format(date),
        'task': task,
        'time': time,
        'done': false,
      });
      loadTasks();
    } catch (e) {
      print("Error saving task: $e");
    }
  }

  Future<void> updateTask(String id, String task, String time) async {
    try {
      await _supabase.from('planner_tasks').update({
        'task': task,
        'time': time,
      }).eq('id', id);
      loadTasks();
    } catch (e) {
      print("Error updating task: $e");
    }
  }

  Future<void> toggleTaskDone(String id, bool done) async {
    try {
      await _supabase.from('planner_tasks').update({
        'done': done,
      }).eq('id', id);
      loadTasks();
    } catch (e) {
      print("Error toggling task: $e");
    }
  }

  Future<void> deleteTask(String id) async {
    try {
      await _supabase.from('planner_tasks').delete().eq('id', id);
      loadTasks();
    } catch (e) {
      print("Error deleting task: $e");
    }
  }

  void addTask() {
    if (selectedDate == null) return;

    TextEditingController taskController = TextEditingController();
    TextEditingController timeController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text(
            "Add Task",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: taskController,
                decoration: InputDecoration(
                  labelText: "Task",
                  labelStyle: const TextStyle(color: AppColors.accent),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: timeController,
                decoration: InputDecoration(
                  labelText: "Time (e.g. 3:00 PM)",
                  labelStyle: const TextStyle(color: AppColors.accent),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Cancel",
                style: TextStyle(color: AppColors.accent),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (taskController.text.isNotEmpty) {
                  saveTask(
                      taskController.text, timeController.text, selectedDate!);
                  Navigator.pop(context);
                }
              },
              child: const Text("Add"),
            )
          ],
        );
      },
    );
  }

  void editTask(Map<String, dynamic> item) {
    final controller = TextEditingController(text: item["task"]);
    final timeController = TextEditingController(text: item["time"]);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text(
            "Edit Task",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: "Task",
                  labelStyle: const TextStyle(color: AppColors.accent),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: timeController,
                decoration: InputDecoration(
                  labelText: "Time",
                  labelStyle: const TextStyle(color: AppColors.accent),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Cancel",
                style: TextStyle(color: AppColors.accent),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                updateTask(item['id'].toString(), controller.text,
                    timeController.text);
                Navigator.pop(context);
              },
              child: const Text("Save"),
            )
          ],
        );
      },
    );
  }

  List<DateTime> getDaysInMonth(DateTime date) {
    final first = DateTime(date.year, date.month, 1);
    final last = DateTime(date.year, date.month + 1, 0);
    final days = <DateTime>[];

    // Add leading empty days from previous month
    for (int i = first.weekday - 1; i > 0; i--) {
      days.add(first.subtract(Duration(days: i)));
    }

    // Add days of current month
    for (int i = 1; i <= last.day; i++) {
      days.add(DateTime(date.year, date.month, i));
    }

    // Add trailing empty days from next month
    final totalCells = ((days.length + 6) / 7).ceil() * 7;
    for (int i = 1; i <= totalCells - days.length; i++) {
      days.add(last.add(Duration(days: i)));
    }

    return days;
  }

  List<Map<String, dynamic>> getTasksForDate(DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return tasks.where((t) {
      final taskDate = t['date'];
      return taskDate == dateStr;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = getDaysInMonth(currentMonth);
    final List<Map<String, dynamic>> selectedTasks = selectedDate != null ? getTasksForDate(selectedDate!) : [];
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Plan Your Days Ahead"),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: loading
          ? const Center(
        child: CircularProgressIndicator(
          valueColor:
          AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      )
          : isMobile
          ? _buildMobileLayout(daysInMonth, selectedTasks)
          : _buildDesktopLayout(daysInMonth, selectedTasks),
      floatingActionButton: selectedDate != null
          ? FloatingActionButton(
        onPressed: addTask,
        backgroundColor: AppColors.highlight,
        foregroundColor: AppColors.dark,
        child: const Icon(Icons.add),
      )
          : null,
    );
  }

  Widget _buildMobileLayout(List<DateTime> daysInMonth, List<Map<String, dynamic>> selectedTasks) {
    return Column(
      children: [
        _buildCalendarHeader(),
        _buildCalendarGrid(daysInMonth),
        const Divider(color: AppColors.accent),
        Expanded(
          child: _buildTasksList(selectedTasks),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout(List<DateTime> daysInMonth, List<Map<String, dynamic>> selectedTasks) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildCalendarHeader(),
              Expanded(
                child: _buildCalendarGrid(daysInMonth),
              ),
            ],
          ),
        ),
        VerticalDivider(color: Colors.grey.shade200),
        Expanded(
          flex: 1,
          child: _buildTasksSidebar(selectedTasks),
        ),
      ],
    );
  }

  Widget _buildCalendarHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            color: AppColors.primary,
            onPressed: () {
              setState(() {
                currentMonth =
                    DateTime(currentMonth.year, currentMonth.month - 1);
              });
            },
          ),
          Text(
            DateFormat('MMMM yyyy').format(currentMonth),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            color: AppColors.primary,
            onPressed: () {
              setState(() {
                currentMonth =
                    DateTime(currentMonth.year, currentMonth.month + 1);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid(List<DateTime> daysInMonth) {
    return Column(
      children: [
        // Weekday Headers
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                .map((day) => Expanded(
              child: Text(
                day,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                  fontSize: 12,
                ),
              ),
            ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        // Calendar Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.0,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: daysInMonth.length,
            itemBuilder: (context, index) {
              final day = daysInMonth[index];
              final isCurrentMonth = day.month == currentMonth.month;
              final isSelected = selectedDate != null &&
                  DateFormat('yyyy-MM-dd').format(day) ==
                      DateFormat('yyyy-MM-dd').format(selectedDate!);
              final isToday = DateFormat('yyyy-MM-dd').format(day) ==
                  DateFormat('yyyy-MM-dd').format(DateTime.now());
              final hasEvents = getTasksForDate(day).isNotEmpty;

              return GestureDetector(
                onTap: isCurrentMonth
                    ? () {
                  setState(() => selectedDate = day);
                }
                    : null,
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : isToday
                        ? AppColors.secondary.withOpacity(0.3)
                        : AppColors.cardBackground,
                    border: isSelected
                        ? Border.all(
                      color: AppColors.primary,
                      width: 2,
                    )
                        : Border.all(
                      color: Colors.grey.shade200,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Stack(
                    children: [
                      // Day number
                      Center(
                        child: Text(
                          day.day.toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isSelected
                                ? Colors.white
                                : isCurrentMonth
                                ? AppColors.textPrimary
                                : Colors.grey.shade400,
                          ),
                        ),
                      ),
                      // Event indicator dot
                      if (hasEvents)
                        Positioned(
                          bottom: 4,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.highlight,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTasksList(List<Map<String, dynamic>> selectedTasks) {
    return selectedTasks.isEmpty
        ? Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_available,
            size: 48,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            "No tasks for this day",
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 16,
            ),
          ),
        ],
      ),
    )
        : ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: selectedTasks.length,
      itemBuilder: (context, index) {
        final item = selectedTasks[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Card(
            color: AppColors.cardBackground,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                color: Colors.grey.shade200,
              ),
            ),
            child: ListTile(
              leading: Checkbox(
                value: item["done"] ?? false,
                fillColor: MaterialStateProperty.resolveWith((states) {
                  if (states.contains(MaterialState.selected)) {
                    return AppColors.primary;
                  }
                  return Colors.transparent;
                }),
                side: const BorderSide(
                  color: AppColors.accent,
                  width: 1.5,
                ),
                onChanged: (value) {
                  toggleTaskDone(item['id'].toString(), value!);
                },
              ),
              title: Text(
                item["task"],
                style: TextStyle(
                  decoration: (item["done"] ?? false)
                      ? TextDecoration.lineThrough
                      : null,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                item["time"] ?? "No time",
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 12,
                ),
              ),
              trailing: PopupMenuButton(
                color: AppColors.cardBackground,
                itemBuilder: (context) {
                  return [
                    PopupMenuItem(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          const Text("Edit"),
                        ],
                      ),
                      onTap: () {
                        Future.delayed(
                          const Duration(milliseconds: 100),
                              () {
                            editTask(item);
                          },
                        );
                      },
                    ),
                    PopupMenuItem(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete,
                            size: 18,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 8),
                          const Text("Delete"),
                        ],
                      ),
                      onTap: () {
                        Future.delayed(
                          const Duration(milliseconds: 100),
                              () {
                            deleteTask(item['id'].toString());
                          },
                        );
                      },
                    ),
                  ];
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTasksSidebar(List<Map<String, dynamic>> selectedTasks) {
    return Column(
      children: [
        // Selected Date Header
        Container(
          color: AppColors.primary,
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                selectedDate != null
                    ? DateFormat('EEE, MMM d').format(selectedDate!)
                    : "Select a date",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        // Tasks List
        Expanded(
          child: _buildTasksList(selectedTasks),
        ),
      ],
    );
  }
}
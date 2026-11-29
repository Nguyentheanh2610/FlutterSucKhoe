import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'workout_screen.dart';
import 'calendar_screen.dart';
import 'progress_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  final VoidCallback onLogout;
  const AppShell({super.key, required this.onLogout});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  String? selectedActivity;

  void _startWorkout(String category) {
    setState(() {
      selectedActivity = category;
      index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onStartWorkout: _startWorkout),
      WorkoutScreen(initialCategory: selectedActivity),
      const CalendarScreen(),
      const ProgressScreen(),
      ProfileScreen(onLogout: widget.onLogout),
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: IndexedStack(index: index, children: pages),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Trang chủ'),
          NavigationDestination(
              icon: Icon(Icons.fitness_center), label: 'Tập luyện'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined), label: 'Lịch tập'),
          NavigationDestination(
              icon: Icon(Icons.insights_outlined), label: 'Tiến bộ'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Cá nhân'),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/fittrack_provider.dart';
import 'active_workout_screen.dart';
import 'recovery_check_dialog.dart';
import 'training_plan_screen.dart';
import 'training_profile_screen.dart';
import 'workout_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<String> onStartWorkout;

  const HomeScreen({super.key, required this.onStartWorkout});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Xin chào, ${p.userName} 👋',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Hôm nay bạn muốn vận động thế nào?'),
              ])),
          const CircleAvatar(radius: 24, child: Icon(Icons.person)),
        ]),
        const SizedBox(height: 22),
        if (p.activeWorkout != null) ...[
          Card(
            color: const Color(0xFFE4F4EC),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF16A36A),
                child: Icon(Icons.play_arrow, color: Colors.white),
              ),
              title: Text(
                'Đang tập: ${p.activeWorkout!.title}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${p.activeWorkout!.totalCompletedSets}/${p.activeWorkout!.totalTargetSets} hiệp hoàn thành',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ActiveWorkoutScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF133F32),
            borderRadius: BorderRadius.circular(22),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('MỤC TIÊU TUẦN NÀY',
                style: TextStyle(color: Colors.white70, letterSpacing: 1)),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${p.sessionsThisWeek}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold)),
              Text(' / ${p.weeklyGoal} buổi',
                  style: const TextStyle(color: Colors.white70)),
            ]),
            const SizedBox(height: 12),
            ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (p.sessionsThisWeek / p.weeklyGoal).clamp(0.0, 1.0),
                  minHeight: 9,
                  backgroundColor: Colors.white24,
                  color: const Color(0xFF67D7A5),
                )),
            const SizedBox(height: 8),
            const Text('Mỗi bước nhỏ tạo nên thay đổi lớn.',
                style: TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 22),
        _SmartPlanTodayCard(p: p),
        const SizedBox(height: 22),
        const _SectionTitle('Tổng quan hoạt động'),
        Row(children: [
          Expanded(
              child: _StatCard(
                  icon: Icons.timer_outlined,
                  title: 'Tổng thời gian',
                  value: '${p.totalMinutes} phút')),
          const SizedBox(width: 12),
          Expanded(
              child: _StatCard(
                  icon: Icons.fitness_center,
                  title: 'Buổi đã tập',
                  value: '${p.sessions.length} buổi')),
        ]),
        const SizedBox(height: 22),
        const _SectionTitle('Bắt đầu tập luyện'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.8,
          children: [
            _ActivityTile('Gym', Icons.fitness_center, const Color(0xFFE4F4EC),
                onTap: () => onStartWorkout('Gym')),
            _ActivityTile('Tập tại nhà', Icons.home_work_outlined,
                const Color(0xFFFFF0DB),
                onTap: () => onStartWorkout('Tập tại nhà')),
            _ActivityTile(
                'Chạy bộ', Icons.directions_run, const Color(0xFFE6EEFF),
                onTap: () => onStartWorkout('Chạy bộ')),
            _ActivityTile(
                'Đạp xe', Icons.directions_bike, const Color(0xFFF5E9FF),
                onTap: () => onStartWorkout('Đạp xe')),
            _ActivityTile('HIIT', Icons.bolt, const Color(0xFFFFE9E7),
                onTap: () => onStartWorkout('HIIT')),
            _ActivityTile(
                'Mobility', Icons.accessibility_new, const Color(0xFFE5F3F4),
                onTap: () => onStartWorkout('Mobility')),
          ],
        ),
        const SizedBox(height: 22),
        const _SectionTitle('Buổi tập gần đây'),
        if (p.sessions.isEmpty)
          const Card(
              child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(
                'Bạn chưa có buổi tập nào. Hãy bắt đầu buổi tập đầu tiên nhé!'),
          ))
        else
          ...p.sessions.take(3).map((s) => Card(
                child: ListTile(
                  leading:
                      const CircleAvatar(child: Icon(Icons.sports_gymnastics)),
                  title: Text(s.title),
                  subtitle: Text('${s.category} • ${s.durationMinutes} phút'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutDetailScreen(sessionId: s.id),
                      ),
                    );
                  },
                ),
              )),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      );
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _StatCard(
      {required this.icon, required this.title, required this.value});
  @override
  Widget build(BuildContext context) => Card(
          child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: const Color(0xFF16A36A)),
          const SizedBox(height: 10),
          Text(value,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(title,
              style: const TextStyle(color: Colors.black54, fontSize: 12)),
        ]),
      ));
}

class _ActivityTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActivityTile(this.title, this.icon, this.color, {required this.onTap});
  @override
  Widget build(BuildContext context) => Ink(
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(icon, size: 25),
              const SizedBox(width: 9),
              Expanded(
                  child: Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      );
}

class _SmartPlanTodayCard extends StatelessWidget {
  final FitTrackProvider p;
  const _SmartPlanTodayCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final plan = p.currentPlan;
    final todayWorkout = p.todaysPlannedWorkout;

    if (plan == null) {
      return Card(
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFE4F4EC),
            child: Icon(Icons.auto_awesome, color: Color(0xFF133F32)),
          ),
          title: const Text(
            'Kế hoạch tập thông minh',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: const Text(
            'Tạo lịch tập cá nhân hóa theo mục tiêu và thiết bị của bạn.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TrainingProfileScreen()),
            );
          },
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome, color: Color(0xFF16A36A), size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Hôm nay trong kế hoạch',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TrainingPlanScreen(),
                      ),
                    );
                  },
                  child: const Text('Lịch tuần'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (todayWorkout != null) ...[
              Text(
                todayWorkout.title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '${todayWorkout.primaryMuscleGroup} • ~${todayWorkout.estimatedMinutes} phút • ${todayWorkout.exercises.length} bài tập',
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => confirmStartPlannedWorkoutWithRecovery(
                  context,
                  p,
                  todayWorkout,
                ),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Bắt đầu tập hôm nay'),
              ),
            ] else
              const Text(
                'Hôm nay là ngày nghỉ phục hồi trong kế hoạch của bạn.',
                style: TextStyle(color: Colors.black54),
              ),
          ],
        ),
      ),
    );
  }
}

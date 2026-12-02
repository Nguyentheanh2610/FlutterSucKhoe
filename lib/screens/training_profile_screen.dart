import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/training_plan_models.dart';
import '../providers/fittrack_provider.dart';

class TrainingProfileScreen extends StatefulWidget {
  const TrainingProfileScreen({super.key});

  @override
  State<TrainingProfileScreen> createState() => _TrainingProfileScreenState();
}

class _TrainingProfileScreenState extends State<TrainingProfileScreen> {
  static const _equipmentOptions = [
    'Không cần dụng cụ',
    'Tạ đơn',
    'Tạ đòn',
    'Máy tập',
    'Dây kháng lực',
    'Thiết bị tại phòng gym',
  ];

  static const _durationOptions = [20, 30, 45, 60, 75];

  late TrainingGoal _goal;
  late TrainingLevel _level;
  late int _daysPerWeek;
  late int _durationMinutes;
  late Set<String> _selectedEquipment;
  late Set<int> _selectedWeekdays;

  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  TrainingPlan? _previewPlan;

  @override
  void initState() {
    super.initState();
    final existing = context.read<FitTrackProvider>().trainingProfile;
    _goal = existing?.goal ?? TrainingGoal.generalFitness;
    _level = existing?.level ?? TrainingLevel.beginner;
    _daysPerWeek = existing?.daysPerWeek ?? 3;
    _durationMinutes = existing?.sessionDurationMinutes ?? 45;
    _selectedEquipment = {...(existing?.availableEquipment ?? ['Không cần dụng cụ'])};
    _selectedWeekdays = {...(existing?.availableWeekdays ?? [1, 3, 5])};
    if (existing?.age != null) _ageCtrl.text = '${existing!.age}';
    if (existing?.heightCm != null) _heightCtrl.text = '${existing!.heightCm}';
    if (existing?.weightKg != null) _weightCtrl.text = '${existing!.weightKg}';
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  TrainingProfile _buildProfile(FitTrackProvider provider) {
    final existing = provider.trainingProfile;
    return TrainingProfile(
      id: existing?.id ?? '',
      accountId: provider.currentAccountId,
      goal: _goal,
      level: _level,
      daysPerWeek: _daysPerWeek,
      sessionDurationMinutes: _durationMinutes,
      availableEquipment: _selectedEquipment.isEmpty
          ? ['Không cần dụng cụ']
          : _selectedEquipment.toList(),
      availableWeekdays: _selectedWeekdays.isEmpty
          ? [1, 3, 5]
          : (_selectedWeekdays.toList()..sort()),
      age: int.tryParse(_ageCtrl.text.trim()),
      heightCm: double.tryParse(_heightCtrl.text.trim()),
      weightKg: double.tryParse(_weightCtrl.text.trim()),
    );
  }

  void _generatePreview() {
    final provider = context.read<FitTrackProvider>();
    final profile = _buildProfile(provider);
    setState(() {
      _previewPlan = provider.previewGeneratedPlan(profile: profile);
    });
  }

  Future<void> _activatePlan() async {
    final provider = context.read<FitTrackProvider>();
    final profile = _buildProfile(provider);
    if (_previewPlan != null) {
      await provider.saveTrainingProfile(profile);
      await provider.activateGeneratedPlan(_previewPlan!);
    } else {
      await provider.generateAndActivatePlan(profile: profile);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã tạo và kích hoạt kế hoạch tập luyện!')),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    const weekdayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ & Tạo kế hoạch')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '1. Mục tiêu tập luyện',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...TrainingGoal.values.map(
            (g) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: _goal == g
                    ? const BorderSide(color: Color(0xFF16A36A), width: 1.5)
                    : BorderSide.none,
              ),
              child: ListTile(
                title: Text(g.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(g.description),
                trailing: Icon(
                  _goal == g ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: _goal == g ? const Color(0xFF16A36A) : Colors.black38,
                ),
                onTap: () => setState(() {
                  _goal = g;
                  _previewPlan = null;
                }),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '2. Trình độ hiện tại',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: TrainingLevel.values.map((lvl) {
              return ChoiceChip(
                label: Text(lvl.label),
                selected: _level == lvl,
                onSelected: (_) => setState(() {
                  _level = lvl;
                  _previewPlan = null;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            '3. Số buổi tập mỗi tuần & Thời lượng',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [2, 3, 4, 5, 6].map((d) {
              return ChoiceChip(
                label: Text('$d ngày'),
                selected: _daysPerWeek == d,
                onSelected: (_) => setState(() {
                  _daysPerWeek = d;
                  _previewPlan = null;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: _durationOptions.map((m) {
              return ChoiceChip(
                label: Text('$m phút'),
                selected: _durationMinutes == m,
                onSelected: (_) => setState(() {
                  _durationMinutes = m;
                  _previewPlan = null;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            '4. Thiết bị có sẵn',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _equipmentOptions.map((eq) {
              final selected = _selectedEquipment.contains(eq);
              return FilterChip(
                label: Text(eq),
                selected: selected,
                onSelected: (val) => setState(() {
                  if (val) {
                    _selectedEquipment.add(eq);
                  } else if (_selectedEquipment.length > 1) {
                    _selectedEquipment.remove(eq);
                  }
                  _previewPlan = null;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            '5. Ngày có thể tập trong tuần',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(7, (idx) {
              final day = idx + 1;
              return FilterChip(
                label: Text(weekdayLabels[idx]),
                selected: _selectedWeekdays.contains(day),
                onSelected: (val) => setState(() {
                  if (val) {
                    _selectedWeekdays.add(day);
                  } else if (_selectedWeekdays.length > 1) {
                    _selectedWeekdays.remove(day);
                  }
                  _previewPlan = null;
                }),
              );
            }),
          ),
          const SizedBox(height: 16),
          const Text(
            '6. Thông tin bổ sung (không bắt buộc)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Tuổi'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _heightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cao (cm)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Nặng (kg)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _generatePreview,
            icon: const Icon(Icons.auto_fix_high),
            label: const Text('Xem trước kế hoạch đề xuất'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
          if (_previewPlan != null) ...[
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFFE4F4EC),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _previewPlan!.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._previewPlan!.workouts.map(
                      (w) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• ${weekdayLabels[w.weekday - 1]}: ${w.title} (~${w.estimatedMinutes} phút, ${w.exercises.length} bài)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: _activatePlan,
            icon: const Icon(Icons.check),
            label: const Text('Tạo & Áp dụng kế hoạch'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
    );
  }
}

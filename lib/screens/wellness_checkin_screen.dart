import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/recovery_models.dart';
import '../providers/fittrack_provider.dart';

class WellnessCheckInScreen extends StatefulWidget {
  const WellnessCheckInScreen({super.key});

  @override
  State<WellnessCheckInScreen> createState() => _WellnessCheckInScreenState();
}

class _WellnessCheckInScreenState extends State<WellnessCheckInScreen> {
  static const _fatigueLabels = {
    1: '1 - Rất khỏe',
    2: '2 - Khá khỏe',
    3: '3 - Bình thường',
    4: '4 - Mệt',
    5: '5 - Rất mệt',
  };

  int? _fatigue;
  int? _sleepHours;
  int? _sleepQuality;
  int? _stress;
  WellnessMood? _mood;
  PerceivedRecoveryLevel? _perceived;
  late Map<String, int> _soreness;
  late Set<RedFlagSymptom> _redFlags;
  final _notesCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FitTrackProvider>();
    final existing = provider.todaysCheckIn;
    final sleep = provider.todaysSleepRecord;

    _fatigue = existing?.fatigue;
    final sleepMin = existing?.sleepDurationMinutes ?? sleep?.durationMinutes;
    _sleepHours = sleepMin == null ? null : (sleepMin / 60).round().clamp(1, 14);
    _sleepQuality = existing?.sleepQuality ?? sleep?.quality;
    _stress = existing?.stress;
    _mood = existing?.mood;
    _perceived = existing?.perceivedRecovery;
    _soreness = Map<String, int>.from(existing?.muscleSoreness ?? const {});
    _redFlags = {...(existing?.redFlags ?? const [])};
    _notesCtrl.text = existing?.notes ?? '';
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final provider = context.read<FitTrackProvider>();
      final sleep = provider.todaysSleepRecord;
      final durationMin = sleep?.durationMinutes ??
          (_sleepHours != null ? _sleepHours! * 60 : null);

      await provider.saveDailyCheckIn(
        WellnessCheckIn(
          id: provider.todaysCheckIn?.id ?? '',
          accountId: provider.currentAccountId,
          date: provider.todayVietnamDate,
          sleepDurationMinutes: durationMin,
          sleepQuality: _sleepQuality,
          fatigue: _fatigue,
          muscleSoreness: _soreness,
          stress: _stress,
          mood: _mood,
          perceivedRecovery: _perceived,
          redFlags: _redFlags.toList(),
          notes: _notesCtrl.text.trim(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu check-in sức khỏe hôm nay.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitTrackProvider>();
    final todaysSleep = provider.todaysSleepRecord;

    return Scaffold(
      appBar: AppBar(title: Text('Check-in ngày ${provider.todayVietnamDate}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          const Text(
            'Đánh giá nhanh tình trạng cơ thể trước khi tập. Các mục tùy chọn có thể bỏ qua nếu bạn chưa muốn nhập.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          const Text(
            '1. Mức độ mệt mỏi (1–5)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _fatigueLabels.entries.map((entry) {
              return ChoiceChip(
                label: Text(entry.value),
                selected: _fatigue == entry.key,
                onSelected: (_) => setState(() => _fatigue = entry.key),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text(
            '2. Giấc ngủ đêm qua',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (todaysSleep != null)
            Card(
              color: const Color(0xFFE4F4EC),
              child: ListTile(
                leading: const Icon(Icons.bedtime, color: Color(0xFF133F32)),
                title: Text(
                  'Đã lấy từ Sleep Tracking: ${(todaysSleep.durationMinutes / 60).toStringAsFixed(1)} giờ',
                ),
                subtitle: Text('Chất lượng: ${todaysSleep.quality}/5'),
              ),
            )
          else ...[
            Text(
              _sleepHours == null
                  ? 'Thời lượng ngủ (tùy chọn): Chưa chọn'
                  : 'Thời lượng ngủ: $_sleepHours giờ',
            ),
            Slider(
              value: (_sleepHours ?? 7).toDouble(),
              min: 3,
              max: 12,
              divisions: 9,
              label: '${_sleepHours ?? 7} giờ',
              onChanged: (v) => setState(() => _sleepHours = v.round()),
            ),
            const Text('Chất lượng giấc ngủ (1–5, tùy chọn):'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: List.generate(5, (i) {
                final q = i + 1;
                return ChoiceChip(
                  label: Text('$q'),
                  selected: _sleepQuality == q,
                  onSelected: (_) => setState(() => _sleepQuality = q),
                );
              }),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            '3. Đau nhức cơ (chọn nhóm cơ đang đau, tùy chọn)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: WellnessCheckIn.sorenessMuscleGroups.map((mg) {
              final selected = _soreness.containsKey(mg);
              return FilterChip(
                label: Text(selected ? '$mg (${_soreness[mg]}/10)' : mg),
                selected: selected,
                onSelected: (val) => setState(() {
                  if (val) {
                    _soreness[mg] = 4;
                  } else {
                    _soreness.remove(mg);
                  }
                }),
              );
            }).toList(),
          ),
          if (_soreness.isNotEmpty) ...[
            const SizedBox(height: 10),
            ..._soreness.entries.map(
              (entry) => Row(
                children: [
                  SizedBox(width: 110, child: Text(entry.key)),
                  Expanded(
                    child: Slider(
                      value: entry.value.toDouble(),
                      min: 0,
                      max: 10,
                      divisions: 10,
                      label: '${entry.value}/10',
                      onChanged: (v) => setState(
                        () => _soreness[entry.key] = v.round(),
                      ),
                    ),
                  ),
                  Text('${entry.value}/10'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            '4. Căng thẳng & Tâm trạng (tùy chọn)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(5, (i) {
              final s = i + 1;
              return ChoiceChip(
                label: Text('Stress $s'),
                selected: _stress == s,
                onSelected: (_) => setState(() => _stress = s),
              );
            }),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: WellnessMood.values.map((m) {
              return ChoiceChip(
                label: Text(m.label),
                selected: _mood == m,
                onSelected: (_) => setState(() => _mood = m),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text(
            '5. Cảm nhận phục hồi (tùy chọn)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: PerceivedRecoveryLevel.values.map((p) {
              return ChoiceChip(
                label: Text(p.label),
                selected: _perceived == p,
                onSelected: (_) => setState(() => _perceived = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text(
            '6. Dấu hiệu cảnh báo an toàn',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Card(
            color: _redFlags.isNotEmpty
                ? const Color(0xFFFFE9E7)
                : Colors.white,
            child: Column(
              children: RedFlagSymptom.values.map((flag) {
                return CheckboxListTile(
                  value: _redFlags.contains(flag),
                  title: Text(flag.label),
                  onChanged: (checked) => setState(() {
                    if (checked == true) {
                      _redFlags.add(flag);
                    } else {
                      _redFlags.remove(flag);
                    }
                  }),
                );
              }).toList(),
            ),
          ),
          if (_redFlags.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Card(
              color: Color(0xFFFEE2E2),
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Cảnh báo: Bạn đã chọn dấu hiệu cần lưu ý. Không nên tiếp tục tập luyện; hãy tìm kiếm hỗ trợ y tế khẩn cấp nếu có đau ngực, khó thở nghiêm trọng hoặc ngất.',
                  style: TextStyle(
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Ghi chú thêm (tùy chọn)'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: const Icon(Icons.check),
            label: Text(_isSaving ? 'Đang lưu...' : 'Lưu check-in hôm nay'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
    );
  }
}

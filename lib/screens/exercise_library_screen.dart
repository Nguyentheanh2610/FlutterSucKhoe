import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/exercise_seed.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import 'exercise_detail_screen.dart';

class ExerciseLibraryScreen extends StatefulWidget {
  final bool selectionMode;

  const ExerciseLibraryScreen({super.key, this.selectionMode = false});

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedMuscle;
  String? _selectedEquipment;
  String? _selectedLevel;
  String? _selectedType;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _query.isNotEmpty ||
      _selectedMuscle != null ||
      _selectedEquipment != null ||
      _selectedLevel != null ||
      _selectedType != null;

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _query = '';
      _selectedMuscle = null;
      _selectedEquipment = null;
      _selectedLevel = null;
      _selectedType = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitTrackProvider>();
    final items = provider.exerciseRepo.searchAndFilter(
      query: _query,
      muscleGroup: _selectedMuscle,
      equipment: _selectedEquipment,
      level: _selectedLevel,
      exerciseType: _selectedType,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selectionMode ? 'Chọn bài tập' : 'Thư viện bài tập'),
        actions: [
          if (_hasActiveFilters)
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Xóa lọc'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tìm bài tập (ví dụ: Squat, Bench Press...)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _FilterMenuChip(
                  label: _selectedMuscle ?? 'Nhóm cơ',
                  selected: _selectedMuscle != null,
                  options: ExerciseSeedData.muscleGroups,
                  onSelected: (v) => setState(() => _selectedMuscle = v),
                ),
                const SizedBox(width: 8),
                _FilterMenuChip(
                  label: _selectedEquipment ?? 'Dụng cụ',
                  selected: _selectedEquipment != null,
                  options: ExerciseSeedData.equipments,
                  onSelected: (v) => setState(() => _selectedEquipment = v),
                ),
                const SizedBox(width: 8),
                _FilterMenuChip(
                  label: _selectedLevel ?? 'Cấp độ',
                  selected: _selectedLevel != null,
                  options: ExerciseSeedData.levels,
                  onSelected: (v) => setState(() => _selectedLevel = v),
                ),
                const SizedBox(width: 8),
                _FilterMenuChip(
                  label: _selectedType ?? 'Loại bài',
                  selected: _selectedType != null,
                  options: ExerciseSeedData.exerciseTypes,
                  onSelected: (v) => setState(() => _selectedType = v),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Text(
                  '${items.length} bài tập',
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off, size: 48, color: Colors.black38),
                          const SizedBox(height: 12),
                          const Text('Không tìm thấy bài tập phù hợp.'),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: _clearFilters,
                            child: const Text('Xóa bộ lọc'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final exercise = items[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFE4F4EC),
                            child: Icon(
                              exercise.isCardio
                                  ? Icons.directions_run
                                  : Icons.fitness_center,
                              color: const Color(0xFF133F32),
                            ),
                          ),
                          title: Text(
                            exercise.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${exercise.muscleGroup} • ${exercise.equipment} • ${exercise.level}',
                          ),
                          trailing: widget.selectionMode
                              ? IconButton(
                                  icon: const Icon(Icons.add_circle, color: Color(0xFF16A36A)),
                                  tooltip: 'Chọn bài tập',
                                  onPressed: () => Navigator.pop(context, exercise),
                                )
                              : const Icon(Icons.chevron_right),
                          onTap: () async {
                            if (widget.selectionMode) {
                              final picked = await Navigator.push<Exercise>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ExerciseDetailScreen(
                                    exercise: exercise,
                                    onAddToWorkout: () {},
                                  ),
                                ),
                              );
                              if (picked != null && context.mounted) {
                                Navigator.pop(context, picked);
                              }
                            } else {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ExerciseDetailScreen(exercise: exercise),
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterMenuChip extends StatelessWidget {
  final String label;
  final bool selected;
  final List<String> options;
  final ValueChanged<String?> onSelected;

  const _FilterMenuChip({
    required this.label,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (value) => onSelected(value == '__CLEAR__' ? null : value),
      itemBuilder: (_) => [
        if (selected)
          const PopupMenuItem<String>(
            value: '__CLEAR__',
            child: Text('Tất cả (Bỏ chọn)', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ...options.map((opt) => PopupMenuItem<String>(value: opt, child: Text(opt))),
      ],
      child: Chip(
        backgroundColor: selected ? const Color(0xFFE4F4EC) : Colors.white,
        side: BorderSide(
          color: selected ? const Color(0xFF16A36A) : Colors.black12,
        ),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF133F32) : Colors.black87,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }
}

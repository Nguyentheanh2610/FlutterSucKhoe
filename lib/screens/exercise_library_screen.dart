import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../data/exercise_seed.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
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

  int get _activeFilterCount => [
        _selectedMuscle,
        _selectedEquipment,
        _selectedLevel,
        _selectedType,
      ].where((e) => e != null).length;

  bool get _hasActiveFilters => _query.isNotEmpty || _activeFilterCount > 0;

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

  Future<void> _openFilterSheet() async {
    var tempMuscle = _selectedMuscle;
    var tempEquip = _selectedEquipment;
    var tempLevel = _selectedLevel;
    var tempType = _selectedType;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Lọc bài tập',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempMuscle = null;
                            tempEquip = null;
                            tempLevel = null;
                            tempType = null;
                          });
                        },
                        child: const Text('Đặt lại'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _FilterChipGroup(
                    title: 'Nhóm cơ',
                    options: ExerciseSeedData.muscleGroups,
                    selected: tempMuscle,
                    onSelect: (v) => setSheetState(() => tempMuscle = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _FilterChipGroup(
                    title: 'Dụng cụ',
                    options: ExerciseSeedData.equipments,
                    selected: tempEquip,
                    onSelect: (v) => setSheetState(() => tempEquip = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _FilterChipGroup(
                    title: 'Cấp độ',
                    options: ExerciseSeedData.levels,
                    selected: tempLevel,
                    onSelect: (v) => setSheetState(() => tempLevel = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _FilterChipGroup(
                    title: 'Loại bài tập',
                    options: ExerciseSeedData.exerciseTypes,
                    selected: tempType,
                    onSelect: (v) => setSheetState(() => tempType = v),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _selectedMuscle = tempMuscle;
                          _selectedEquipment = tempEquip;
                          _selectedLevel = tempLevel;
                          _selectedType = tempType;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Áp dụng bộ lọc'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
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
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Tìm bài tập (Squat, Bench Press...)',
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
                const SizedBox(width: AppSpacing.sm),
                Badge(
                  isLabelVisible: _activeFilterCount > 0,
                  label: Text('$_activeFilterCount'),
                  child: IconButton.filledTonal(
                    tooltip: 'Bộ lọc nâng cao',
                    onPressed: _openFilterSheet,
                    icon: const Icon(Icons.tune),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Text(
                  '${items.length} bài tập',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_activeFilterCount > 0) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      [
                        if (_selectedMuscle != null) _selectedMuscle!,
                        if (_selectedEquipment != null) _selectedEquipment!,
                        if (_selectedLevel != null) _selectedLevel!,
                        if (_selectedType != null) _selectedType!,
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: EmptyStateCard(
                        icon: Icons.search_off,
                        title: 'Không tìm thấy bài tập',
                        message: 'Thử từ khóa khác hoặc xóa bộ lọc đang chọn.',
                        actionLabel: 'Xóa bộ lọc',
                        onAction: _clearFilters,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final exercise = items[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.successSoft,
                              child: Icon(
                                exercise.isCardio
                                    ? Icons.directions_run
                                    : Icons.fitness_center,
                                color: AppColors.primaryDark,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              exercise.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${exercise.muscleGroup} • ${exercise.equipment} • ${exercise.level}',
                            ),
                            trailing: widget.selectionMode
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.add_circle,
                                      color: AppColors.primary,
                                    ),
                                    tooltip: 'Chọn bài tập',
                                    onPressed: () =>
                                        Navigator.pop(context, exercise),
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
                                    builder: (_) =>
                                        ExerciseDetailScreen(exercise: exercise),
                                  ),
                                );
                              }
                            },
                          ),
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

class _FilterChipGroup extends StatelessWidget {
  final String title;
  final List<String> options;
  final String? selected;
  final ValueChanged<String?> onSelect;

  const _FilterChipGroup({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: options.map((opt) {
            final isSel = selected == opt;
            return ChoiceChip(
              label: Text(opt),
              selected: isSel,
              onSelected: (_) => onSelect(isSel ? null : opt),
            );
          }).toList(),
        ),
      ],
    );
  }
}

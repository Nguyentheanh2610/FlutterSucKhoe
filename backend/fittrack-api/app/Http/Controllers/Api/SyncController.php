<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\HealthMetric;
use App\Models\SleepRecord;
use App\Models\TrainingPlan;
use App\Models\TrainingProfile;
use App\Models\WellnessCheckIn;
use App\Models\Workout;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class SyncController extends Controller
{
    public function sync(Request $request): JsonResponse
    {
        $items = $request->input('items', []);
        $rules = [
            'items' => ['required', 'array', 'list', 'max:500'],
            'items.*' => ['required', 'array'],
            'items.*.queueId' => ['sometimes', 'string', 'max:100'],
            'items.*.type' => ['required', 'in:workout,metric,training_profile,training_plan,sleep_record,wellness_checkin'],
            'items.*.operation' => ['sometimes', 'in:create,update,delete'],
            'items.*.data' => ['required', 'array'],
        ];

        foreach (is_array($items) ? $items : [] as $index => $item) {
            if (! is_array($item)) {
                continue;
            }

            $dataKey = "items.{$index}.data";
            if (($item['type'] ?? null) === 'workout') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,title,category,startedAt,endedAt,durationMinutes,status,notes,exercises,sets,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.title"] = ['required', 'string', 'max:160'];
                $rules["{$dataKey}.category"] = ['required', 'string', 'max:60'];
                $rules["{$dataKey}.startedAt"] = ['required', 'date'];
                $rules["{$dataKey}.endedAt"] = ['nullable', 'date'];
                $rules["{$dataKey}.durationMinutes"] = [
                    'required',
                    'integer',
                    'min:0',
                    'max:1440',
                ];
                $rules["{$dataKey}.status"] = ['sometimes', 'in:completed,incomplete,cancelled'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:2000'];
                $rules["{$dataKey}.exercises"] = ['sometimes', 'array', 'max:100'];
                $rules["{$dataKey}.sets"] = ['sometimes', 'array', 'max:300'];
                $rules["{$dataKey}.sets.*"] = [
                    'required',
                    'array:setId,exerciseId,exerciseName,setNumber,weightKg,reps,durationSeconds,distanceMeters,completed,completedAt,notes',
                ];
                $rules["{$dataKey}.sets.*.setId"] = ['sometimes', 'nullable', 'string', 'max:80'];
                $rules["{$dataKey}.sets.*.exerciseId"] = ['sometimes', 'nullable', 'string', 'max:80'];
                $rules["{$dataKey}.sets.*.exerciseName"] = ['sometimes', 'nullable', 'string', 'max:160'];
                $rules["{$dataKey}.sets.*.setNumber"] = [
                    'required',
                    'integer',
                    'min:1',
                ];
                $rules["{$dataKey}.sets.*.weightKg"] = [
                    'required',
                    'numeric',
                    'min:0',
                    'max:100000',
                ];
                $rules["{$dataKey}.sets.*.reps"] = [
                    'required',
                    'integer',
                    'min:0',
                    'max:10000',
                ];
                $rules["{$dataKey}.sets.*.durationSeconds"] = ['sometimes', 'nullable', 'integer', 'min:0', 'max:86400'];
                $rules["{$dataKey}.sets.*.distanceMeters"] = ['sometimes', 'nullable', 'numeric', 'min:0', 'max:1000000'];
                $rules["{$dataKey}.sets.*.completed"] = ['sometimes', 'boolean'];
                $rules["{$dataKey}.sets.*.completedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.sets.*.notes"] = ['sometimes', 'nullable', 'string', 'max:500'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'sleep_record') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,bedTime,wakeTime,durationMinutes,quality,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.bedTime"] = ['required', 'date'];
                $rules["{$dataKey}.wakeTime"] = ['required', 'date'];
                $rules["{$dataKey}.durationMinutes"] = ['required', 'integer', 'min:1', 'max:1440'];
                $rules["{$dataKey}.quality"] = ['required', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'wellness_checkin') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,sleepDurationMinutes,sleepQuality,fatigue,muscleSoreness,stress,mood,perceivedRecovery,redFlags,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.sleepDurationMinutes"] = ['sometimes', 'nullable', 'integer', 'min:0', 'max:1440'];
                $rules["{$dataKey}.sleepQuality"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.fatigue"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.muscleSoreness"] = ['sometimes', 'array'];
                $rules["{$dataKey}.stress"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.mood"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.perceivedRecovery"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.redFlags"] = ['sometimes', 'array'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'training_profile') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,goal,level,daysPerWeek,sessionDurationMinutes,availableEquipment,availableWeekdays,age,heightCm,weightKg,activityLevel,updatedAt,version',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.goal"] = ['required', 'string', 'max:40'];
                $rules["{$dataKey}.level"] = ['required', 'string', 'max:24'];
                $rules["{$dataKey}.daysPerWeek"] = ['required', 'integer', 'min:1', 'max:7'];
                $rules["{$dataKey}.sessionDurationMinutes"] = ['required', 'integer', 'min:10', 'max:240'];
                $rules["{$dataKey}.availableEquipment"] = ['sometimes', 'array'];
                $rules["{$dataKey}.availableWeekdays"] = ['sometimes', 'array'];
                $rules["{$dataKey}.age"] = ['sometimes', 'nullable', 'integer', 'min:10', 'max:120'];
                $rules["{$dataKey}.heightCm"] = ['sometimes', 'nullable', 'numeric', 'min:50', 'max:260'];
                $rules["{$dataKey}.weightKg"] = ['sometimes', 'nullable', 'numeric', 'min:20', 'max:400'];
                $rules["{$dataKey}.activityLevel"] = ['sometimes', 'nullable', 'string', 'max:40'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
            } elseif (($item['type'] ?? null) === 'training_plan') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,name,goal,level,startDate,endDate,daysPerWeek,status,workouts,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.name"] = ['required', 'string', 'max:160'];
                $rules["{$dataKey}.goal"] = ['required', 'string', 'max:40'];
                $rules["{$dataKey}.level"] = ['required', 'string', 'max:24'];
                $rules["{$dataKey}.startDate"] = ['required', 'date'];
                $rules["{$dataKey}.endDate"] = ['required', 'date'];
                $rules["{$dataKey}.daysPerWeek"] = ['required', 'integer', 'min:1', 'max:7'];
                $rules["{$dataKey}.status"] = ['required', 'in:draft,active,paused,completed,archived'];
                $rules["{$dataKey}.workouts"] = ['sometimes', 'array'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'sleep_record') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,bedTime,wakeTime,durationMinutes,quality,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.bedTime"] = ['required', 'date'];
                $rules["{$dataKey}.wakeTime"] = ['required', 'date'];
                $rules["{$dataKey}.durationMinutes"] = ['required', 'integer', 'min:1', 'max:1440'];
                $rules["{$dataKey}.quality"] = ['required', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'wellness_checkin') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,sleepDurationMinutes,sleepQuality,fatigue,muscleSoreness,stress,mood,perceivedRecovery,redFlags,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.sleepDurationMinutes"] = ['sometimes', 'nullable', 'integer', 'min:0', 'max:1440'];
                $rules["{$dataKey}.sleepQuality"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.fatigue"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.muscleSoreness"] = ['sometimes', 'array'];
                $rules["{$dataKey}.stress"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.mood"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.perceivedRecovery"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.redFlags"] = ['sometimes', 'array'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'metric') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,type,value,unit,recordedAt,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.type"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.value"] = [
                    'required',
                    'numeric',
                    'min:0',
                    'max:100000',
                ];
                $rules["{$dataKey}.unit"] = ['required', 'string', 'max:20'];
                $rules["{$dataKey}.recordedAt"] = ['required', 'date'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'sleep_record') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,bedTime,wakeTime,durationMinutes,quality,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.bedTime"] = ['required', 'date'];
                $rules["{$dataKey}.wakeTime"] = ['required', 'date'];
                $rules["{$dataKey}.durationMinutes"] = ['required', 'integer', 'min:1', 'max:1440'];
                $rules["{$dataKey}.quality"] = ['required', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'wellness_checkin') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,sleepDurationMinutes,sleepQuality,fatigue,muscleSoreness,stress,mood,perceivedRecovery,redFlags,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.sleepDurationMinutes"] = ['sometimes', 'nullable', 'integer', 'min:0', 'max:1440'];
                $rules["{$dataKey}.sleepQuality"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.fatigue"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.muscleSoreness"] = ['sometimes', 'array'];
                $rules["{$dataKey}.stress"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.mood"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.perceivedRecovery"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.redFlags"] = ['sometimes', 'array'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'training_profile') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,goal,level,daysPerWeek,sessionDurationMinutes,availableEquipment,availableWeekdays,age,heightCm,weightKg,activityLevel,updatedAt,version',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.goal"] = ['required', 'string', 'max:40'];
                $rules["{$dataKey}.level"] = ['required', 'string', 'max:24'];
                $rules["{$dataKey}.daysPerWeek"] = ['required', 'integer', 'min:1', 'max:7'];
                $rules["{$dataKey}.sessionDurationMinutes"] = ['required', 'integer', 'min:10', 'max:240'];
                $rules["{$dataKey}.availableEquipment"] = ['sometimes', 'array'];
                $rules["{$dataKey}.availableWeekdays"] = ['sometimes', 'array'];
                $rules["{$dataKey}.age"] = ['sometimes', 'nullable', 'integer', 'min:10', 'max:120'];
                $rules["{$dataKey}.heightCm"] = ['sometimes', 'nullable', 'numeric', 'min:50', 'max:260'];
                $rules["{$dataKey}.weightKg"] = ['sometimes', 'nullable', 'numeric', 'min:20', 'max:400'];
                $rules["{$dataKey}.activityLevel"] = ['sometimes', 'nullable', 'string', 'max:40'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
            } elseif (($item['type'] ?? null) === 'training_plan') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,name,goal,level,startDate,endDate,daysPerWeek,status,workouts,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.name"] = ['required', 'string', 'max:160'];
                $rules["{$dataKey}.goal"] = ['required', 'string', 'max:40'];
                $rules["{$dataKey}.level"] = ['required', 'string', 'max:24'];
                $rules["{$dataKey}.startDate"] = ['required', 'date'];
                $rules["{$dataKey}.endDate"] = ['required', 'date'];
                $rules["{$dataKey}.daysPerWeek"] = ['required', 'integer', 'min:1', 'max:7'];
                $rules["{$dataKey}.status"] = ['required', 'in:draft,active,paused,completed,archived'];
                $rules["{$dataKey}.workouts"] = ['sometimes', 'array'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'sleep_record') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,bedTime,wakeTime,durationMinutes,quality,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.bedTime"] = ['required', 'date'];
                $rules["{$dataKey}.wakeTime"] = ['required', 'date'];
                $rules["{$dataKey}.durationMinutes"] = ['required', 'integer', 'min:1', 'max:1440'];
                $rules["{$dataKey}.quality"] = ['required', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            } elseif (($item['type'] ?? null) === 'wellness_checkin') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,date,sleepDurationMinutes,sleepQuality,fatigue,muscleSoreness,stress,mood,perceivedRecovery,redFlags,notes,updatedAt,version,deletedAt',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.date"] = ['required', 'date'];
                $rules["{$dataKey}.sleepDurationMinutes"] = ['sometimes', 'nullable', 'integer', 'min:0', 'max:1440'];
                $rules["{$dataKey}.sleepQuality"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.fatigue"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.muscleSoreness"] = ['sometimes', 'array'];
                $rules["{$dataKey}.stress"] = ['sometimes', 'nullable', 'integer', 'min:1', 'max:5'];
                $rules["{$dataKey}.mood"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.perceivedRecovery"] = ['sometimes', 'nullable', 'string', 'max:24'];
                $rules["{$dataKey}.redFlags"] = ['sometimes', 'array'];
                $rules["{$dataKey}.notes"] = ['sometimes', 'nullable', 'string', 'max:1000'];
                $rules["{$dataKey}.updatedAt"] = ['sometimes', 'nullable', 'date'];
                $rules["{$dataKey}.version"] = ['sometimes', 'integer', 'min:1'];
                $rules["{$dataKey}.deletedAt"] = ['sometimes', 'nullable', 'date'];
            }
        }

        $validated = Validator::make($request->all(), $rules)->validate();
        $userId = $request->user()->id;
        $accepted = 0;
        $acceptedIds = [];
        $rejected = [];
        $conflicts = [];

        DB::transaction(function () use (
            $validated,
            $userId,
            &$accepted,
            &$acceptedIds,
            &$conflicts
        ): void {
            foreach ($validated['items'] as $index => $item) {
                $data = $item['data'];
                $queueId = (string) ($item['queueId'] ?? "item_{$index}");
                $operation = (string) ($item['operation'] ?? 'create');
                $incomingVersion = (int) ($data['version'] ?? 1);
                $incomingUpdatedAt = isset($data['updatedAt'])
                    ? CarbonImmutable::parse($data['updatedAt'])->utc()
                    : null;
                $deletedAt = isset($data['deletedAt'])
                    ? CarbonImmutable::parse($data['deletedAt'])->utc()
                    : ($operation === 'delete' ? CarbonImmutable::now('UTC') : null);

                if ($item['type'] === 'workout') {
                    $existing = Workout::withTrashed()
                        ->where('user_id', $userId)
                        ->where('client_id', $data['id'])
                        ->first();

                    if ($existing && $this->isConflict($existing, $incomingVersion, $incomingUpdatedAt)) {
                        $conflicts[] = [
                            'queueId' => $queueId,
                            'entityType' => 'workout',
                            'entityId' => $data['id'],
                            'serverVersion' => (int) ($existing->version ?? 1),
                        ];
                        continue;
                    }

                    Workout::withTrashed()->updateOrCreate(
                        ['user_id' => $userId, 'client_id' => $data['id']],
                        [
                            'title' => $data['title'],
                            'category' => $data['category'],
                            'started_at' => CarbonImmutable::parse($data['startedAt'])->utc(),
                            'ended_at' => isset($data['endedAt'])
                                ? CarbonImmutable::parse($data['endedAt'])->utc()
                                : null,
                            'duration_minutes' => $data['durationMinutes'],
                            'status' => $data['status'] ?? 'completed',
                            'notes' => $data['notes'] ?? null,
                            'exercises' => $data['exercises'] ?? [],
                            'sets' => $data['sets'] ?? [],
                            'version' => $incomingVersion,
                            'client_updated_at' => $incomingUpdatedAt ?? CarbonImmutable::now('UTC'),
                            'deleted_at' => $deletedAt,
                        ],
                    );
                } elseif ($item['type'] === 'metric') {
                    $existing = HealthMetric::withTrashed()
                        ->where('user_id', $userId)
                        ->where('client_id', $data['id'])
                        ->first();

                    if ($existing && $this->isConflict($existing, $incomingVersion, $incomingUpdatedAt)) {
                        $conflicts[] = [
                            'queueId' => $queueId,
                            'entityType' => 'metric',
                            'entityId' => $data['id'],
                            'serverVersion' => (int) ($existing->version ?? 1),
                        ];
                        continue;
                    }

                    HealthMetric::withTrashed()->updateOrCreate(
                        ['user_id' => $userId, 'client_id' => $data['id']],
                        [
                            'type' => $data['type'],
                            'value' => $data['value'],
                            'unit' => $data['unit'],
                            'recorded_at' => CarbonImmutable::parse($data['recordedAt'])->utc(),
                            'version' => $incomingVersion,
                            'client_updated_at' => $incomingUpdatedAt ?? CarbonImmutable::now('UTC'),
                            'deleted_at' => $deletedAt,
                        ],
                    );
                } elseif ($item['type'] === 'training_profile') {
                    $existing = TrainingProfile::where('user_id', $userId)
                        ->where('client_id', $data['id'])
                        ->first();

                    if ($existing && $this->isConflict($existing, $incomingVersion, $incomingUpdatedAt)) {
                        $conflicts[] = [
                            'queueId' => $queueId,
                            'entityType' => 'training_profile',
                            'entityId' => $data['id'],
                            'serverVersion' => (int) ($existing->version ?? 1),
                        ];
                        continue;
                    }

                    TrainingProfile::updateOrCreate(
                        ['user_id' => $userId, 'client_id' => $data['id']],
                        [
                            'goal' => $data['goal'],
                            'level' => $data['level'],
                            'days_per_week' => $data['daysPerWeek'],
                            'session_duration_minutes' => $data['sessionDurationMinutes'],
                            'available_equipment' => $data['availableEquipment'] ?? [],
                            'available_weekdays' => $data['availableWeekdays'] ?? [],
                            'age' => $data['age'] ?? null,
                            'height_cm' => $data['heightCm'] ?? null,
                            'weight_kg' => $data['weightKg'] ?? null,
                            'activity_level' => $data['activityLevel'] ?? null,
                            'version' => $incomingVersion,
                            'client_updated_at' => $incomingUpdatedAt ?? CarbonImmutable::now('UTC'),
                        ],
                    );
                } elseif ($item['type'] === 'training_plan') {
                    $existing = TrainingPlan::withTrashed()
                        ->where('user_id', $userId)
                        ->where('client_id', $data['id'])
                        ->first();

                    if ($existing && $this->isConflict($existing, $incomingVersion, $incomingUpdatedAt)) {
                        $conflicts[] = [
                            'queueId' => $queueId,
                            'entityType' => 'training_plan',
                            'entityId' => $data['id'],
                            'serverVersion' => (int) ($existing->version ?? 1),
                        ];
                        continue;
                    }

                    TrainingPlan::withTrashed()->updateOrCreate(
                        ['user_id' => $userId, 'client_id' => $data['id']],
                        [
                            'name' => $data['name'],
                            'goal' => $data['goal'],
                            'level' => $data['level'],
                            'start_date' => CarbonImmutable::parse($data['startDate'], 'Asia/Ho_Chi_Minh')
                                ->setTimezone('Asia/Ho_Chi_Minh')
                                ->toDateString(),
                            'end_date' => CarbonImmutable::parse($data['endDate'], 'Asia/Ho_Chi_Minh')
                                ->setTimezone('Asia/Ho_Chi_Minh')
                                ->toDateString(),
                            'days_per_week' => $data['daysPerWeek'],
                            'status' => $data['status'],
                            'workouts' => $data['workouts'] ?? [],
                            'version' => $incomingVersion,
                            'client_updated_at' => $incomingUpdatedAt ?? CarbonImmutable::now('UTC'),
                            'deleted_at' => $deletedAt,
                        ],
                    );
                } elseif ($item['type'] === 'sleep_record') {
                    $existing = SleepRecord::withTrashed()
                        ->where('user_id', $userId)
                        ->where('client_id', $data['id'])
                        ->first();

                    if ($existing && $this->isConflict($existing, $incomingVersion, $incomingUpdatedAt)) {
                        $conflicts[] = [
                            'queueId' => $queueId,
                            'entityType' => 'sleep_record',
                            'entityId' => $data['id'],
                            'serverVersion' => (int) ($existing->version ?? 1),
                        ];
                        continue;
                    }

                    $recordDate = CarbonImmutable::parse($data['date'], 'Asia/Ho_Chi_Minh')
                        ->setTimezone('Asia/Ho_Chi_Minh')
                        ->toDateString();

                    SleepRecord::withTrashed()->updateOrCreate(
                        ['user_id' => $userId, 'client_id' => $data['id']],
                        [
                            'record_date' => $recordDate,
                            'bed_time' => CarbonImmutable::parse($data['bedTime'])->utc(),
                            'wake_time' => CarbonImmutable::parse($data['wakeTime'])->utc(),
                            'duration_minutes' => $data['durationMinutes'],
                            'quality' => $data['quality'],
                            'notes' => $data['notes'] ?? null,
                            'version' => $incomingVersion,
                            'client_updated_at' => $incomingUpdatedAt ?? CarbonImmutable::now('UTC'),
                            'deleted_at' => $deletedAt,
                        ],
                    );
                } elseif ($item['type'] === 'wellness_checkin') {
                    $checkInDate = CarbonImmutable::parse($data['date'], 'Asia/Ho_Chi_Minh')
                        ->setTimezone('Asia/Ho_Chi_Minh')
                        ->toDateString();

                    $existing = WellnessCheckIn::withTrashed()
                        ->where('user_id', $userId)
                        ->where(function ($q) use ($data, $checkInDate): void {
                            $q->where('client_id', $data['id'])
                                ->orWhere('check_in_date', $checkInDate);
                        })
                        ->first();

                    if ($existing && $this->isConflict($existing, $incomingVersion, $incomingUpdatedAt)) {
                        $conflicts[] = [
                            'queueId' => $queueId,
                            'entityType' => 'wellness_checkin',
                            'entityId' => $data['id'],
                            'serverVersion' => (int) ($existing->version ?? 1),
                        ];
                        continue;
                    }

                    WellnessCheckIn::withTrashed()->updateOrCreate(
                        ['user_id' => $userId, 'check_in_date' => $checkInDate],
                        [
                            'client_id' => $data['id'],
                            'sleep_duration_minutes' => $data['sleepDurationMinutes'] ?? null,
                            'sleep_quality' => $data['sleepQuality'] ?? null,
                            'fatigue' => $data['fatigue'] ?? null,
                            'muscle_soreness' => $data['muscleSoreness'] ?? [],
                            'stress' => $data['stress'] ?? null,
                            'mood' => $data['mood'] ?? null,
                            'perceived_recovery' => $data['perceivedRecovery'] ?? null,
                            'red_flags' => $data['redFlags'] ?? [],
                            'notes' => $data['notes'] ?? null,
                            'version' => $incomingVersion,
                            'client_updated_at' => $incomingUpdatedAt ?? CarbonImmutable::now('UTC'),
                            'deleted_at' => $deletedAt,
                        ],
                    );
                }

                $accepted++;
                $acceptedIds[] = $queueId;
            }
        });

        return response()->json([
            'message' => 'Đồng bộ thành công',
            'accepted' => $accepted,
            'acceptedIds' => $acceptedIds,
            'rejected' => $rejected,
            'conflicts' => $conflicts,
        ]);
    }

    private function isConflict(
        Workout|HealthMetric|TrainingProfile|TrainingPlan|SleepRecord|WellnessCheckIn $existing,
        int $incomingVersion,
        ?CarbonImmutable $incomingUpdatedAt,
    ): bool {
        $serverVersion = (int) ($existing->version ?? 1);
        if ($incomingVersion < $serverVersion) {
            return true;
        }
        if ($incomingVersion === $serverVersion &&
            $incomingUpdatedAt !== null &&
            $existing->client_updated_at !== null &&
            $existing->client_updated_at->gt($incomingUpdatedAt)) {
            return true;
        }

        return false;
    }
}

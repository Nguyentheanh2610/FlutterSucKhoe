<?php

namespace Tests\Feature\Api;

use App\Models\HealthMetric;
use App\Models\User;
use App\Models\Workout;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SyncControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_returns_401_when_sync_has_no_bearer_token(): void
    {
        $this->postJson('/api/sync', ['items' => []])
            ->assertUnauthorized();
    }

    public function test_returns_validation_errors_for_incomplete_workout_data(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('sync-test')->plainTextToken;

        $this->withToken($token)
            ->postJson('/api/sync', [
                'items' => [
                    ['type' => 'workout', 'data' => ['id' => 'workout-1']],
                ],
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'items.0.data.title',
                'items.0.data.category',
                'items.0.data.startedAt',
                'items.0.data.durationMinutes',
            ]);

        $this->assertDatabaseCount('workouts', 0);
    }

    public function test_sync_creates_and_updates_workouts_and_metrics_idempotently(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('sync-test')->plainTextToken;
        $items = [
            [
                'type' => 'workout',
                'data' => [
                    'id' => 'workout-client-1',
                    'title' => 'Buổi tập sáng',
                    'category' => 'Gym',
                    'startedAt' => '2026-11-11T08:15:00+07:00',
                    'endedAt' => '2026-11-11T09:00:00+07:00',
                    'durationMinutes' => 45,
                    'sets' => [
                        ['setNumber' => 1, 'weightKg' => 20, 'reps' => 10, 'completed' => true],
                    ],
                ],
            ],
            [
                'type' => 'metric',
                'data' => [
                    'id' => 'metric-client-1',
                    'type' => 'Cân nặng',
                    'value' => 65.5,
                    'unit' => 'kg',
                    'recordedAt' => '2026-11-11T09:05:00+07:00',
                ],
            ],
        ];

        $this->withToken($token)
            ->postJson('/api/sync', ['items' => $items])
            ->assertOk()
            ->assertJsonPath('accepted', 2);

        $this->assertDatabaseHas('workouts', [
            'user_id' => $user->id,
            'client_id' => 'workout-client-1',
            'title' => 'Buổi tập sáng',
            'duration_minutes' => 45,
        ]);
        $this->assertDatabaseHas('health_metrics', [
            'user_id' => $user->id,
            'client_id' => 'metric-client-1',
            'type' => 'Cân nặng',
            'value' => 65.5,
        ]);

        $this->withToken($token)
            ->postJson('/api/sync', ['items' => $items])
            ->assertOk()
            ->assertJsonPath('accepted', 2);

        $this->assertDatabaseCount('workouts', 1);
        $this->assertDatabaseCount('health_metrics', 1);
    }

    public function test_sync_only_returns_records_owned_by_the_authenticated_user(): void
    {
        $owner = User::factory()->create();
        $anotherUser = User::factory()->create();
        $token = $owner->createToken('sync-test')->plainTextToken;

        Workout::create([
            'user_id' => $anotherUser->id,
            'client_id' => 'private-workout',
            'title' => 'Riêng tư',
            'category' => 'Gym',
            'started_at' => '2026-11-11 01:00:00',
            'ended_at' => '2026-11-11 01:45:00',
            'duration_minutes' => 45,
            'sets' => [],
        ]);
        HealthMetric::create([
            'user_id' => $anotherUser->id,
            'client_id' => 'private-metric',
            'type' => 'Cân nặng',
            'value' => 65.5,
            'unit' => 'kg',
            'recorded_at' => '2026-11-11 02:00:00',
        ]);

        $this->withToken($token)
            ->getJson('/api/workouts')
            ->assertOk()
            ->assertJsonCount(0, 'data')
            ->assertJsonMissing(['client_id' => 'private-workout']);

        $this->withToken($token)
            ->getJson('/api/metrics')
            ->assertOk()
            ->assertJsonCount(0, 'data')
            ->assertJsonMissing(['client_id' => 'private-metric']);
    }

    public function test_workout_and_metric_lists_honor_bounded_pagination(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('pagination-test')->plainTextToken;

        foreach (range(1, 3) as $number) {
            Workout::create([
                'user_id' => $user->id,
                'client_id' => "workout-{$number}",
                'title' => "Workout {$number}",
                'category' => 'Gym',
                'started_at' => now()->subDays($number),
                'ended_at' => now()->subDays($number)->addMinutes(30),
                'duration_minutes' => 30,
                'sets' => [],
            ]);
            HealthMetric::create([
                'user_id' => $user->id,
                'client_id' => "metric-{$number}",
                'type' => 'weight',
                'value' => 60 + $number,
                'unit' => 'kg',
                'recorded_at' => now()->subDays($number),
            ]);
        }

        $this->withToken($token)
            ->getJson('/api/workouts?per_page=2&page=2')
            ->assertOk()
            ->assertJsonPath('current_page', 2)
            ->assertJsonPath('last_page', 2)
            ->assertJsonCount(1, 'data');

        $this->withToken($token)
            ->getJson('/api/metrics?per_page=2&page=2')
            ->assertOk()
            ->assertJsonPath('current_page', 2)
            ->assertJsonPath('last_page', 2)
            ->assertJsonCount(1, 'data');

        $this->withToken($token)
            ->getJson('/api/workouts?per_page=1000')
            ->assertOk()
            ->assertJsonCount(3, 'data');
    }

    public function test_sync_supports_soft_delete_tombstone_and_version_conflict(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('sync-v2')->plainTextToken;

        $this->withToken($token)
            ->postJson('/api/sync', [
                'items' => [
                    [
                        'queueId' => 'q-1',
                        'type' => 'workout',
                        'operation' => 'create',
                        'data' => [
                            'id' => 'w-1',
                            'title' => 'Buổi tập v2',
                            'category' => 'Gym',
                            'startedAt' => '2026-11-11T08:00:00Z',
                            'endedAt' => '2026-11-11T08:45:00Z',
                            'durationMinutes' => 45,
                            'sets' => [],
                            'updatedAt' => '2026-11-11T08:45:00Z',
                            'version' => 2,
                        ],
                    ],
                ],
            ])
            ->assertOk()
            ->assertJsonPath('accepted', 1)
            ->assertJsonPath('acceptedIds.0', 'q-1');

        // Older version + older timestamp triggers conflict instead of overwriting.
        $this->withToken($token)
            ->postJson('/api/sync', [
                'items' => [
                    [
                        'queueId' => 'q-stale',
                        'type' => 'workout',
                        'operation' => 'update',
                        'data' => [
                            'id' => 'w-1',
                            'title' => 'Cũ hơn',
                            'category' => 'Gym',
                            'startedAt' => '2026-11-11T08:00:00Z',
                            'endedAt' => '2026-11-11T08:45:00Z',
                            'durationMinutes' => 30,
                            'sets' => [],
                            'updatedAt' => '2026-11-11T08:30:00Z',
                            'version' => 1,
                        ],
                    ],
                ],
            ])
            ->assertOk()
            ->assertJsonPath('accepted', 0)
            ->assertJsonCount(1, 'conflicts');

        // Soft delete via sync operation.
        $this->withToken($token)
            ->postJson('/api/sync', [
                'items' => [
                    [
                        'queueId' => 'q-del',
                        'type' => 'workout',
                        'operation' => 'delete',
                        'data' => [
                            'id' => 'w-1',
                            'title' => 'Buổi tập v2',
                            'category' => 'Gym',
                            'startedAt' => '2026-11-11T08:00:00Z',
                            'endedAt' => '2026-11-11T08:45:00Z',
                            'durationMinutes' => 45,
                            'sets' => [],
                            'updatedAt' => '2026-11-11T09:00:00Z',
                            'version' => 3,
                            'deletedAt' => '2026-11-11T09:00:00Z',
                        ],
                    ],
                ],
            ])
            ->assertOk()
            ->assertJsonPath('accepted', 1);

        $this->withToken($token)
            ->getJson('/api/workouts')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        $this->withToken($token)
            ->getJson('/api/workouts?include_deleted=1')
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }

    public function test_destroy_prevents_cross_user_deletion(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $workout = Workout::create([
            'user_id' => $owner->id,
            'client_id' => 'owner-w1',
            'title' => 'Owner',
            'category' => 'Gym',
            'started_at' => now(),
            'duration_minutes' => 30,
            'sets' => [],
        ]);

        $this->actingAs($other, 'sanctum')
            ->deleteJson("/api/workouts/{$workout->id}")
            ->assertNotFound();
    }

    public function test_sync_stores_and_returns_g2_workout_engine_fields_idempotently(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $ownerToken = $owner->createToken('g2-sync')->plainTextToken;
        $otherToken = $other->createToken('g2-other')->plainTextToken;

        $payload = [
            'items' => [
                [
                    'queueId' => 'q-g2-1',
                    'type' => 'workout',
                    'operation' => 'create',
                    'data' => [
                        'id' => 'w-g2-client-1',
                        'title' => 'Chest Day',
                        'category' => 'Gym',
                        'startedAt' => '2026-11-30T07:00:00Z',
                        'endedAt' => '2026-11-30T07:45:00Z',
                        'durationMinutes' => 45,
                        'status' => 'incomplete',
                        'notes' => 'Nghỉ giữa hiệp 90s',
                        'exercises' => [
                            [
                                'id' => 'ex-log-1',
                                'exerciseId' => 'ex_chest_1',
                                'exerciseName' => 'Đẩy ngực ngang với tạ đòn',
                                'exerciseType' => 'Strength',
                                'muscleGroup' => 'Ngực',
                                'equipment' => 'Tạ đòn',
                                'orderIndex' => 0,
                                'targetSets' => 2,
                                'targetReps' => 10,
                                'targetWeightKg' => 40,
                                'restSeconds' => 90,
                                'notes' => '',
                                'sets' => [
                                    [
                                        'setId' => 's-1',
                                        'exerciseId' => 'ex_chest_1',
                                        'exerciseName' => 'Đẩy ngực ngang với tạ đòn',
                                        'setNumber' => 1,
                                        'weightKg' => 40,
                                        'reps' => 10,
                                        'completed' => true,
                                        'completedAt' => '2026-11-30T07:05:00Z',
                                    ],
                                ],
                            ],
                        ],
                        'sets' => [
                            [
                                'setId' => 's-1',
                                'exerciseId' => 'ex_chest_1',
                                'exerciseName' => 'Đẩy ngực ngang với tạ đòn',
                                'setNumber' => 1,
                                'weightKg' => 40,
                                'reps' => 10,
                                'completed' => true,
                                'completedAt' => '2026-11-30T07:05:00Z',
                            ],
                        ],
                        'updatedAt' => '2026-11-30T07:45:00Z',
                        'version' => 1,
                    ],
                ],
            ],
        ];

        $this->withToken($ownerToken)
            ->postJson('/api/sync', $payload)
            ->assertOk()
            ->assertJsonPath('accepted', 1)
            ->assertJsonPath('acceptedIds.0', 'q-g2-1');

        // Repeat sync must be idempotent and not duplicate rows.
        $this->withToken($ownerToken)
            ->postJson('/api/sync', $payload)
            ->assertOk()
            ->assertJsonPath('accepted', 1);

        $this->assertDatabaseCount('workouts', 1);

        $this->withToken($ownerToken)
            ->getJson('/api/workouts')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.client_id', 'w-g2-client-1')
            ->assertJsonPath('data.0.status', 'incomplete')
            ->assertJsonPath('data.0.notes', 'Nghỉ giữa hiệp 90s')
            ->assertJsonPath('data.0.exercises.0.exerciseId', 'ex_chest_1')
            ->assertJsonPath('data.0.sets.0.weightKg', 40);

        $this->app['auth']->forgetGuards();

        $this->withToken($otherToken)
            ->getJson('/api/workouts')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }

    public function test_sync_supports_training_profile_and_training_plan_with_isolation(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $ownerToken = $owner->createToken('g3-owner')->plainTextToken;
        $otherToken = $other->createToken('g3-other')->plainTextToken;

        $payload = [
            'items' => [
                [
                    'queueId' => 'q-prof-1',
                    'type' => 'training_profile',
                    'operation' => 'create',
                    'data' => [
                        'id' => 'prof-client-1',
                        'goal' => 'muscleGain',
                        'level' => 'beginner',
                        'daysPerWeek' => 3,
                        'sessionDurationMinutes' => 45,
                        'availableEquipment' => ['Tạ đơn'],
                        'availableWeekdays' => [1, 3, 5],
                        'updatedAt' => '2026-11-30T08:00:00Z',
                        'version' => 1,
                    ],
                ],
                [
                    'queueId' => 'q-plan-1',
                    'type' => 'training_plan',
                    'operation' => 'create',
                    'data' => [
                        'id' => 'plan-client-1',
                        'name' => 'Kế hoạch Tăng cơ',
                        'goal' => 'muscleGain',
                        'level' => 'beginner',
                        'startDate' => '2026-11-30T00:00:00Z',
                        'endDate' => '2026-12-28T00:00:00Z',
                        'daysPerWeek' => 3,
                        'status' => 'active',
                        'workouts' => [],
                        'updatedAt' => '2026-11-30T08:00:00Z',
                        'version' => 1,
                    ],
                ],
            ],
        ];

        $this->withToken($ownerToken)
            ->postJson('/api/sync', $payload)
            ->assertOk()
            ->assertJsonPath('accepted', 2);

        $this->withToken($ownerToken)
            ->postJson('/api/sync', $payload)
            ->assertOk()
            ->assertJsonPath('accepted', 2);

        $this->assertDatabaseCount('training_profiles', 1);
        $this->assertDatabaseCount('training_plans', 1);

        $this->withToken($ownerToken)
            ->getJson('/api/training-profile')
            ->assertOk()
            ->assertJsonPath('data.client_id', 'prof-client-1');

        $this->withToken($ownerToken)
            ->getJson('/api/training-plans')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.client_id', 'plan-client-1');

        $this->app['auth']->forgetGuards();

        $this->withToken($otherToken)
            ->getJson('/api/training-profile')
            ->assertOk()
            ->assertJsonPath('data', null);

        $this->withToken($otherToken)
            ->getJson('/api/training-plans')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }

    public function test_sync_supports_sleep_record_and_wellness_checkin_with_isolation(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $ownerToken = $owner->createToken('g4-owner')->plainTextToken;
        $otherToken = $other->createToken('g4-other')->plainTextToken;

        $payload = [
            'items' => [
                [
                    'queueId' => 'q-sleep-1',
                    'type' => 'sleep_record',
                    'operation' => 'create',
                    'data' => [
                        'id' => 'sleep-client-1',
                        'date' => '2026-11-30',
                        'bedTime' => '2026-11-29T16:00:00Z',
                        'wakeTime' => '2026-11-29T23:30:00Z',
                        'durationMinutes' => 450,
                        'quality' => 4,
                        'notes' => 'Ngủ ngon',
                        'updatedAt' => '2026-11-30T00:00:00Z',
                        'version' => 1,
                    ],
                ],
                [
                    'queueId' => 'q-well-1',
                    'type' => 'wellness_checkin',
                    'operation' => 'create',
                    'data' => [
                        'id' => 'well-client-1',
                        'date' => '2026-11-30',
                        'sleepDurationMinutes' => 450,
                        'sleepQuality' => 4,
                        'fatigue' => 2,
                        'muscleSoreness' => ['Ngực' => 3],
                        'stress' => 2,
                        'mood' => 'good',
                        'perceivedRecovery' => 'good',
                        'redFlags' => [],
                        'notes' => 'Ổn',
                        'updatedAt' => '2026-11-30T01:00:00Z',
                        'version' => 1,
                    ],
                ],
            ],
        ];

        $this->withToken($ownerToken)
            ->postJson('/api/sync', $payload)
            ->assertOk()
            ->assertJsonPath('accepted', 2);

        $this->withToken($ownerToken)
            ->postJson('/api/sync', $payload)
            ->assertOk()
            ->assertJsonPath('accepted', 2);

        $this->assertDatabaseCount('sleep_records', 1);
        $this->assertDatabaseCount('wellness_check_ins', 1);

        $this->withToken($ownerToken)
            ->getJson('/api/sleep-records')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.client_id', 'sleep-client-1');

        $this->withToken($ownerToken)
            ->getJson('/api/wellness-checkins')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.client_id', 'well-client-1');

        $this->app['auth']->forgetGuards();

        $this->withToken($otherToken)
            ->getJson('/api/sleep-records')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        $this->withToken($otherToken)
            ->getJson('/api/wellness-checkins')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}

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
}

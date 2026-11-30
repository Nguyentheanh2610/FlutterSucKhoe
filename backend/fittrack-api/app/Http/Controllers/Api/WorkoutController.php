<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Workout;
use Illuminate\Http\Request;

class WorkoutController extends Controller
{
    public function index(Request $r)
    {
        $perPage = min(max($r->integer('per_page', 100), 1), 100);
        $query = Workout::where('user_id', $r->user()->id);

        if ($r->boolean('include_deleted')) {
            $query->withTrashed();
        }

        return $query->latest('started_at')->paginate($perPage);
    }

    public function show(Request $r, Workout $workout)
    {
        abort_unless($workout->user_id === $r->user()->id, 404);

        return $workout;
    }

    public function store(Request $r)
    {
        $d = $r->validate([
            'client_id' => 'required|string|max:80',
            'title' => 'required|string|max:160',
            'category' => 'required|string|max:60',
            'started_at' => 'required|date',
            'ended_at' => 'nullable|date',
            'duration_minutes' => 'required|integer|min:0|max:1440',
            'sets' => 'array',
            'version' => 'sometimes|integer|min:1',
            'client_updated_at' => 'sometimes|nullable|date',
        ]);

        $workout = Workout::withTrashed()->updateOrCreate(
            ['user_id' => $r->user()->id, 'client_id' => $d['client_id']],
            [
                ...$d,
                'deleted_at' => null,
            ],
        );

        return response()->json($workout, 201);
    }

    public function destroy(Request $r, Workout $workout)
    {
        abort_unless($workout->user_id === $r->user()->id, 404);
        $workout->increment('version');
        $workout->delete();

        return response()->noContent();
    }
}

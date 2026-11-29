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

        return Workout::where('user_id', $r->user()->id)
            ->latest('started_at')
            ->paginate($perPage);
    }

    public function show(Request $r, Workout $workout)
    {
        abort_unless($workout->user_id === $r->user()->id, 404);

        return $workout;
    }

    public function store(Request $r)
    {
        $d = $r->validate(['client_id' => 'required|string|max:80', 'title' => 'required|string|max:160', 'category' => 'required|string|max:60', 'started_at' => 'required|date', 'ended_at' => 'nullable|date', 'duration_minutes' => 'required|integer|min:0|max:1440', 'sets' => 'array']);
        $workout = Workout::updateOrCreate(['user_id' => $r->user()->id, 'client_id' => $d['client_id']], $d);

        return response()->json($workout, 201);
    }

    public function destroy(Request $r, Workout $workout)
    {
        abort_unless($workout->user_id === $r->user()->id, 404);
        $workout->delete();

        return response()->noContent();
    }
}

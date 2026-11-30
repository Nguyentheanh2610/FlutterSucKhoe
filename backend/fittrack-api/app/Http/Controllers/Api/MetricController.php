<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\HealthMetric;
use Illuminate\Http\Request;

class MetricController extends Controller
{
    public function index(Request $r)
    {
        $perPage = min(max($r->integer('per_page', 100), 1), 100);
        $query = HealthMetric::where('user_id', $r->user()->id);

        if ($r->boolean('include_deleted')) {
            $query->withTrashed();
        }

        return $query->latest('recorded_at')->paginate($perPage);
    }

    public function store(Request $r)
    {
        $d = $r->validate([
            'client_id' => 'required|string|max:80',
            'type' => 'required|string|max:80',
            'value' => 'required|numeric|min:0|max:100000',
            'unit' => 'required|string|max:20',
            'recorded_at' => 'required|date',
            'version' => 'sometimes|integer|min:1',
            'client_updated_at' => 'sometimes|nullable|date',
        ]);

        return HealthMetric::withTrashed()->updateOrCreate(
            ['user_id' => $r->user()->id, 'client_id' => $d['client_id']],
            [
                ...$d,
                'deleted_at' => null,
            ],
        );
    }

    public function destroy(Request $r, HealthMetric $metric)
    {
        abort_unless($metric->user_id === $r->user()->id, 404);
        $metric->increment('version');
        $metric->delete();

        return response()->noContent();
    }
}

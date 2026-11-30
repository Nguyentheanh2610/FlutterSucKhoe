<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\TrainingPlan;
use App\Models\TrainingProfile;
use Illuminate\Http\Request;

class TrainingPlanController extends Controller
{
    public function profile(Request $r)
    {
        $profile = TrainingProfile::where('user_id', $r->user()->id)
            ->latest('updated_at')
            ->first();

        return response()->json(['data' => $profile]);
    }

    public function index(Request $r)
    {
        $perPage = min(max($r->integer('per_page', 50), 1), 100);
        $query = TrainingPlan::where('user_id', $r->user()->id);

        if ($r->boolean('include_deleted')) {
            $query->withTrashed();
        }

        return $query->latest('updated_at')->paginate($perPage);
    }
}

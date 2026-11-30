<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\SleepRecord;
use App\Models\WellnessCheckIn;
use Illuminate\Http\Request;

class RecoveryController extends Controller
{
    public function sleepIndex(Request $r)
    {
        $perPage = min(max($r->integer('per_page', 100), 1), 100);
        $query = SleepRecord::where('user_id', $r->user()->id);

        if ($r->boolean('include_deleted')) {
            $query->withTrashed();
        }

        return $query->latest('record_date')->paginate($perPage);
    }

    public function wellnessIndex(Request $r)
    {
        $perPage = min(max($r->integer('per_page', 100), 1), 100);
        $query = WellnessCheckIn::where('user_id', $r->user()->id);

        if ($r->boolean('include_deleted')) {
            $query->withTrashed();
        }

        return $query->latest('check_in_date')->paginate($perPage);
    }
}

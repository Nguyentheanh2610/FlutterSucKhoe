<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class WellnessCheckIn extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'user_id',
        'client_id',
        'check_in_date',
        'sleep_duration_minutes',
        'sleep_quality',
        'fatigue',
        'muscle_soreness',
        'stress',
        'mood',
        'perceived_recovery',
        'red_flags',
        'notes',
        'version',
        'client_updated_at',
        'deleted_at',
    ];

    protected $casts = [
        'check_in_date' => 'date:Y-m-d',
        'sleep_duration_minutes' => 'integer',
        'sleep_quality' => 'integer',
        'fatigue' => 'integer',
        'muscle_soreness' => 'array',
        'stress' => 'integer',
        'red_flags' => 'array',
        'version' => 'integer',
        'client_updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];
}

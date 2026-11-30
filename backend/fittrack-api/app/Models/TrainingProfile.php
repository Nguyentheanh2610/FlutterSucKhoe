<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TrainingProfile extends Model
{
    protected $fillable = [
        'user_id',
        'client_id',
        'goal',
        'level',
        'days_per_week',
        'session_duration_minutes',
        'available_equipment',
        'available_weekdays',
        'age',
        'height_cm',
        'weight_kg',
        'activity_level',
        'version',
        'client_updated_at',
    ];

    protected $casts = [
        'days_per_week' => 'integer',
        'session_duration_minutes' => 'integer',
        'available_equipment' => 'array',
        'available_weekdays' => 'array',
        'age' => 'integer',
        'height_cm' => 'float',
        'weight_kg' => 'float',
        'version' => 'integer',
        'client_updated_at' => 'datetime',
    ];
}

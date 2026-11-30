<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class TrainingPlan extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'user_id',
        'client_id',
        'name',
        'goal',
        'level',
        'start_date',
        'end_date',
        'days_per_week',
        'status',
        'workouts',
        'version',
        'client_updated_at',
        'deleted_at',
    ];

    protected $casts = [
        'start_date' => 'date:Y-m-d',
        'end_date' => 'date:Y-m-d',
        'days_per_week' => 'integer',
        'workouts' => 'array',
        'version' => 'integer',
        'client_updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];
}

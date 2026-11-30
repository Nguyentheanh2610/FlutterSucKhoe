<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class SleepRecord extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'user_id',
        'client_id',
        'record_date',
        'bed_time',
        'wake_time',
        'duration_minutes',
        'quality',
        'notes',
        'version',
        'client_updated_at',
        'deleted_at',
    ];

    protected $casts = [
        'record_date' => 'date:Y-m-d',
        'bed_time' => 'datetime',
        'wake_time' => 'datetime',
        'duration_minutes' => 'integer',
        'quality' => 'integer',
        'version' => 'integer',
        'client_updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];
}

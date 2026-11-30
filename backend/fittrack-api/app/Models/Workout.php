<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Workout extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'user_id',
        'client_id',
        'title',
        'category',
        'started_at',
        'ended_at',
        'duration_minutes',
        'status',
        'notes',
        'exercises',
        'sets',
        'version',
        'client_updated_at',
        'deleted_at',
    ];

    protected $casts = [
        'started_at' => 'datetime',
        'ended_at' => 'datetime',
        'duration_minutes' => 'integer',
        'exercises' => 'array',
        'sets' => 'array',
        'version' => 'integer',
        'client_updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class HealthMetric extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'user_id',
        'client_id',
        'type',
        'value',
        'unit',
        'recorded_at',
        'version',
        'client_updated_at',
        'deleted_at',
    ];

    protected $casts = [
        'value' => 'float',
        'recorded_at' => 'datetime',
        'version' => 'integer',
        'client_updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];
}

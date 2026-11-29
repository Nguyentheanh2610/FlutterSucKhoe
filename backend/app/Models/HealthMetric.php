<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class HealthMetric extends Model {
    protected $fillable = ['user_id','client_id','type','value','unit','recorded_at'];
    protected $casts = ['value'=>'float','recorded_at'=>'datetime'];
}

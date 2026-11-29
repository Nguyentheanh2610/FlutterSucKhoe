<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class Workout extends Model {
    protected $fillable = ['user_id','client_id','title','category','started_at','ended_at','duration_minutes','sets'];
    protected $casts = ['started_at'=>'datetime','ended_at'=>'datetime','sets'=>'array'];
}

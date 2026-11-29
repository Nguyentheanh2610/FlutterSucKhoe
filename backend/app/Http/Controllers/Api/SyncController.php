<?php
namespace App\Http\Controllers\Api;
use App\Http\Controllers\Controller;
use App\Models\Workout;
use App\Models\HealthMetric;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
class SyncController extends Controller {
    public function sync(Request $request) {
        $data=$request->validate(['items'=>'required|array|max:500','items.*.type'=>'required|in:workout,metric','items.*.data'=>'required|array']);
        $userId=$request->user()->id; $accepted=0;
        DB::transaction(function() use($data,$userId,&$accepted) {
            foreach($data['items'] as $item) {
                $v=$item['data'];
                if($item['type']==='workout') {
                    $d=['user_id'=>$userId,'client_id'=>$v['id'],'title'=>$v['title'],'category'=>$v['category'],'started_at'=>$v['startedAt'],'ended_at'=>$v['endedAt']??null,'duration_minutes'=>$v['durationMinutes']??0,'sets'=>$v['sets']??[]];
                    Workout::updateOrCreate(['user_id'=>$userId,'client_id'=>$v['id']],$d);
                } else {
                    $d=['user_id'=>$userId,'client_id'=>$v['id'],'type'=>$v['type'],'value'=>$v['value'],'unit'=>$v['unit'],'recorded_at'=>$v['recordedAt']];
                    HealthMetric::updateOrCreate(['user_id'=>$userId,'client_id'=>$v['id']],$d);
                }
                $accepted++;
            }
        });
        return response()->json(['message'=>'Đồng bộ thành công','accepted'=>$accepted]);
    }
}

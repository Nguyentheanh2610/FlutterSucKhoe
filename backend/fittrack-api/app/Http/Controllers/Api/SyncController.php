<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\HealthMetric;
use App\Models\Workout;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class SyncController extends Controller
{
    public function sync(Request $request): JsonResponse
    {
        $items = $request->input('items', []);
        $rules = [
            'items' => ['required', 'array', 'list', 'max:500'],
            'items.*' => ['required', 'array:type,data'],
            'items.*.type' => ['required', 'in:workout,metric'],
            'items.*.data' => ['required', 'array'],
        ];

        foreach (is_array($items) ? $items : [] as $index => $item) {
            if (! is_array($item)) {
                continue;
            }

            $dataKey = "items.{$index}.data";
            if (($item['type'] ?? null) === 'workout') {
                $rules[$dataKey] = [
                    'required',
                    'array:id,title,category,startedAt,endedAt,durationMinutes,sets',
                ];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.title"] = ['required', 'string', 'max:160'];
                $rules["{$dataKey}.category"] = ['required', 'string', 'max:60'];
                $rules["{$dataKey}.startedAt"] = ['required', 'date'];
                $rules["{$dataKey}.endedAt"] = ['nullable', 'date'];
                $rules["{$dataKey}.durationMinutes"] = [
                    'required',
                    'integer',
                    'min:0',
                    'max:1440',
                ];
                $rules["{$dataKey}.sets"] = ['sometimes', 'array', 'max:100'];
                $rules["{$dataKey}.sets.*"] = [
                    'required',
                    'array:setNumber,weightKg,reps,completed',
                ];
                $rules["{$dataKey}.sets.*.setNumber"] = [
                    'required',
                    'integer',
                    'min:1',
                ];
                $rules["{$dataKey}.sets.*.weightKg"] = [
                    'required',
                    'numeric',
                    'min:0',
                    'max:100000',
                ];
                $rules["{$dataKey}.sets.*.reps"] = [
                    'required',
                    'integer',
                    'min:0',
                    'max:10000',
                ];
                $rules["{$dataKey}.sets.*.completed"] = ['sometimes', 'boolean'];
            } elseif (($item['type'] ?? null) === 'metric') {
                $rules[$dataKey] = ['required', 'array:id,type,value,unit,recordedAt'];
                $rules["{$dataKey}.id"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.type"] = ['required', 'string', 'max:80'];
                $rules["{$dataKey}.value"] = [
                    'required',
                    'numeric',
                    'min:0',
                    'max:100000',
                ];
                $rules["{$dataKey}.unit"] = ['required', 'string', 'max:20'];
                $rules["{$dataKey}.recordedAt"] = ['required', 'date'];
            }
        }

        $validated = Validator::make($request->all(), $rules)->validate();
        $userId = $request->user()->id;
        $accepted = 0;

        DB::transaction(function () use ($validated, $userId, &$accepted): void {
            foreach ($validated['items'] as $item) {
                $data = $item['data'];

                if ($item['type'] === 'workout') {
                    Workout::updateOrCreate(
                        ['user_id' => $userId, 'client_id' => $data['id']],
                        [
                            'title' => $data['title'],
                            'category' => $data['category'],
                            'started_at' => $data['startedAt'],
                            'ended_at' => $data['endedAt'] ?? null,
                            'duration_minutes' => $data['durationMinutes'],
                            'sets' => $data['sets'] ?? [],
                        ],
                    );
                } else {
                    HealthMetric::updateOrCreate(
                        ['user_id' => $userId, 'client_id' => $data['id']],
                        [
                            'type' => $data['type'],
                            'value' => $data['value'],
                            'unit' => $data['unit'],
                            'recorded_at' => $data['recordedAt'],
                        ],
                    );
                }

                $accepted++;
            }
        });

        return response()->json([
            'message' => 'Đồng bộ thành công',
            'accepted' => $accepted,
        ]);
    }
}

<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\WorkoutController;
use App\Http\Controllers\Api\MetricController;
use App\Http\Controllers\Api\SyncController;
use App\Http\Controllers\Api\TrainingPlanController;
use App\Http\Controllers\Api\RecoveryController;

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);
Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);
    Route::apiResource('/workouts', WorkoutController::class)->only(['index', 'store', 'show', 'destroy']);
    Route::apiResource('/metrics', MetricController::class)->only(['index', 'store', 'destroy']);
    Route::get('/training-profile', [TrainingPlanController::class, 'profile']);
    Route::get('/training-plans', [TrainingPlanController::class, 'index']);
    Route::get('/sleep-records', [RecoveryController::class, 'sleepIndex']);
    Route::get('/wellness-checkins', [RecoveryController::class, 'wellnessIndex']);
    Route::post('/sync', [SyncController::class, 'sync']);
});

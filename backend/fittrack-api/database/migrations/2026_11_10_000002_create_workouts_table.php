<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration { public function up(): void { Schema::create('workouts', function(Blueprint $t) { $t->id(); $t->foreignId('user_id')->constrained()->cascadeOnDelete(); $t->string('client_id',80); $t->string('title',160); $t->string('category',60); $t->timestamp('started_at'); $t->timestamp('ended_at')->nullable(); $t->unsignedSmallInteger('duration_minutes')->default(0); $t->json('sets')->nullable(); $t->timestamps(); $t->unique(['user_id','client_id']); $t->index(['user_id','started_at']); }); } public function down(): void { Schema::dropIfExists('workouts'); } };

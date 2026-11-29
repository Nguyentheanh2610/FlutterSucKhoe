<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration { public function up(): void { Schema::create('health_metrics', function(Blueprint $t) { $t->id(); $t->foreignId('user_id')->constrained()->cascadeOnDelete(); $t->string('client_id',80); $t->string('type',80); $t->decimal('value',12,3); $t->string('unit',20); $t->timestamp('recorded_at'); $t->timestamps(); $t->unique(['user_id','client_id']); $t->index(['user_id','recorded_at']); }); } public function down(): void { Schema::dropIfExists('health_metrics'); } };

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('training_profiles')) {
            Schema::create('training_profiles', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->string('client_id', 80);
                $table->string('goal', 40);
                $table->string('level', 24);
                $table->unsignedTinyInteger('days_per_week')->default(3);
                $table->unsignedSmallInteger('session_duration_minutes')->default(45);
                $table->json('available_equipment')->nullable();
                $table->json('available_weekdays')->nullable();
                $table->unsignedSmallInteger('age')->nullable();
                $table->decimal('height_cm', 6, 2)->nullable();
                $table->decimal('weight_kg', 6, 2)->nullable();
                $table->string('activity_level', 40)->nullable();
                $table->unsignedInteger('version')->default(1);
                $table->timestamp('client_updated_at')->nullable();
                $table->timestamps();
                $table->unique(['user_id', 'client_id']);
            });
        }

        if (! Schema::hasTable('training_plans')) {
            Schema::create('training_plans', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->string('client_id', 80);
                $table->string('name', 160);
                $table->string('goal', 40);
                $table->string('level', 24);
                $table->date('start_date');
                $table->date('end_date');
                $table->unsignedTinyInteger('days_per_week')->default(3);
                $table->string('status', 24)->default('active');
                $table->json('workouts')->nullable();
                $table->unsignedInteger('version')->default(1);
                $table->timestamp('client_updated_at')->nullable();
                $table->softDeletes();
                $table->timestamps();
                $table->unique(['user_id', 'client_id']);
                $table->index(['user_id', 'status']);
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('training_plans');
        Schema::dropIfExists('training_profiles');
    }
};

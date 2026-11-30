<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('sleep_records')) {
            Schema::create('sleep_records', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->string('client_id', 80);
                $table->date('record_date');
                $table->dateTime('bed_time');
                $table->dateTime('wake_time');
                $table->unsignedSmallInteger('duration_minutes');
                $table->unsignedTinyInteger('quality')->default(3);
                $table->text('notes')->nullable();
                $table->unsignedInteger('version')->default(1);
                $table->timestamp('client_updated_at')->nullable();
                $table->softDeletes();
                $table->timestamps();
                $table->unique(['user_id', 'client_id']);
                $table->index(['user_id', 'record_date']);
            });
        }

        if (! Schema::hasTable('wellness_check_ins')) {
            Schema::create('wellness_check_ins', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->string('client_id', 80);
                $table->date('check_in_date');
                $table->unsignedSmallInteger('sleep_duration_minutes')->nullable();
                $table->unsignedTinyInteger('sleep_quality')->nullable();
                $table->unsignedTinyInteger('fatigue')->nullable();
                $table->json('muscle_soreness')->nullable();
                $table->unsignedTinyInteger('stress')->nullable();
                $table->string('mood', 24)->nullable();
                $table->string('perceived_recovery', 24)->nullable();
                $table->json('red_flags')->nullable();
                $table->text('notes')->nullable();
                $table->unsignedInteger('version')->default(1);
                $table->timestamp('client_updated_at')->nullable();
                $table->softDeletes();
                $table->timestamps();
                $table->unique(['user_id', 'client_id']);
                $table->unique(['user_id', 'check_in_date']);
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('wellness_check_ins');
        Schema::dropIfExists('sleep_records');
    }
};

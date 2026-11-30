<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('workouts', function (Blueprint $table) {
            if (! Schema::hasColumn('workouts', 'version')) {
                $table->unsignedInteger('version')->default(1)->after('sets');
            }
            if (! Schema::hasColumn('workouts', 'client_updated_at')) {
                $table->timestamp('client_updated_at')->nullable()->after('version');
            }
            if (! Schema::hasColumn('workouts', 'deleted_at')) {
                $table->softDeletes();
            }
            $table->index(['user_id', 'updated_at'], 'workouts_user_updated_idx');
        });

        Schema::table('health_metrics', function (Blueprint $table) {
            if (! Schema::hasColumn('health_metrics', 'version')) {
                $table->unsignedInteger('version')->default(1)->after('recorded_at');
            }
            if (! Schema::hasColumn('health_metrics', 'client_updated_at')) {
                $table->timestamp('client_updated_at')->nullable()->after('version');
            }
            if (! Schema::hasColumn('health_metrics', 'deleted_at')) {
                $table->softDeletes();
            }
            $table->index(['user_id', 'updated_at'], 'health_metrics_user_updated_idx');
        });
    }

    public function down(): void
    {
        Schema::table('workouts', function (Blueprint $table) {
            $table->dropIndex('workouts_user_updated_idx');
            $columns = array_values(array_filter(
                ['version', 'client_updated_at', 'deleted_at'],
                fn (string $col) => Schema::hasColumn('workouts', $col),
            ));
            if ($columns !== []) {
                $table->dropColumn($columns);
            }
        });

        Schema::table('health_metrics', function (Blueprint $table) {
            $table->dropIndex('health_metrics_user_updated_idx');
            $columns = array_values(array_filter(
                ['version', 'client_updated_at', 'deleted_at'],
                fn (string $col) => Schema::hasColumn('health_metrics', $col),
            ));
            if ($columns !== []) {
                $table->dropColumn($columns);
            }
        });
    }
};

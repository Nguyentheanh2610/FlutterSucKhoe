<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('workouts', function (Blueprint $table) {
            if (! Schema::hasColumn('workouts', 'status')) {
                $table->string('status', 24)->default('completed')->after('duration_minutes');
            }
            if (! Schema::hasColumn('workouts', 'notes')) {
                $table->text('notes')->nullable()->after('status');
            }
            if (! Schema::hasColumn('workouts', 'exercises')) {
                $table->json('exercises')->nullable()->after('sets');
            }
        });
    }

    public function down(): void
    {
        Schema::table('workouts', function (Blueprint $table) {
            $columns = array_values(array_filter(
                ['status', 'notes', 'exercises'],
                fn (string $col) => Schema::hasColumn('workouts', $col),
            ));
            if ($columns !== []) {
                $table->dropColumn($columns);
            }
        });
    }
};

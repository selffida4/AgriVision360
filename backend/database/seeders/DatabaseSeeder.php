<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        DB::table('service_categories')->insertOrIgnore([
            ['key' => 'machinery_sales'],
            ['key' => 'machinery_rental'],
            ['key' => 'labour'],
            ['key' => 'agricultural_services'],
        ]);
    }
}

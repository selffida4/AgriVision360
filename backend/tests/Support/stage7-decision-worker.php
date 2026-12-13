<?php

use App\Models\User;
use App\Services\PortalModeration;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;

if (PHP_SAPI!=='cli' || getenv('DB_DATABASE')!=='agrivision360_stage7_test') { exit(2); }
require __DIR__.'/../../vendor/autoload.php';
$app=require __DIR__.'/../../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();
if (DB::connection()->getDatabaseName()!=='agrivision360_stage7_test') { exit(2); }
[$script,$actor,$report,$stamp]=$argv;
$admin=User::where('role',User::ADMIN)->findOrFail($actor);
echo "READY\n"; flush();
try {
    app(PortalModeration::class)->decide($admin,(int)$report,'dismiss','Concurrent review',$stamp);
    echo "COMMITTED\n";
} catch (HttpExceptionInterface $e) {
    if ($e->getStatusCode()!==409) { throw $e; }
    echo "CONFLICT\n";
}

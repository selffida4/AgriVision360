<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;

class PortalAudit
{
    public static function record(User $actor, string $action, string $type, int $id, ?string $reason = null,
        ?string $before = null, ?string $after = null, ?int $report = null): int
    {
        return DB::table('portal_events')->insertGetId([
            'actor_id' => $actor->id, 'action' => $action, 'target_type' => $type, 'target_id' => $id,
            'reason' => $reason, 'previous_state' => $before, 'result_state' => $after,
            'report_id' => $report, 'created_at' => now(),
        ]);
    }
}

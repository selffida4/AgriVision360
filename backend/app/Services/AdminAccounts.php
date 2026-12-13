<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class AdminAccounts
{
    public function change(User $admin, int $id, string $action, string $reason, int $revision, ?int $report = null): array
    {
        return DB::transaction(function () use ($admin,$id,$action,$reason,$revision,$report) {
            $target = User::whereIn('role',[User::FARMER,User::PROVIDER])->lockForUpdate()->findOrFail($id);
            abort_unless($target->admin_revision == $revision, 409);
            $before = $target->account_status;
            $temporary = null;
            switch ($action) {
                case 'suspend':
                    abort_unless($before === 'active',409);
                    $target->account_status = 'suspended';
                    $target->tokens()->delete();
                    DB::table('password_reset_tokens')->where('user_id',$id)->delete();
                    break;
                case 'reinstate':
                    abort_unless($before === 'suspended',409);
                    $target->account_status = 'active';
                    break;
                case 'recover':
                    abort_unless($before === 'active' && $target->email === null,409);
                    $temporary = Str::random(24);
                    $target->password = Hash::make($temporary);
                    $target->must_change_password = true;
                    $target->tokens()->delete();
                    DB::table('password_reset_tokens')->where('user_id',$id)->delete();
                    break;
                default: abort(422);
            }
            $target->admin_revision++;
            $target->save();
            $event = PortalAudit::record($admin,$action,'user',$id,$reason,$before,$target->account_status,$report);
            return [$event,$temporary];
        },3);
    }
}

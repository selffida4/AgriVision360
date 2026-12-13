<?php

namespace App\Http\Controllers\Admin;

use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

class OverviewController
{
    public function __invoke()
    {
        $metrics = [
            'Farmers' => fn () => User::where('role', User::FARMER)->whereIn('account_status', ['active','suspended'])->count(),
            'Service providers' => fn () => User::where('role', User::PROVIDER)->whereIn('account_status', ['active','suspended'])->count(),
            'Pending reports' => fn () => DB::table('market_reports')->whereNull('resolved_at')->count(),
            'Published language versions' => fn () => DB::table('knowledge_versions')->where('status','published')->whereNotNull('review_hash')->count(),
        ];
        foreach ($metrics as $name => $query) {
            try { $metrics[$name] = $query(); }
            catch (QueryException $error) { report($error); $metrics[$name] = null; }
        }
        try { $reports = DB::table('market_reports')->whereNull('resolved_at')->orderByDesc('created_at')->orderByDesc('id')->limit(5)->get(); }
        catch (QueryException $error) { report($error); $reports = null; }
        return view('admin.overview', compact('metrics','reports'));
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Services\CropReport;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CropReportController
{
    public function __construct(private CropReport $reports) {}

    public function index(Request $r)
    {
        $rows = $this->reports->owned($r->user())->orderByDesc('crop_cycles.id')->get();

        return response()->json(['data' => $rows->map(fn ($c) => $c->only(['id', 'crop', 'season', 'field', 'farm', 'status']))]);
    }

    public function season(Request $r)
    {
        $v = $r->validate(['season' => ['required', 'string', 'max:255']]);

        return DB::transaction(fn () => response()->json(['data' => $this->reports->season($r->user(), $v['season'])]));
    }

    public function show(Request $r, int $id)
    {
        return DB::transaction(function () use ($r, $id) {
            $cycle = $this->reports->owned($r->user())->where('crop_cycles.id', $id)->firstOrFail();

            return response()->json(['data' => $this->reports->cycle($cycle)]);
        });
    }

    public function readiness(Request $r, int $id)
    {
        return DB::transaction(function () use ($r, $id) {
            $cycle = $this->reports->owned($r->user())->where('crop_cycles.id', $id)->firstOrFail();

            return response()->json(['data' => $this->reports->readiness($cycle)]);
        });
    }
}

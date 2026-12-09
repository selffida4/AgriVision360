<?php

namespace App\Http\Controllers\Api;

use App\Services\MarketReportIntake;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class MarketReportController
{
    public function target(Request $request, MarketReportIntake $intake, string $type, int $id)
    {
        return response()->json(['data' => ['label' => $intake->targetLabel($request->user(), $type, $id)]]);
    }

    public function __invoke(Request $request, MarketReportIntake $intake)
    {
        $input = $request->validate([
            'target_type' => ['required', Rule::in(['listing', 'user', 'offer'])],
            'target_id' => ['required', 'integer', 'min:1'],
            'reason' => ['required', Rule::in(MarketReportIntake::REASONS)],
            'explanation' => ['nullable', 'string'],
            'submission_key' => ['required', 'uuid'],
        ]);
        [$id, $created] = $intake->submit($request->user(), $input);

        return response()->json(['data' => ['id' => $id]], $created ? 201 : 200);
    }
}

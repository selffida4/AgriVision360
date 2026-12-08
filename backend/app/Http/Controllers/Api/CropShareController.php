<?php

namespace App\Http\Controllers\Api;

use App\Models\Expense;
use App\Models\Farm;
use App\Services\ExpenseAllocation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CropShareController
{
    public function __construct(private ExpenseAllocation $allocation) {}

    public function show(Farm $farm, int $field, int $cycle, int $expense)
    {
        $farm->fields()->findOrFail($field)->cycles()->findOrFail($cycle);

        return DB::transaction(function () use ($cycle, $expense) {
            $row = Expense::where('crop_cycle_id', $cycle)->findOrFail($expense);

            return response()->json(['data' => $this->allocation->state($row)]);
        });
    }

    public function save(Request $request, Farm $farm, int $field, int $cycle, int $expense)
    {
        $input = $request->validate(['version' => ['required', 'integer', 'min:1'], 'shares' => ['present', 'array', 'list'],
            'shares.*.cycle_id' => ['required', 'integer', 'min:1', 'distinct'], 'shares.*.amount_pkr' => ['required', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D']]);

        return $this->allocation->write($request->user(), $farm, $field, $cycle, $expense, $input['shares'], function ($crop, $cycles) use ($expense, $input, $request) {
            $row = Expense::where('crop_cycle_id', $crop->id)->lockForUpdate()->findOrFail($expense);

            return response()->json(['data' => $this->allocation->replace($request->user(), $row, $input)] + $this->allocation->summaries($cycles));
        });
    }
}

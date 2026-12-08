<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\ExpenseRequest;
use App\Models\Activity;
use App\Models\CropCycle;
use App\Models\Expense;
use App\Models\Farm;
use App\Models\Harvest;
use App\Services\CropBudget;
use App\Services\ExpenseLedger;
use App\Services\FarmHierarchy;
use App\Services\HarvestStock;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ExpenseController
{
    public function __construct(private FarmHierarchy $hierarchy, private ExpenseLedger $ledger, private CropBudget $budget) {}

    public function read(Request $request, Farm $farm, int $field, int $cycle, ?int $expense = null)
    {
        $parent = $farm->fields()->findOrFail($field);
        $crop = $parent->cycles()->findOrFail($cycle);
        $context = ['crop' => $crop->crop, 'editable' => ! $farm->archived_at && ! $parent->archived_at && HarvestStock::editable($crop)];
        $query = Expense::where('crop_cycle_id', $cycle);
        if ($expense !== null) {
            return response()->json($context + ['data' => $query->findOrFail($expense)]);
        }
        $filters = $request->validate(['phase' => ['nullable', Rule::in(Expense::PHASES)]]);
        if (isset($filters['phase'])) {
            $query->where('phase', $filters['phase']);
        }
        $rows = $query->orderByDesc('expense_date')->orderByDesc('id')->paginate(25);

        return response()->json($context + ['data' => $rows->items(), 'budget' => $this->budget->summary($crop),
            'meta' => ['current_page' => $rows->currentPage(), 'last_page' => $rows->lastPage()]]);
    }

    public function options(Farm $farm, int $field, int $cycle)
    {
        $parent = $farm->fields()->findOrFail($field);
        $crop = $parent->cycles()->findOrFail($cycle);
        $targets = CropCycle::join('fields', 'fields.id', '=', 'crop_cycles.field_id')->join('farms', 'farms.id', '=', 'fields.farm_id')
            ->where('farms.user_id', $farm->user_id)->orderBy('farms.name')->orderBy('fields.name')->orderByDesc('crop_cycles.id')
            ->get(['crop_cycles.id', 'crop_cycles.crop', 'crop_cycles.season', 'crop_cycles.status', 'fields.id as field_id', 'farms.id as farm_id',
                'fields.name as field', 'farms.name as farm', 'fields.archived_at as field_archived', 'farms.archived_at as farm_archived']);

        return response()->json(['data' => ['defaults' => Expense::DEFAULTS, 'crop' => $crop->crop, 'cycles' => $targets,
            'editable' => ! $farm->archived_at && ! $parent->archived_at && HarvestStock::editable($crop),
            'activities' => Activity::where('crop_cycle_id', $cycle)->orderByDesc('planned_date')->get(['id', 'type', 'planned_date']),
            'harvests' => Harvest::where('crop_cycle_id', $cycle)->orderByDesc('harvest_date')->get(['id', 'harvest_date'])]]);
    }

    public function save(ExpenseRequest $request, Farm $farm, int $field, int $cycle, ?int $expense = null)
    {
        return $this->hierarchy->write($request->user(), $farm, $field, function ($locked, $parent) use ($cycle, $expense, $request) {
            $crop = $parent->cycles()->lockForUpdate()->findOrFail($cycle);
            [$row,$created] = $this->ledger->save($request->user(), $crop, $request->validated(), $expense, $request->routeIs('mobile.expenses.confirm'));

            return response()->json(['data' => $row, 'affected_cycles' => [$cycle], 'budgets' => [(string) $cycle => $this->budget->summary($crop)]], $created ? 201 : 200);
        });
    }
}

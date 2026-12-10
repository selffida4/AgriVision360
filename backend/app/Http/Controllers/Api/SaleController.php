<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\SaleRequest;
use App\Models\User;
use App\Services\CropPlanning;
use App\Services\SaleCosts;
use App\Services\SaleLedger;
use Brick\Math\BigDecimal;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class SaleController
{
    public function __construct(private SaleLedger $ledger) {}

    public function cycles(Request $r)
    {
        abort_unless($r->user()->role === User::FARMER, 403);

        return response()->json(['data' => DB::table('crop_cycles as c')->join('fields as f', 'f.id', '=', 'c.field_id')->join('farms as a', 'a.id', '=', 'f.farm_id')
            ->where('a.user_id', $r->user()->id)->orderByDesc('c.id')->get(['c.id', 'c.crop', 'c.season', 'f.name as field', 'a.name as farm'])]);
    }

    public function options(Request $r, int $cycle)
    {
        return response()->json(['data' => $this->ledger->options($r->user(), $cycle)]);
    }

    public function index(Request $r, int $cycle)
    {
        $crop = $this->ledger->cycle($r->user(), $cycle);
        $page = DB::table('sales')->where('crop_cycle_id', $cycle)->where('farmer_id', $r->user()->id)->orderByDesc('sale_date')->orderByDesc('id')
            ->paginate(25, ['id', 'sale_date', 'buyer', 'quantity', 'unit', 'gross_pkr', 'costs_complete']);

        return response()->json(['data' => $page->items(), 'crop' => $crop->crop, 'page' => $page->currentPage(), 'last' => $page->lastPage()]);
    }

    public function detail(Request $r, int $id)
    {
        abort_unless($r->user()->role === User::FARMER, 403);

        return response()->json(['data' => $this->ledger->detail($r->user(), $id)]);
    }

    public function store(SaleRequest $r, int $cycle)
    {
        [$receipt,$created] = $this->ledger->record($r->user(), $cycle, $r->validated());

        return response()->json(['data' => $receipt], $created ? 201 : 200);
    }

    public function preview(Request $r, int $cycle, CropPlanning $units)
    {
        $this->ledger->cycle($r->user(), $cycle);
        $v = $r->validate(['quantity' => ['required', 'string', 'max:32', 'regex:/^\d+(?:\.\d+)?$/D'], 'unit' => ['required', Rule::in(['kg', 'maund'])],
            'price_pkr' => ['required', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'], 'price_basis' => ['required', Rule::in(['per_kg', 'per_maund'])],
            'batches' => ['sometimes', 'array', 'list'], 'batches.*.quantity' => ['required', 'string', 'max:32', 'regex:/^\d+(?:\.\d+)?$/D'], 'batches.*.unit' => ['required', Rule::in(['kg', 'maund'])]]);
        $kg = $units->kilograms($v['quantity'], $v['unit'], 'quantity');
        $sum = BigDecimal::zero();
        foreach ($v['batches'] ?? [] as $i => $line) {
            $sum = $sum->plus($units->kilograms($line['quantity'], $line['unit'], "batches.$i.quantity"));
        }

        return response()->json(['data' => ['gross_pkr' => SaleLedger::money($this->ledger->gross($kg, $v['price_pkr'], $v['price_basis'])), 'sold_kg' => $kg, 'allocated_kg' => (string) $sum->toScale(3)]]);
    }

    public function costs(Request $r, int $cycle, int $expense, SaleCosts $costs)
    {
        if ($r->isMethod('get')) {
            return response()->json(['data' => $costs->state($r->user(), $cycle, $expense)]);
        }
        $v = $r->validate(['version' => ['required', 'integer', 'min:1'], 'rows' => ['present', 'array', 'list'], 'rows.*.sale_id' => ['required', 'integer', 'distinct'], 'rows.*.amount_pkr' => ['required', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D']]);

        return response()->json(['data' => $costs->replace($r->user(),$cycle,$expense,$v)]);
    }
}

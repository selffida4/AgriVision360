<?php

namespace App\Http\Controllers\Api;

use App\Models\User;
use App\Services\MarketOffers;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class MarketOfferController
{
    public function __construct(private MarketOffers $offers) {}

    public function index(Request $request, ?int $id = null)
    {
        $this->offers->expire();
        $actor = $request->user();
        $query = $this->offers->visible($actor);
        if ($id !== null) {
            $data = $this->offers->project($query->where('o.id', $id)->firstOrFail(), $actor);
            $data['history'] = DB::table('crop_offer_history')->where('offer_id', $id)->orderBy('id')->get(['status', 'reason', 'created_at']);

            return response()->json(['data' => $data]);
        }
        if ($request->filled('status')) {
            $query->where('o.status', $request->query('status'));
        }
        if ($request->filled('listing_id')) {
            $query->where('o.listing_id', $request->query('listing_id'));
        }

        return $query->orderByDesc('o.id')->paginate(20)->through(fn ($row) => $this->offers->project($row, $actor));
    }

    public function store(Request $request, int $id)
    {
        $manual = $request->user()->role === User::FARMER;
        $v = $request->validate(['quantity' => ['required', 'string', 'max:32', 'regex:/^\d+(?:\.\d+)?$/D'], 'unit' => ['required', Rule::in(['kg', 'maund'])],
            'price_pkr' => ['required', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'], 'price_basis' => ['required', Rule::in(['per_kg', 'per_maund'])],
            'valid_minutes' => [$manual ? 'prohibited' : 'required', 'integer', 'between:1,1440'], 'estimated_costs' => ['nullable', 'array:transport,packaging,commission,commission_pct,loading_unloading,other'],
            'estimated_costs.commission_pct' => ['nullable','string','regex:/^\d{1,3}(?:\.\d{1,2})?$/D','numeric','between:0,100','prohibits:estimated_costs.commission'],
            'estimated_costs.*' => ['nullable', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'], 'submission_key' => ['required', 'uuid'],
            'buyer_name' => [$manual ? 'nullable' : 'prohibited', 'string', 'max:255'], 'buyer_contact' => [$manual ? 'nullable' : 'prohibited', 'string', 'max:255']]);
        [$offer,$created] = $this->offers->submit($request->user(), $id, $v);

        return response()->json(['data' => ['id' => $offer]], $created ? 201 : 200);
    }

    public function change(Request $request, int $id, string $action)
    {
        $request->validate(['confirmed' => ['required', 'accepted']]);
        $this->offers->expire();
        $this->offers->change($request->user(), $id, $action);

        return $this->index($request,$id);
    }
}

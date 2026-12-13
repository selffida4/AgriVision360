<?php

namespace App\Http\Controllers\Api;

use App\Models\Harvest;
use App\Models\Listing;
use App\Models\User;
use App\Services\CropPlanning;
use App\Services\HarvestStock;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class MarketEnquiryController
{
    private function visible(User $user)
    {
        return DB::table('market_enquiries as e')->join('listings as l', 'l.id', '=', 'e.listing_id')
            ->where(fn ($q) => $q->where('e.sender_id', $user->id)->orWhere('l.user_id', $user->id))
            ->select(['e.id', 'e.listing_id', 'e.sender_id', 'e.message', 'e.response', 'e.status', 'e.quantity', 'e.unit', 'e.price_pkr', 'e.price_basis', 'e.created_at', 'e.updated_at', 'e.responded_at', 'e.closed_at', 'e.closed_by', 'l.user_id as owner_id', 'l.title']);
    }

    public function index(Request $request, ?int $id = null)
    {
        $query = $this->visible($request->user());
        if ($id !== null) {
            return response()->json(['data' => $query->where('e.id', $id)->firstOrFail()]);
        }
        $request->validate(['direction' => ['nullable', Rule::in(['incoming', 'outgoing'])]]);
        if ($request->filled('direction')) {
            $query->where($request->direction === 'incoming' ? 'l.user_id' : 'e.sender_id', $request->user()->id);
        }

        return $query->orderByDesc('e.id')->paginate(20);
    }

    public function store(Request $request, int $id, CropPlanning $planning, HarvestStock $stock)
    {
        $input = $request->validate([
            'message' => ['nullable', 'string'], 'submission_key' => ['required', 'uuid'],
            'quantity' => ['nullable', 'required_with:unit', 'string', 'max:32', 'regex:/^\d+(?:\.\d+)?$/D'],
            'unit' => ['nullable', 'required_with:quantity', Rule::in(['kg', 'maund'])],
            'price_pkr' => ['nullable', 'required_with:price_basis', 'string', 'regex:/^\d{1,18}(?:\.\d{1,2})?$/D'],
            'price_basis' => ['nullable', 'required_with:price_pkr', Rule::in(['per_kg', 'per_maund'])],
        ]);
        $actor = $request->user();
        $values = ['listing_id' => $id, 'message' => $input['message'] ?? null, 'quantity' => $input['quantity'] ?? null, 'unit' => $input['unit'] ?? null,
            'price_pkr' => $input['price_pkr'] ?? null, 'price_basis' => $input['price_basis'] ?? null];
        $hash = hash('sha256', json_encode($values, JSON_THROW_ON_ERROR));

        return DB::transaction(function () use ($actor, $id, $input, $values, $hash, $stock, $planning) {
            User::whereKey($actor->id)->where('account_status','active')->lockForUpdate()->firstOrFail();
            $prior = DB::table('market_enquiries')->where('sender_id', $actor->id)->where('submission_key', $input['submission_key'])->lockForUpdate()->first();
            if ($prior) {
                abort_unless(hash_equals($prior->submission_hash, $hash), 409);

                return response()->json(['data' => ['id' => $prior->id]]);
            }
            $listing = Listing::discoverable($actor)->where('user_id', '!=', $actor->id)->whereKey($id)->lockForUpdate()->firstOrFail();
            if ($listing->harvest_id) {
                $batch = Harvest::lockForUpdate()->findOrFail($listing->harvest_id);
                abort_if($stock->batch($batch)['remaining_kg'] === '0.000', 409);
            }
            if ($listing->category !== 'crop' && ($values['quantity'] !== null || $values['price_pkr'] !== null)) {
                throw ValidationException::withMessages([$values['quantity'] !== null ? 'quantity' : 'price_pkr' => 'Crop terms require a crop listing.']);
            }
            if ($values['quantity'] !== null) {
                $planning->kilograms($values['quantity'], $values['unit'], 'quantity');
            }
            $time = now();
            $enquiry = DB::table('market_enquiries')->insertGetId($values + ['sender_id' => $actor->id, 'submission_key' => $input['submission_key'], 'submission_hash' => $hash, 'created_at' => $time, 'updated_at' => $time]);
            $this->notify($listing->user_id, 'enquiry_received', $enquiry);

            return response()->json(['data' => ['id' => $enquiry]], 201);
        }, 3);
    }

    public function respond(Request $request, int $id)
    {
        $data = $request->validate(['response' => ['required', 'string']]);

        return DB::transaction(function () use ($request, $id, $data) {
            $row = $this->visible($request->user())->where('e.id', $id)->where('l.user_id', $request->user()->id)->lockForUpdate()->firstOrFail();
            if ($row->status === 'responded' && $row->response === $data['response']) {
                return response()->json(['data' => ['id' => $id]]);
            }
            abort_unless($row->status === 'new', 409);
            DB::table('market_enquiries')->where('id', $id)->update(['status' => 'responded', 'response' => $data['response'], 'responded_at' => now(), 'updated_at' => now()]);
            if (User::whereKey($row->sender_id)->value('role') === User::PROVIDER) {
                $this->notify($row->sender_id, 'enquiry_response', $id);
            }

            return response()->json(['data' => ['id' => $id]]);
        }, 3);
    }

    public function close(Request $request, int $id)
    {
        $request->validate(['confirmed' => ['required', 'accepted']]);

        return DB::transaction(function () use ($request, $id) {
            $entry = $this->visible($request->user())->where('e.id', $id)->lockForUpdate()->firstOrFail();
            if ($entry->status !== 'closed') {
                abort_unless($entry->status === 'responded', 409);
                $time = now();
                DB::table('market_enquiries')->where('id', $id)->update(['status' => 'closed', 'closed_by' => $request->user()->id, 'closed_at' => $time, 'updated_at' => $time]);
            }

            return response()->json(['data' => $this->visible($request->user())->where('e.id', $id)->firstOrFail()]);
        }, 3);
    }

    private function notify(int $recipient, string $event, int $id): void
    {
        DB::table('market_notifications')->insert(['recipient_id' => $recipient, 'event' => $event, 'target_type' => 'enquiry', 'target_id' => $id, 'created_at' => now()]);
    }
}

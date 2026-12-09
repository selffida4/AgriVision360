<?php

namespace App\Http\Controllers\Api;

use App\Models\Listing;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;
use Throwable;

class ListingImageController
{
    public function show(Request $request, int $id, int $image)
    {
        Listing::whereKey($id)->where(fn ($q) => $q->where('user_id', $request->user()->id)
            ->orWhereIn('id', Listing::discoverable($request->user())->select('id')))->firstOrFail();
        $row = DB::table('listing_images')->where('listing_id', $id)->where('id', $image)->firstOrFail();

        return Storage::disk('local')->response($row->path, null, ['Content-Type' => $row->mime, 'Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff'], 'inline');
    }

    public function store(Request $request, int $id)
    {
        $input = $request->validate(['image' => ['required', 'file', 'max:2048', 'mimetypes:image/jpeg,image/png,image/webp'], 'upload_key' => ['required', 'uuid']]);
        $file = $input['image'];
        $info = @getimagesize($file->getRealPath());
        if (! $info || ! in_array($info['mime'], ['image/jpeg', 'image/png', 'image/webp'], true) || $info['mime'] !== $file->getMimeType()) {
            throw ValidationException::withMessages(['image' => 'Invalid image.']);
        }
        $digest = hash_file('sha256', $file->getRealPath());
        $stored = null;
        try {
            return DB::transaction(function () use ($request, $id, $input, $file, $info, $digest, &$stored) {
                $listing = Listing::where('user_id', $request->user()->id)->lockForUpdate()->findOrFail($id);
                abort_unless(in_array($listing->status, ['draft', 'active', 'paused', 'partially_available', 'unavailable'], true) && ! ($listing->expires_at?->isPast()), 409);
                $images = DB::table('listing_images')->where('listing_id', $id);
                $existing = (clone $images)->where('upload_key', $input['upload_key'])->first();
                if ($existing) {
                    abort_unless(hash_equals($existing->digest, $digest), 409);

                    return response()->json(['data' => ['id' => $existing->id]]);
                }
                if ($images->count() >= 5) {
                    throw ValidationException::withMessages(['image' => 'Five images are already stored.']);
                }
                $stored = $file->store("listing-images/$id", 'local');
                abort_unless($stored, 500);
                $image = DB::table('listing_images')->insertGetId(['listing_id' => $id, 'path' => $stored, 'mime' => $info['mime'], 'digest' => $digest, 'upload_key' => $input['upload_key']]);

                return response()->json(['data' => ['id' => $image]], 201);
            });
        } catch (Throwable $failure) {
            if ($stored) {
                Storage::disk('local')->delete($stored);
            }
            throw $failure;
        }
    }

    public function destroy(Request $request, int $id, int $image)
    {
        DB::transaction(function () use ($request, $id, $image) {
            $listing = Listing::where('user_id', $request->user()->id)->lockForUpdate()->findOrFail($id);
            abort_unless(in_array($listing->status, ['draft', 'active', 'paused', 'partially_available', 'unavailable'], true) && ! ($listing->expires_at?->isPast()), 409);
            $query = DB::table('listing_images')->where('listing_id', $id)->where('id', $image);
            if ($row = $query->first()) {
                $query->delete();
                DB::afterCommit(fn () => Storage::disk('local')->delete($row->path));
            }
        });

        return response()->json(['data' => ['deleted' => true]]);
    }
}

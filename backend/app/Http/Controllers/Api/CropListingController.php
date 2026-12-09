<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\CropListingRequest;
use App\Services\CropListingWriter;

class CropListingController
{
    public function save(CropListingRequest $request, CropListingWriter $writer, ?int $id = null)
    {
        return response()->json(['data' => $writer->save($request->user(), $request->validated(), $id)], $id === null ? 201 : 200);
    }
}

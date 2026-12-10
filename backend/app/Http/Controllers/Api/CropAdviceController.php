<?php

namespace App\Http\Controllers\Api;

use App\Models\User;
use App\Services\CropAdvice;
use Illuminate\Http\Request;

class CropAdviceController
{
    public function __invoke(Request $request, CropAdvice $service)
    {
        abort_unless($request->user()->role === User::FARMER, 403);
        $v = $request->validate(['offset_minutes' => ['required', 'integer', 'between:-840,840']]);
        $today = now('UTC')->addMinutes((int) $v['offset_minutes'])->toDateString();
        if ($request->isMethod('post')) {
            $data = $request->validate(['identity' => ['required', 'string', 'max:80'], 'facts_hash' => ['required', 'string', 'size:64']]);
            $service->dismiss($request->user(), $today, $data['identity'], $data['facts_hash']);
        }

        return response()->json(['data' => $service->current($request->user(), $today)]);
    }
}

<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\FarmRecordRequest;
use App\Http\Resources\FarmResource;
use App\Http\Resources\FieldResource;
use App\Models\Farm;
use App\Models\Field;
use App\Services\FarmHierarchy;
use Illuminate\Http\Request;

class FarmController
{
    public function __construct(private FarmHierarchy $hierarchy) {}

    public function index(Request $request)
    {
        return FarmResource::collection(Farm::where('user_id', $request->user()->id)
            ->withCount('fields')->orderBy('name')->orderBy('id')->paginate());
    }

    public function store(FarmRecordRequest $request)
    {
        $farm = new Farm($request->validated());
        $farm->user_id = $request->user()->id;
        $farm->save();

        return new FarmResource($farm->loadCount('fields'));
    }

    public function show(Farm $farm)
    {
        $farm->loadCount('fields')->load(['fields' => fn ($q) => $q->withCount('cycles')->orderBy('name')->orderBy('id')]);
        $farm->fields->each(fn (Field $field) => $field->setRelation('farm', $farm));

        return new FarmResource($farm);
    }

    public function update(FarmRecordRequest $request, Farm $farm)
    {
        return $this->hierarchy->write($request->user(), $farm, null, function (Farm $locked) use ($request) {
            $locked->update($request->validated());

            return new FarmResource($locked->loadCount('fields'));
        });
    }

    public function storeField(FarmRecordRequest $request, Farm $farm)
    {
        return $this->hierarchy->write($request->user(), $farm, null, function (Farm $locked) use ($request) {
            $field = $locked->fields()->create($request->validated())->refresh();

            return new FieldResource($field->setRelation('farm', $locked)->loadCount('cycles'));
        });
    }

    public function showField(Farm $farm, int $field)
    {
        $record = $farm->fields()->withCount('cycles')->with('cycles:id,field_id,status')->findOrFail($field);

        return new FieldResource($record->setRelation('farm', $farm));
    }

    public function updateField(FarmRecordRequest $request, Farm $farm, int $field)
    {
        return $this->hierarchy->write($request->user(), $farm, $field, function (Farm $locked, Field $record) use ($request) {
            $record->update($request->validated());

            return new FieldResource($record->refresh()->setRelation('farm', $locked)->loadCount('cycles'));
        });
    }

    public function archive(Request $request, Farm $farm, ?int $field = null)
    {
        $this->hierarchy->write($request->user(), $farm, $field,
            fn ($locked, $record) => $this->hierarchy->archiveOrDelete($locked, $record, true, null));

        return response()->json(['data' => null]);
    }

    public function destroy(Request $request, Farm $farm, ?int $field = null)
    {
        $count = $field === null ? $request->validate(['fields_count' => ['required', 'integer', 'min:0']])['fields_count'] : null;
        $this->hierarchy->write($request->user(), $farm, $field,
            fn ($locked, $record) => $this->hierarchy->archiveOrDelete($locked, $record, false, $count));

        return response()->json(['data' => null]);
    }
}

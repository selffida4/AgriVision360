<?php

namespace App\Services;

use App\Models\CropCycle;
use App\Models\Farm;
use App\Models\Field;
use App\Models\User;
use Closure;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;

class FarmHierarchy
{
    // All writers take the owner farm lock before the field lock. The restrictive
    // foreign keys protect history even when two database connections race.
    public function write(User $owner, Farm $farm, ?int $fieldId, Closure $operation): mixed
    {
        return DB::transaction(function () use ($owner, $farm, $fieldId, $operation) {
            $locked = Farm::query()->lockForUpdate()->findOrFail($farm->id);
            Gate::forUser($owner)->authorize('manage', $locked);
            $field = $fieldId === null ? null : $locked->fields()->lockForUpdate()->findOrFail($fieldId);
            if ($locked->archived_at || $field?->archived_at) {
                $this->conflict('archived_read_only');
            }

            return $operation($locked, $field);
        }, 3);
    }

    public function archiveOrDelete(Farm $farm, ?Field $field, bool $archive, ?int $confirmedCount): void
    {
        $fields = $farm->fields();
        if ($field !== null) {
            $fields->whereKey($field->id);
        }
        $fieldIds = $fields->orderBy('id')->lockForUpdate()->pluck('id');
        $history = CropCycle::whereIn('field_id', $fieldIds);
        if ($archive) {
            if ($history->whereNotIn('status', ['completed', 'archived'])->exists()) {
                $this->conflict('active_cycles');
            }
            ($field ?? $farm)->forceFill(['archived_at' => now()])->save();

            return;
        }
        if ($history->exists()) {
            $this->conflict('linked_history');
        }
        if ($field === null && $fieldIds->count() !== $confirmedCount) {
            $this->conflict('field_count_changed');
        }
        Field::whereIn('id', $fieldIds)->delete();
        if ($field === null) {
            $farm->delete();
        }
    }

    private function conflict(string $code): never
    {
        throw new HttpResponseException(response()->json(['code' => $code], 409));
    }
}

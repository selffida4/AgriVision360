<?php

namespace App\Http\Requests;

use App\Services\CropPlanning;

class LossRequest extends HarvestRequest
{
    public function rules(): array
    {
        if ($this->routeIs('mobile.losses.reverse')) {
            return ['version' => ['required', 'integer', 'min:1']];
        }
        $rules = parent::rules();
        unset($rules['harvest_date'], $rules['grade'], $rules['notes']);
        return $rules + ['loss_date' => ['required', 'date_format:Y-m-d'], 'details' => ['nullable', 'string', 'max:10000']];
    }

    public function values(): array
    {
        $values = $this->safe()->only(['quantity', 'unit', 'loss_date', 'details']);
        $values['details'] ??= null;
        $values['quantity_kg'] = app(CropPlanning::class)->kilograms($values['quantity'], $values['unit'], 'quantity');
        return $values;
    }
}

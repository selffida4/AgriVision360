<?php

namespace App\Http\Middleware;

use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;

class PortalRequestForgery extends PreventRequestForgery
{
    protected function hasValidOrigin($request)
    {
        // Staff actions must also reject stale session forms from this same origin.
        return !$request->is('admin', 'admin/*') && parent::hasValidOrigin($request);
    }
}

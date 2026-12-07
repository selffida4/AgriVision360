<?php

namespace App\Policies;

use App\Models\Farm;
use App\Models\User;

class FarmPolicy
{
    public function viewAny(User $user): bool
    {
        return $user->role === User::FARMER;
    }

    public function manage(User $user, Farm $farm): bool
    {
        return $this->viewAny($user) && $farm->user_id === $user->id;
    }
}

<?php

namespace App\Console\Commands;

use App\Models\User;
use App\Services\AccountRetention;
use Illuminate\Console\Command;

class AnonymizeAccount extends Command
{
    protected $signature = 'agrivision:anonymize {user} {admin}';
    protected $description = 'Preview and anonymize an eligible mobile account during maintenance';

    public function handle(AccountRetention $retention): int
    {
        foreach (['user', 'admin'] as $key) {
            if (!filter_var($this->argument($key), FILTER_VALIDATE_INT, ['options'=>['min_range'=>1]])) {
                return self::INVALID;
            }
        }
        $user = (int) $this->argument('user');
        $admin = (int) $this->argument('admin');
        try {
            $preview = $retention->review($user, $admin);
            foreach ($preview as $type => $count) {
                $this->line("$type $count");
            }
            if (!app()->runningUnitTests() && !app()->isDownForMaintenance()) {
                $this->error('Drain requests and workers and enter maintenance mode before applying.');
                return self::FAILURE;
            }
            if (!$this->confirm("Irreversibly anonymize mobile account #$user?")) {
                return self::FAILURE;
            }
            $pending = $retention->review($user, $admin, $preview);
            if ($pending) {
                $this->error('Account anonymized. Private file cleanup required for image IDs '.implode(', ', $pending));
                return self::FAILURE;
            }
            $this->info('Account anonymized. History retained.');
            return self::SUCCESS;
        } catch (\DomainException $error) {
            $this->error($error->getMessage());
            return self::FAILURE;
        }
    }
}

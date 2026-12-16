<?php

namespace App\Console\Commands;

use App\Models\KnowledgeVersion;
use App\Models\User;
use App\Services\PortalAudit;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class PairArticles extends Command
{
    protected $signature = 'agrivision:pair-articles {english} {urdu} {admin}';
    protected $description = 'Associate two independently reviewed versions of the same article';

    public function handle(): int
    {
        $ids = [$this->argument('english'), $this->argument('urdu')];
        $records = KnowledgeVersion::findMany($ids)->keyBy('id');
        foreach ($ids as $index => $id) {
            $article = $records->get($id);
            if (!$article || $article->language !== ['en', 'ur'][$index]) {
                $this->error('Supply an English and an Urdu record in that order.');
                return self::FAILURE;
            }
            $this->line("#$id $article->language · $article->title · $article->status");
        }
        if (!$this->confirm('Do these records represent the same article?')) {
            return self::FAILURE;
        }
        $paired = DB::transaction(function () use ($ids, $records) {
            $admin = User::where('role', User::ADMIN)->where('account_status', 'active')
                ->where('must_change_password', false)->lockForUpdate()->find($this->argument('admin'));
            $rows = KnowledgeVersion::whereIn('article_group', $records->pluck('article_group'))
                ->orderBy('id')->lockForUpdate()->get()->keyBy('id');
            if (!$admin || $rows->count() !== 2 || $rows->pluck('article_group')->unique()->count() !== 2) {
                return false;
            }
            foreach ($records as $id => $old) {
                $row = $rows->get($id);
                if (!$row || $row->revision !== $old->revision || $row->article_group !== $old->article_group
                    || !in_array($row->status, ['reviewed', 'published', 'unpublished'], true)
                    || !hash_equals($row->review_hash ?? '', $row->contentHash())) {
                    return false;
                }
            }
            $translation = $rows[$ids[1]];
            $previous = $translation->article_group;
            $translation->article_group = $rows[$ids[0]]->article_group;
            $translation->revision++;
            $translation->save();
            PortalAudit::record($admin, 'articles_paired', 'article', $translation->id,
                'Paired with English article #'.$ids[0], $previous, $translation->article_group);
            return true;
        }, 3);
        if (!$paired) {
            $this->error('Check the operator, current reviews, existing pairings and revisions.');
            return self::FAILURE;
        }
        $this->info('Article versions paired.');
        return self::SUCCESS;
    }
}

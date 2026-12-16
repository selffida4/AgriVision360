<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

class KnowledgeVersion extends Model
{
    protected $fillable=['title','language','crop','topic','body','source'];

    public function contentHash(): string
    {
        $content=[];
        foreach ($this->fillable as $key) { $content[$key]=$this->getAttribute($key); }
        return hash('sha256',json_encode($content,JSON_THROW_ON_ERROR|JSON_UNESCAPED_UNICODE));
    }

    public function scopePublished(Builder $query): Builder
    {
        return $query->where('status','published')->whereNotNull('reviewed_at')->whereNotNull('review_hash')
            ->whereNotNull('reviewer_id')->whereNotNull('review_date')->whereNotNull('source')
            ->whereNotNull('body')->whereNotNull('crop')->whereNotNull('topic');
    }
}

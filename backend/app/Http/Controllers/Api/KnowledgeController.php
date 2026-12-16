<?php

namespace App\Http\Controllers\Api;

use App\Models\KnowledgeVersion;
use Illuminate\Http\Request;

class KnowledgeController
{
    private const CARD = ['id', 'article_group', 'title', 'crop', 'topic', 'language', 'review_date'];

    public function index(Request $request)
    {
        $filters = $request->validate([
            'page' => 'sometimes|integer|min:1|max:100000',
            'q' => 'nullable|string|max:255',
            'topic' => 'nullable|string|max:100',
            'crop' => 'nullable|string|max:100',
            'language' => 'sometimes|in:en,ur',
        ]);
        $published = KnowledgeVersion::published();
        $query = clone $published;
        foreach (['crop', 'topic'] as $key) {
            if (filled($filters[$key] ?? null)) {
                $query->where($key, $filters[$key]);
            }
        }
        if (filled($filters['q'] ?? null)) {
            $query->whereRaw('LOCATE(?, title) > 0', [$filters['q']]);
        }
        $groups = $query->select('article_group')->selectRaw('MAX(review_date) as latest')
            ->groupBy('article_group')->orderByDesc('latest')->orderBy('article_group')->paginate(15);
        $versions = (clone $published)->whereIn('article_group', $groups->pluck('article_group'))
            ->orderBy('language')->get(self::CARD)->groupBy('article_group');
        $cards = [];
        foreach ($groups as $group) {
            $choices = $versions->get($group->article_group);
            if (!$choices) {
                continue;
            }
            $selected = $choices->firstWhere('language', $filters['language'] ?? 'en') ?? $choices->first();
            $cards[] = $selected->except('article_group') + ['languages' => $choices->pluck('language')];
        }
        return response()->json(['data' => [
            'items' => $cards, 'last_page' => $groups->lastPage(),
            'crops' => (clone $published)->distinct()->orderBy('crop')->pluck('crop'),
            'topics' => (clone $published)->distinct()->orderBy('topic')->pluck('topic'),
        ]])->header('Cache-Control', 'private, no-store');
    }

    public function show(Request $request, int $id)
    {
        $language = $request->validate(['language' => 'sometimes|in:en,ur'])['language'] ?? null;
        $group = KnowledgeVersion::published()->whereKey($id)->value('article_group');
        abort_unless($group, 404);
        $versions = KnowledgeVersion::published()->where('article_group', $group)
            ->get([...self::CARD, 'body', 'source']);
        $anchor = $versions->firstWhere('id', $id);
        abort_unless($anchor, 404);
        $version = $versions->firstWhere('language', $language ?? $anchor->language);
        return response()->json(['data' => [
            'article' => $version?->except('article_group'),
            'languages' => $versions->pluck('language'),
        ]])->header('Cache-Control', 'private, no-store');
    }
}

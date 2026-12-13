<?php

namespace App\Http\Controllers\Admin;

use App\Models\KnowledgeVersion;
use App\Services\PortalAudit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class KnowledgeController
{
    public function index(Request $request)
    {
        $filter=$request->validate(['q'=>'nullable|string|max:255','crop'=>'nullable|string|max:100','topic'=>'nullable|string|max:100',
            'language'=>'nullable|in:en,ur','status'=>'nullable|in:draft,reviewed,published,unpublished,retired']);
        $query=KnowledgeVersion::query();
        foreach ($filter as $key=>$value) {
            if (filled($value)) { $key==='q' ? $query->where('title','like',"%$value%") : $query->where($key,$value); }
        }
        $articles=$query->orderByDesc('updated_at')->orderByDesc('id')->paginate(20)->withQueryString();
        return view('admin.knowledge',compact('articles'));
    }

    public function edit(?int $id=null)
    {
        $article=$id ? KnowledgeVersion::findOrFail($id) : new KnowledgeVersion(['language'=>'en']);
        return view('admin.article',compact('article'));
    }

    public function preview(int $id)
    {
        return view('admin.preview',['article'=>KnowledgeVersion::findOrFail($id)]);
    }

    public function save(Request $request,?int $id=null)
    {
        $v=$request->validate(['title'=>'required|string|max:255','language'=>'required|in:en,ur','topic'=>'nullable|string|max:100',
            'crop'=>'nullable|string|max:100','body'=>'nullable|string|max:65000','source'=>'nullable|string|max:1000',
            'revision'=>$id?'required|integer|min:0':'prohibited','confirm'=>'sometimes|accepted']);
        $saved=DB::transaction(function () use ($request,$v,$id) {
            $article=$id?KnowledgeVersion::lockForUpdate()->findOrFail($id):new KnowledgeVersion;
            abort_if($id && ($article->revision!=$v['revision'] || $article->status==='retired'),409);
            $before=$article->status;
            if (!$id) { $article->article_group=(string)Str::uuid(); $article->revision=0; }
            $article->fill($v);
            if (!$article->isDirty() && $id) {return [$id,null];}
            if ($before==='published' && !$request->boolean('confirm')) {
                throw ValidationException::withMessages(['confirm'=>__('Confirm withdrawal of the published version before saving changes.')]);
            }
            $article->forceFill(['status'=>'draft','reviewer_id'=>null,'reviewed_at'=>null,'review_date'=>null,'review_hash'=>null,'revision'=>$article->revision+1])->save();
            $event=PortalAudit::record($request->user(),$id?'article_edited':'article_created','article',$article->id,null,$before,'draft');
            return [$article->id,$event];
        },3);
        return redirect()->route('admin.knowledge.edit',$saved[0])->with('success','Saved')->with('event',$saved[1]);
    }

    public function transition(Request $request,int $id,string $action)
    {
        $review=in_array($action,['review','review_publish'],true);
        $v=$request->validate(['confirm'=>'accepted','revision'=>'required|integer|min:0',
            'reason'=>in_array($action,['unpublish','retire'],true)?'required|string|max:255':'nullable|string|max:255',
            'review_date'=>$review?'required|date_format:Y-m-d|before_or_equal:today':'prohibited']);
        $event=DB::transaction(function () use ($request,$id,$v,$action,$review) {
            $a=KnowledgeVersion::lockForUpdate()->findOrFail($id);
            $before=$a->status;
            abort_if($a->revision!=$v['revision'] || $before==='retired',409);
            if ($review) {
                abort_unless(in_array($before,['draft','unpublished','reviewed'],true),409);
                foreach (['title','crop','topic','language','body','source'] as $field) {
                    if (blank($a->$field)) { throw ValidationException::withMessages([$field=>__('Complete all article fields before review.')]); }
                }
                if (preg_match('/^(javascript|data|file|vbscript):/i',trim($a->source))
                    || (preg_match('~^https?://~i',$a->source) && !filter_var($a->source,FILTER_VALIDATE_URL))) {
                    throw ValidationException::withMessages(['source'=>__('Enter a source citation or a valid HTTP or HTTPS address.')]);
                }
                $a->review_hash=$a->contentHash();
                $a->reviewer_id=$request->user()->id; $a->reviewed_at=now(); $a->review_date=$v['review_date'];
            }
            $a->status=match($action) {
                'review'=>'reviewed','review_publish'=>'published',
                'publish'=>in_array($before,['reviewed','unpublished'],true) && hash_equals($a->review_hash??'',$a->contentHash()) ? 'published' : abort(409),
                'unpublish'=>$before==='published'?'unpublished':abort(409),'retire'=>'retired',
            };
            $a->revision++; $a->save();
            if ($review) {
                DB::table('knowledge_reviews')->insert(['version_id'=>$a->id,'revision'=>$a->revision,
                    'reviewer_id'=>$a->reviewer_id,'content_hash'=>$a->review_hash,'review_date'=>$a->review_date,'created_at'=>$a->reviewed_at,
                    'content'=>json_encode($a->only(['title','crop','topic','language','source','body']),JSON_THROW_ON_ERROR|JSON_UNESCAPED_UNICODE)]);
            }
            return PortalAudit::record($request->user(),'article_'.$action,'article',$id,$v['reason']??null,$before,$a->status);
        },3);
        return redirect()->route('admin.knowledge.edit',$id)->with('success','Action recorded')->with('event',$event);
    }
}

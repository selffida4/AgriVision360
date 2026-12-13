@extends('admin.layout',['title'=>$article->exists?'Article details':'New article'])
@section('content')<a class="back" href="{{ route('admin.knowledge') }}">{{ __('Knowledge') }}</a>
<div class="split"><form class="card portal-form" data-draft method="post" action="{{ route('admin.knowledge.save',$article->exists?[$article->id]:[]) }}">@csrf
<fieldset class="portal-form" @disabled($article->status==='retired')>
@foreach(['title'=>'Title','topic'=>'Topic','crop'=>'Crop','source'=>'Source'] as $key=>$label)<label>{{ __($label) }}<input dir="auto" name="{{ $key }}" value="{{ old($key,$article->$key) }}" @required($key==='title')></label>@error($key)<span class="error">{{ __($message) }}</span>@enderror @endforeach
<label>{{ __('language') }}<select name="language">@foreach(['en','ur'] as $lang)<option value="{{ $lang }}" @selected(old('language',$article->language)===$lang)>{{ __($lang) }}</option>@endforeach</select></label>
<label>{{ __('Body') }}<textarea dir="auto" name="body">{{ old('body',$article->body) }}</textarea></label></fieldset>
@if($article->status!=='retired')<input type="hidden" name="revision" value="{{ $article->revision }}" @disabled(!$article->exists)>
@if($article->status==='published')
<button type="button" class="btn primary" data-dialog="published-edit">{{ __('Save draft') }}</button>
<dialog id="published-edit"><h2>{{ __('Save draft') }}</h2><p><bdi>{{ $article->title }}</bdi></p>
<label><input type="checkbox" required name="confirm" value="1"> {{ __('Confirm withdrawal of the published version before saving changes.') }}</label>
<div class="actions"><button type="button" class="btn" data-close>{{ __('Cancel') }}</button><button class="btn primary">{{ __('Confirm') }}</button></div></dialog>
@else<button class="btn primary">{{ __('Save draft') }}</button>@endif @endif</form>
@if($article->exists)<section class="card stack"><h2>{{ __($article->status) }}</h2><p>{{ __('Review date') }} · {{ $article->review_date??__('Unreviewed') }}</p><a class="btn" href="{{ route('admin.knowledge.preview',$article->id) }}">{{ __('Protected preview') }}</a>
@foreach(match($article->status){'draft'=>['review','review_publish','retire'],'reviewed','unpublished'=>['publish','retire'],'published'=>['unpublish','retire'],default=>[]} as $action)
<button class="btn" data-dialog="{{ $action }}">{{ __($action) }}</button>
<dialog id="{{ $action }}"><form class="portal-form" method="post" action="{{ route('admin.knowledge.transition',[$article->id,$action]) }}">@csrf<h2>{{ __($action) }}</h2><p><bdi>{{ $article->title }}</bdi> · {{ __($article->language) }}</p>
<input type="hidden" name="revision" value="{{ $article->revision }}">
@if(in_array($action,['review','review_publish']))<label>{{ __('Review date') }}<input type="date" name="review_date" max="{{ now()->toDateString() }}" required></label><p>{{ __('I reviewed this saved language version and its source.') }}</p>@endif
@if(in_array($action,['unpublish','retire']))<label>{{ __('Reason') }}<textarea name="reason" required maxlength="255"></textarea></label>@endif
<label><span><input name="confirm" type="checkbox" required value="1"> {{ __('I confirm this action.') }}</span></label><div class="actions"><button type="button" class="btn" data-close>{{ __('Cancel') }}</button><button class="btn primary">{{ __('Confirm') }}</button></div></form></dialog>
@endforeach</section>@endif</div>
<dialog id="discard-draft"><h2>{{ __('Discard unsaved changes?') }}</h2><div class="actions"><button class="btn" data-close>{{ __('Continue editing') }}</button><button class="btn danger" data-discard>{{ __('Discard') }}</button></div></dialog>@endsection

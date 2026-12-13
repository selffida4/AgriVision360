@props(['value','dateOnly'=>false])
@if($value)<time datetime="{{ \Illuminate\Support\Carbon::parse($value)->toIso8601String() }}"><bdi>{{ \Illuminate\Support\Carbon::parse($value)->locale(app()->getLocale())->isoFormat($dateOnly ? 'D MMM YYYY' : 'D MMM YYYY HH:mm') }}</bdi></time>@endif

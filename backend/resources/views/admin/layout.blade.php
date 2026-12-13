<!doctype html><html lang="{{ app()->getLocale() }}" dir="{{ app()->getLocale()==='ur'?'rtl':'ltr' }}">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{{ __($title) }} · AgriVision360</title>
<link rel="stylesheet" href="{{ asset('admin-assets/bootstrap.min.css') }}"><link rel="stylesheet" href="{{ asset('admin-assets/portal.css') }}"><link rel="stylesheet" href="{{ asset('admin-assets/live.css') }}"><script defer src="{{ asset('admin-assets/portal.js') }}"></script></head>
<body><div class="app">
@php($full=auth()->check() && !auth()->user()->must_change_password && !request()->routeIs('admin.login'))
@if($full)<aside id="portal-menu" class="sidebar"><div><strong class="brandname">AgriVision360</strong><p class="brandsub">{{ __('Administration portal') }}</p></div><nav class="navlist">
@foreach(['overview'=>'Overview','users'=>'Users','reports'=>'Moderation','knowledge'=>'Knowledge','settings'=>'Settings'] as $name=>$label)
<a class="navitem {{ request()->routeIs('admin.'.$name.'*')?'active':'' }}" href="{{ url('/admin'.($name==='overview'?'':'/'.$name)) }}"><svg class="icon" aria-hidden="true"><use href="{{ asset('admin-assets/navigation.svg') }}#{{ $name }}"></use></svg>{{ __($label) }}</a>@endforeach</nav><span class="sidebottom">{{ __('Protected workspace') }}</span></aside>@endif
<div class="main"><header class="topbar"><strong>AgriVision360</strong>@if($full)<button type="button" class="menu-toggle btn" aria-controls="portal-menu" aria-expanded="false">{{ __('Menu') }}</button>@endif
<div class="right"><form method="post" action="{{ route('admin.locale') }}">@csrf<button class="btn" name="locale" value="{{ app()->getLocale()==='ur'?'en':'ur' }}">{{ app()->getLocale()==='ur'?'English':'اردو' }}</button></form>
@if(auth()->check() && !request()->routeIs('admin.login'))<bdi>{{ auth()->user()->name }}</bdi>@if($full)<a href="{{ route('admin.password') }}">{{ __('Change password') }}</a>@endif
<form method="post" action="{{ route('admin.logout') }}">@csrf<button class="btn">{{ __('Sign out') }}</button></form>@endif</div></header>
<main class="content {{ $full?'':'auth-wrap' }}"><div class="pagehead"><h1>{{ __($title) }}</h1></div>
@if(session('success'))<p class="alert alert-success" role="status">{{ __(session('success')) }} @if(session('event')) #{{ session('event') }} @endif</p>@endif
@if($errors->any())<div class="alert alert-danger" role="alert">@foreach($errors->all() as $error)<div>{{ __($error) }}</div>@endforeach</div>@endif
@yield('content')</main></div></div></body></html>

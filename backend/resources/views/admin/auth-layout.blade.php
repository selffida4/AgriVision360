<!doctype html><html lang="en" dir="ltr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{{ __($title) }} · AgriVision360</title>
<link rel="stylesheet" href="{{ asset('admin-assets/bootstrap.min.css') }}"><link rel="stylesheet" href="{{ asset('admin-assets/portal.css') }}"><link rel="stylesheet" href="{{ asset('admin-assets/live.css') }}"><script defer src="{{ asset('admin-assets/portal.js') }}"></script></head>
<body><main class="auth"><div class="authlayout"><aside class="authaside"><div class="brand"><div><strong class="brandname">AgriVision360</strong><div class="brandsub">{{ __('Administration portal') }}</div></div></div><section><h1>{{ __('Account support and moderation') }}</h1><p>{{ __('Manage reports, accounts and reviewed knowledge.') }}</p></section><span class="authnote">{{ __('Protected workspace') }}</span></aside>
<section class="authcard"><h1>{{ __($title) }}</h1>
@if($errors->any())<p role="alert" class="error">{{ __($errors->first()) }}</p>@endif
@yield('content')
@if(auth()->check() && !request()->routeIs('admin.login'))<form method="post" action="{{ route('admin.logout') }}">@csrf<button class="btn">{{ __('Sign out') }}</button></form>@endif</section></div></main></body></html>

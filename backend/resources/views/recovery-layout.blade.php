<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="referrer" content="no-referrer">
    <title>@yield('title') | AgriVision360</title>
    <style>
        body { font: 1rem/1.5 system-ui, sans-serif; margin: 0; color: #183528; background: #f2f5ed; }
        main { max-inline-size: 34rem; margin: 5vh auto; padding: clamp(1rem, 6vw, 2rem); background: white; border-radius: 1rem; }
        form { display: grid; gap: 1rem; margin-block: 1rem; }
        label { display: grid; gap: .3rem; }
        input, button { padding: .65rem; font: inherit; }
        button { color: white; background: #24593a; border: 0; border-radius: .35rem; }
        .error { color: #a12525; }
        output { display: block; overflow-wrap: anywhere; font-family: monospace; }
        [hidden] { display: none !important; }
    </style>
</head>
<body>
<main>
    <p>AgriVision360</p>
    <h1>@yield('title')</h1>
    @yield('content')
</main>
</body>
</html>

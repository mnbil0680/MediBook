<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="Sign in to your MediBook patient account.">
    <title>Sign in — MediBook</title>
    <link rel="icon" href="assets/favicon.svg" type="image/svg+xml">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet">
    <link rel="stylesheet" href="css/style.css">
    <script src="js/app.js" defer></script>
</head>
<body>

<div class="auth-page">
    <div class="auth-shell">
        <aside class="auth-aside">
            <a class="brand" href="index.jsp" aria-label="MediBook home">
                <span class="brand__mark" aria-hidden="true">
                    <img class="brand__mark-img" src="assets/logo-mark.svg" alt="" width="42" height="42">
                </span>
                <span class="brand__name">Medi<span>Book</span><span class="brand__tag">Clinic appointments</span></span>
            </a>

            <div class="auth-aside__body">
                <h2>Good care starts with a simple hello.</h2>
                <p>Sign in to manage your appointments, review visit details and keep your care in one calm place.</p>

                <ul class="check-list">
                    <li>
                        <span class="check-list__icon" aria-hidden="true">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5L20 7"/></svg>
                        </span>
                        Book and reschedule in seconds
                    </li>
                    <li>
                        <span class="check-list__icon" aria-hidden="true">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5L20 7"/></svg>
                        </span>
                        See prices after insurance &amp; loyalty discounts
                    </li>
                    <li>
                        <span class="check-list__icon" aria-hidden="true">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5L20 7"/></svg>
                        </span>
                        Get email and SMS confirmations
                    </li>
                </ul>

                <div class="auth-quote">
                    <strong>“The whole visit took less time than the queue at my old clinic.”</strong><br>
                    Nour A. &middot; patient since 2024
                </div>
            </div>
        </aside>

        <main class="auth-main">
            <div class="auth-main__top">
                <span>New to MediBook? <a href="register.jsp">Create account</a></span>
            </div>

            <h1 class="auth-title">Welcome back</h1>
            <p class="auth-sub">Sign in to book a visit or manage your appointments.</p>

            <div class="alert alert--error" data-flash role="status" aria-live="polite" hidden></div>

            <form class="form" action="login" method="POST" data-validate>
                <div class="field">
                    <label for="login-email">Email address</label>
                    <div class="input-shell">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>
                        <input
                            id="login-email"
                            type="email"
                            name="email"
                            placeholder="you@example.com"
                            autocomplete="email"
                            required
                        >
                    </div>
                    <span class="field-error">Please enter your email address.</span>
                </div>

                <div class="field">
                    <label for="login-password">Password</label>
                    <div class="input-shell">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="10" width="16" height="11" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/></svg>
                        <input
                            id="login-password"
                            class="has-toggle"
                            type="password"
                            name="password"
                            placeholder="Enter your password"
                            autocomplete="current-password"
                            required
                        >
                        <button class="password-toggle" type="button" data-password-toggle aria-pressed="false" aria-label="Show password">
                            <svg class="eye-open" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/></svg>
                            <svg class="eye-off" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m3 3 18 18M10.6 10.7a2 2 0 0 0 2.7 2.7M9.9 5.2A10.5 10.5 0 0 1 12 5c6.5 0 10 7 10 7a17 17 0 0 1-2.1 3M6.1 6.1C3.6 7.8 2 12 2 12s3.5 7 10 7a10.4 10.4 0 0 0 4-.8"/></svg>
                        </button>
                    </div>
                    <span class="field-error">Please enter your password.</span>
                </div>

                <div class="checkbox-row">
                    <label class="checkbox">
                        <input type="checkbox" name="rememberMe" value="true">
                        <span>Keep me signed in</span>
                    </label>
                    <a href="#">Forgot password?</a>
                </div>

                <button class="btn btn-primary btn-block auth-submit" type="submit">
                    Sign in
                    <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
                </button>
            </form>

            <p class="auth-alt">Don&rsquo;t have an account? <a href="register.jsp">Create a patient account</a></p>

            <p class="auth-footnote">Protected by clinic-grade security. Your health data stays private.</p>
        </main>
    </div>
</div>

</body>
</html>

<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="Create your MediBook patient account.">
    <title>Create account — MediBook</title>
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
                <h2>Your clinic, one calm account.</h2>
                <p>Create a patient profile once and use it for every visit, invoice and confirmation.</p>

                <ul class="check-list">
                    <li>
                        <span class="check-list__icon" aria-hidden="true">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5L20 7"/></svg>
                        </span>
                        One profile for all your appointments
                    </li>
                    <li>
                        <span class="check-list__icon" aria-hidden="true">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5L20 7"/></svg>
                        </span>
                        Add insurance to see covered prices up front
                    </li>
                    <li>
                        <span class="check-list__icon" aria-hidden="true">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5L20 7"/></svg>
                        </span>
                        Loyalty rewards after every completed visit
                    </li>
                </ul>

                <div class="auth-quote">
                    <strong>“I booked, arrived, and paid exactly what the app showed.”</strong><br>
                    Omar S. &middot; patient since 2025
                </div>
            </div>
        </aside>

        <main class="auth-main">
            <div class="auth-main__top">
                <span>Already registered? <a href="login.jsp">Sign in</a></span>
            </div>

            <h1 class="auth-title">Create your account</h1>
            <p class="auth-sub">A few details and you are ready to book your first visit.</p>

            <div class="alert alert--error" data-flash role="status" aria-live="polite" hidden></div>

            <form class="form" action="register" method="POST" data-validate>
                <div class="field">
                    <label for="register-name">Full name</label>
                    <div class="input-shell">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/></svg>
                        <input
                            id="register-name"
                            type="text"
                            name="name"
                            placeholder="e.g. Nour Ahmed"
                            autocomplete="name"
                            minlength="3"
                            maxlength="100"
                            required
                        >
                    </div>
                    <span class="field-error">Please enter your full name.</span>
                </div>

                <div class="form-row">
                    <div class="field">
                        <label for="register-email">Email address</label>
                        <div class="input-shell">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>
                            <input
                                id="register-email"
                                type="email"
                                name="email"
                                placeholder="you@example.com"
                                autocomplete="email"
                                required
                            >
                        </div>
                        <span class="field-error">Please enter a valid email address.</span>
                    </div>

                    <div class="field">
                        <label for="register-phone">Phone number</label>
                        <div class="input-shell">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.4c.9.3 1.8.6 2.8.7a2 2 0 0 1 1.7 2Z"/></svg>
                            <input
                                id="register-phone"
                                type="tel"
                                name="phone"
                                placeholder="+20 100 000 0000"
                                autocomplete="tel"
                                pattern="[0-9+()\s-]{7,20}"
                                title="Use 7–20 digits, spaces or + ( ) -"
                                required
                            >
                        </div>
                        <span class="field-error">Please enter a valid phone number.</span>
                    </div>
                </div>

                <div class="field">
                    <label for="register-insurance">Insurance plan <span class="text-muted">(optional)</span></label>
                    <div class="input-shell">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 22s8-4.5 8-11V5l-8-3-8 3v6c0 6.5 8 11 8 11Z"/><path d="m9 12 2 2 4-4"/></svg>
                        <select id="register-insurance" name="insurancePlanCode">
                            <option value="">No insurance / self-pay</option>
                            <option value="BASIC">Basic Health — 50% coverage</option>
                            <option value="GOLD">Gold Care — 80% coverage</option>
                            <option value="STAFF">University Staff — 100% coverage</option>
                        </select>
                    </div>
                    <p class="field-hint">You can add or change your plan at any time.</p>
                </div>

                <div class="form-row">
                    <div class="field">
                        <label for="register-password">Password</label>
                        <div class="input-shell">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="10" width="16" height="11" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/></svg>
                            <input
                                id="register-password"
                                class="has-toggle"
                                type="password"
                                name="password"
                                placeholder="At least 8 characters"
                                autocomplete="new-password"
                                minlength="8"
                                data-original-password
                                required
                            >
                            <button class="password-toggle" type="button" data-password-toggle aria-pressed="false" aria-label="Show password">
                                <svg class="eye-open" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/></svg>
                                <svg class="eye-off" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m3 3 18 18M10.6 10.7a2 2 0 0 0 2.7 2.7M9.9 5.2A10.5 10.5 0 0 1 12 5c6.5 0 10 7 10 7a17 17 0 0 1-2.1 3M6.1 6.1C3.6 7.8 2 12 2 12s3.5 7 10 7a10.4 10.4 0 0 0 4-.8"/></svg>
                            </button>
                        </div>
                        <span class="field-error">Use at least 8 characters.</span>
                    </div>

                    <div class="field">
                        <label for="register-confirm">Confirm password</label>
                        <div class="input-shell">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="10" width="16" height="11" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/><path d="m9.5 15.5 1.5 1.5 3-3"/></svg>
                            <input
                                id="register-confirm"
                                type="password"
                                placeholder="Repeat your password"
                                autocomplete="new-password"
                                data-confirm-password
                                required
                            >
                        </div>
                        <span class="field-error">Passwords do not match.</span>
                    </div>
                </div>

                <div class="field">
                    <div class="checkbox-row">
                        <label class="checkbox">
                            <input type="checkbox" name="terms" value="accepted" required>
                            <span>I agree to the <a href="#">Terms of service</a> and <a href="#">Privacy policy</a>.</span>
                        </label>
                    </div>
                    <span class="field-error">Please accept the terms to continue.</span>
                </div>

                <button class="btn btn-primary btn-block auth-submit" type="submit">
                    Create account
                    <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
                </button>
            </form>

            <p class="auth-alt">Already have an account? <a href="login.jsp">Sign in instead</a></p>
        </main>
    </div>
</div>

</body>
</html>

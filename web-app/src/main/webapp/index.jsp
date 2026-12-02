<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="MediBook — book trusted doctors at a private clinic in minutes.">
    <title>MediBook — Book your doctor visit</title>
    <link rel="icon" href="assets/favicon.svg" type="image/svg+xml">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet">
    <link rel="stylesheet" href="css/style.css">
    <script src="js/app.js" defer></script>
</head>
<body>

<div class="topbar">
    <div class="container topbar__inner">
        <div class="topbar__group">
            <span class="topbar__item">
                <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.4c.9.3 1.8.6 2.8.7a2 2 0 0 1 1.7 2Z"/></svg>
                <a href="tel:+201001234567">+20 100 123 4567</a>
            </span>
            <span class="topbar__item">
                <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                Mon–Sat, 8:00 – 20:00
            </span>
        </div>
        <span class="topbar__item">
            <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg>
            24 Nile Medical Center, Cairo
        </span>
    </div>
</div>

<header class="site-header">
    <div class="container">
        <nav class="navbar" aria-label="Main navigation">
            <a class="brand" href="index.jsp" aria-label="MediBook home">
                <span class="brand__mark" aria-hidden="true">
                    <img class="brand__mark-img" src="assets/logo-mark.svg" alt="" width="42" height="42">
                </span>
                <span class="brand__name">Medi<span>Book</span><span class="brand__tag">Clinic appointments</span></span>
            </a>

            <ul class="nav-links" id="mobile-navigation" data-nav-links>
                <li><a class="is-active" href="index.jsp">Home</a></li>
                <li><a href="#doctors">Doctors</a></li>
                <li><a href="#specialties">Specialties</a></li>
                <li><a href="#how-it-works">How it works</a></li>
            </ul>

            <div class="nav-actions">
                <a class="btn btn-ghost btn-sm" href="login.jsp">Sign in</a>
                <a class="btn btn-primary btn-sm" href="register.jsp">Create account</a>
                <button class="nav-toggle" type="button" data-nav-toggle aria-expanded="false" aria-controls="mobile-navigation" aria-label="Toggle navigation">
                    <span></span><span></span><span></span>
                </button>
            </div>
        </nav>
    </div>
</header>

<main>
    <section class="hero">
        <div class="container hero__grid">
            <div class="hero__copy">
                <span class="eyebrow">
                    <span class="eyebrow__icon">
                        <svg class="icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>
                    </span>
                    Trusted clinic care, simplified
                </span>

                <h1>Book your doctor visit in <em>minutes</em>, not days.</h1>

                <p class="hero__lead">
                    Browse specialists, pick a time that fits your day, and get an instant
                    confirmation with the final price after loyalty and insurance discounts.
                </p>

                <div class="hero__actions">
                    <a class="btn btn-primary" href="slots.jsp">
                        Book an appointment
                        <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
                    </a>
                    <a class="btn btn-outline" href="#how-it-works">
                        How it works
                        <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="m10 8 5 4-5 4V8Z"/></svg>
                    </a>
                </div>

                <div class="hero__stats">
                    <div class="hero__stat">
                        <strong>25+</strong>
                        <span>Specialist doctors</span>
                    </div>
                    <div class="hero__stat">
                        <strong>4.9/5</strong>
                        <span>Patient rating</span>
                    </div>
                    <div class="hero__stat">
                        <strong>12k+</strong>
                        <span>Visits booked</span>
                    </div>
                </div>
            </div>

            <div class="hero__visual" aria-hidden="true">
                <div class="float-card float-card--top">
                    <span class="float-card__icon">
                        <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6 9 17l-5-5"/></svg>
                    </span>
                    <span>Booking confirmed<small>Instant email &amp; SMS</small></span>
                </div>

                <div class="visual-card">
                    <div class="visual-card__head">
                        <div>
                            <h3>Choose your visit</h3>
                            <p>December 2026</p>
                        </div>
                        <span class="badge"><span class="badge__dot"></span>Open</span>
                    </div>

                    <div class="visual-card__calendar">
                        <span class="cal-day cal-day--muted">30</span>
                        <span class="cal-day cal-day--muted">1</span>
                        <span class="cal-day cal-day--has">2</span>
                        <span class="cal-day cal-day--has">3</span>
                        <span class="cal-day">4</span>
                        <span class="cal-day">5</span>
                        <span class="cal-day">6</span>
                        <span class="cal-day">7</span>
                        <span class="cal-day">8</span>
                        <span class="cal-day">9</span>
                        <span class="cal-day">10</span>
                        <span class="cal-day">11</span>
                        <span class="cal-day">12</span>
                        <span class="cal-day">13</span>
                        <span class="cal-day cal-day--has">14</span>
                        <span class="cal-day cal-day--has">15</span>
                        <span class="cal-day">16</span>
                        <span class="cal-day">17</span>
                        <span class="cal-day">18</span>
                        <span class="cal-day">19</span>
                        <span class="cal-day">20</span>
                        <span class="cal-day">21</span>
                        <span class="cal-day cal-day--active">27</span>
                        <span class="cal-day">28</span>
                        <span class="cal-day">29</span>
                        <span class="cal-day">30</span>
                        <span class="cal-day">31</span>
                        <span class="cal-day cal-day--muted">1</span>
                    </div>

                    <div class="visual-appointment">
                        <span class="avatar">MK</span>
                        <div class="visual-appointment__body">
                            <strong>Dr. Mona Khaled</strong>
                            <span>Cardiology · Room A-101</span>
                        </div>
                        <span class="visual-appointment__time">10:30 AM</span>
                    </div>

                    <div class="visual-appointment">
                        <span class="avatar avatar--amber">HA</span>
                        <div class="visual-appointment__body">
                            <strong>Dr. Hany Fawzy</strong>
                            <span>ENT · Room A-102</span>
                        </div>
                        <span class="visual-appointment__time">11:00 AM</span>
                    </div>
                </div>

                <div class="float-card float-card--bottom">
                    <span class="float-card__icon">
                        <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4.5 8-11V5l-8-3-8 3v6c0 6.5 8 11 8 11Z"/><path d="m9 12 2 2 4-4"/></svg>
                    </span>
                    <span>Insurance applied<small>Save up to 80%</small></span>
                </div>
            </div>
        </div>
    </section>

    <section class="section section--tight" id="specialties">
        <div class="container">
            <div class="section-head section-head--center reveal">
                <span class="badge badge--muted">Our specialties</span>
                <h2 class="section-title">Care for every part of your health</h2>
                <p class="section-sub">Choose a specialty and we will match you with the right specialist.</p>
            </div>

            <div class="specialty-grid">
                <a class="specialty-card reveal" href="slots.jsp">
                    <span class="specialty-card__icon">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.6l-1-1a5.5 5.5 0 0 0-7.8 7.8l1 1L12 21l7.8-7.6 1-1a5.5 5.5 0 0 0 0-7.8Z"/></svg>
                    </span>
                    <strong>Cardiology</strong>
                    <small>Heart &amp; circulation</small>
                </a>
                <a class="specialty-card reveal" href="slots.jsp">
                    <span class="specialty-card__icon">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M6 9a6 6 0 1 1 12 0c0 3-2 4-3.5 5.5S13 17 13 19a2 2 0 0 1-4 0"/><path d="M9 9a3 3 0 0 1 6 0c0 1.5-1 2-1.5 3"/></svg>
                    </span>
                    <strong>ENT</strong>
                    <small>Ear, nose &amp; throat</small>
                </a>
                <a class="specialty-card reveal" href="slots.jsp">
                    <span class="specialty-card__icon">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m12 3 1.9 4.8L19 9.7l-5.1 1.9L12 16.5l-1.9-4.9L5 9.7l5.1-1.9L12 3Z"/><path d="m19 15 .9 2.1L22 18l-2.1.9L19 21l-.9-2.1L16 18l2.1-.9L19 15Z"/></svg>
                    </span>
                    <strong>Dermatology</strong>
                    <small>Skin, hair &amp; nails</small>
                </a>
                <a class="specialty-card reveal" href="slots.jsp">
                    <span class="specialty-card__icon">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M9 10h.01M15 10h.01M8.5 14.5a4.5 4.5 0 0 0 7 0M12 3c1.5 1.5 1.5 3 0 4.5"/></svg>
                    </span>
                    <strong>Pediatrics</strong>
                    <small>Child healthcare</small>
                </a>
                <a class="specialty-card reveal" href="slots.jsp">
                    <span class="specialty-card__icon">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 5.5c-2-1.8-6-1.3-6 2.5 0 3 2 4.5 2.5 7.5.3 1.7 1 3.5 1.7 3.5.8 0 .8-2 1.3-3.5.3-1 .7-1.5 1.5-1.5s1.2.5 1.5 1.5c.5 1.5.5 3.5 1.3 3.5.7 0 1.4-1.8 1.7-3.5.5-3 2.5-4.5 2.5-7.5 0-3.8-4-4.3-6-2.5Z"/></svg>
                    </span>
                    <strong>Dentistry</strong>
                    <small>Teeth &amp; oral care</small>
                </a>
                <a class="specialty-card reveal" href="slots.jsp">
                    <span class="specialty-card__icon">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 3v5a4 4 0 0 0 8 0V3M14 3h-4M6 3H4M8 13v1a5 5 0 0 0 10 0v-1"/><circle cx="18" cy="11" r="2"/></svg>
                    </span>
                    <strong>General</strong>
                    <small>Primary care</small>
                </a>
            </div>
        </div>
    </section>

    <section class="section" id="doctors">
        <div class="container">
            <div class="section-head reveal">
                <span class="badge badge--muted">Meet the team</span>
                <h2 class="section-title">Experienced doctors, ready to see you</h2>
                <p class="section-sub">Every specialist is verified, insured and rated by real patients.</p>
            </div>

            <div class="doctor-grid">
                <article class="doctor-card reveal">
                    <div class="doctor-card__body">
                        <div class="doctor-card__top">
                            <span class="avatar avatar--lg">MK</span>
                            <div>
                                <h3>Dr. Mona Khaled</h3>
                                <span class="doctor-card__specialty">
                                    <svg class="icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.6l-1-1a5.5 5.5 0 0 0-7.8 7.8l1 1L12 21l7.8-7.6 1-1a5.5 5.5 0 0 0 0-7.8Z"/></svg>
                                    Cardiology
                                </span>
                            </div>
                            <span class="doctor-card__rating">
                                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="m12 2 3.1 6.3 6.9 1-5 4.9 1.2 6.8L12 17.8 5.8 21l1.2-6.8-5-4.9 6.9-1L12 2Z"/></svg>
                                4.9
                            </span>
                        </div>

                        <span class="doctor-card__availability"><span class="badge__dot"></span>Available this week</span>

                        <div class="doctor-card__meta">
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg>
                                Room A-101
                            </span>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                                Mon, Wed, Sat
                            </span>
                        </div>
                    </div>

                    <div class="doctor-card__footer">
                        <div class="doctor-card__fee">
                            Consultation fee
                            <strong>EGP 600 <small>/ visit</small></strong>
                        </div>
                        <a class="btn btn-outline btn-sm" href="slots.jsp">Book now</a>
                    </div>
                </article>

                <article class="doctor-card reveal">
                    <div class="doctor-card__body">
                        <div class="doctor-card__top">
                            <span class="avatar avatar--lg avatar--amber">HF</span>
                            <div>
                                <h3>Dr. Hany Fawzy</h3>
                                <span class="doctor-card__specialty">
                                    <svg class="icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M6 9a6 6 0 1 1 12 0c0 3-2 4-3.5 5.5S13 17 13 19a2 2 0 0 1-4 0"/><path d="M9 9a3 3 0 0 1 6 0c0 1.5-1 2-1.5 3"/></svg>
                                    ENT
                                </span>
                            </div>
                            <span class="doctor-card__rating">
                                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="m12 2 3.1 6.3 6.9 1-5 4.9 1.2 6.8L12 17.8 5.8 21l1.2-6.8-5-4.9 6.9-1L12 2Z"/></svg>
                                4.8
                            </span>
                        </div>

                        <span class="doctor-card__availability"><span class="badge__dot"></span>Available this week</span>

                        <div class="doctor-card__meta">
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg>
                                Room A-102
                            </span>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                                Sun, Tue, Thu
                            </span>
                        </div>
                    </div>

                    <div class="doctor-card__footer">
                        <div class="doctor-card__fee">
                            Consultation fee
                            <strong>EGP 350 <small>/ visit</small></strong>
                        </div>
                        <a class="btn btn-outline btn-sm" href="slots.jsp">Book now</a>
                    </div>
                </article>

                <article class="doctor-card reveal">
                    <div class="doctor-card__body">
                        <div class="doctor-card__top">
                            <span class="avatar avatar--lg avatar--blue">SA</span>
                            <div>
                                <h3>Dr. Salma Adel</h3>
                                <span class="doctor-card__specialty">
                                    <svg class="icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m12 3 1.9 4.8L19 9.7l-5.1 1.9L12 16.5l-1.9-4.9L5 9.7l5.1-1.9L12 3Z"/><path d="m19 15 .9 2.1L22 18l-2.1.9L19 21l-.9-2.1L16 18l2.1-.9L19 15Z"/></svg>
                                    Dermatology
                                </span>
                            </div>
                            <span class="doctor-card__rating">
                                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="m12 2 3.1 6.3 6.9 1-5 4.9 1.2 6.8L12 17.8 5.8 21l1.2-6.8-5-4.9 6.9-1L12 2Z"/></svg>
                                4.9
                            </span>
                        </div>

                        <span class="doctor-card__availability"><span class="badge__dot"></span>Available this week</span>

                        <div class="doctor-card__meta">
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg>
                                Room B-201
                            </span>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                                Mon, Tue, Fri
                            </span>
                        </div>
                    </div>

                    <div class="doctor-card__footer">
                        <div class="doctor-card__fee">
                            Consultation fee
                            <strong>EGP 400 <small>/ visit</small></strong>
                        </div>
                        <a class="btn btn-outline btn-sm" href="slots.jsp">Book now</a>
                    </div>
                </article>
            </div>
        </div>
    </section>

    <section class="section section--soft" id="how-it-works">
        <div class="container">
            <div class="section-head section-head--center reveal">
                <span class="badge badge--muted">Simple by design</span>
                <h2 class="section-title">Three steps to your appointment</h2>
                <p class="section-sub">No phone queues, no paperwork — just the care you need.</p>
            </div>

            <div class="steps">
                <article class="step reveal">
                    <span class="step__num">01</span>
                    <h3>Find your specialist</h3>
                    <p>Search by specialty or doctor and compare consultation fees, rooms and availability.</p>
                </article>
                <article class="step reveal">
                    <span class="step__num">02</span>
                    <h3>Pick a time slot</h3>
                    <p>Choose an open slot that fits your day. Booked times are clearly marked so there are no surprises.</p>
                </article>
                <article class="step reveal">
                    <span class="step__num">03</span>
                    <h3>Confirm &amp; arrive</h3>
                    <p>Get an instant confirmation by email or SMS, with the final price after all discounts.</p>
                </article>
            </div>
        </div>
    </section>

    <section class="section section--tight">
        <div class="container">
            <div class="cta-band reveal">
                <div class="cta-band__grid">
                    <div>
                        <h2>Ready when you are.</h2>
                        <p>Create your patient account and book your first visit in under two minutes.</p>
                    </div>
                    <div class="cta-band__actions">
                        <a class="btn btn-light" href="register.jsp">Create patient account</a>
                        <a class="btn btn-outline btn-outline-light" href="login.jsp">Sign in</a>
                    </div>
                </div>
            </div>
        </div>
    </section>
</main>

<footer class="site-footer">
    <div class="container">
        <div class="footer-grid">
            <div>
                <a class="brand" href="index.jsp">
                    <span class="brand__mark" aria-hidden="true">
                        <img class="brand__mark-img" src="assets/logo-mark.svg" alt="" width="42" height="42">
                    </span>
                    <span class="brand__name">Medi<span>Book</span><span class="brand__tag">Clinic appointments</span></span>
                </a>
                <p>Booking and billing for a private clinic, made calm and clear for patients and staff.</p>
            </div>

            <div class="footer-col">
                <h4>Explore</h4>
                <ul>
                    <li><a href="index.jsp">Home</a></li>
                    <li><a href="#doctors">Our doctors</a></li>
                    <li><a href="#specialties">Specialties</a></li>
                    <li><a href="slots.jsp">Book a visit</a></li>
                </ul>
            </div>

            <div class="footer-col">
                <h4>Patients</h4>
                <ul>
                    <li><a href="login.jsp">Sign in</a></li>
                    <li><a href="register.jsp">Create account</a></li>
                    <li><a href="slots.jsp">Available slots</a></li>
                    <li><a href="#">Insurance plans</a></li>
                </ul>
            </div>

            <div class="footer-col">
                <h4>Contact</h4>
                <ul class="footer-contact">
                    <li>
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg>
                        24 Nile Medical Center, Cairo
                    </li>
                    <li>
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.4c.9.3 1.8.6 2.8.7a2 2 0 0 1 1.7 2Z"/></svg>
                        <a href="tel:+201001234567">+20 100 123 4567</a>
                    </li>
                    <li>
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>
                        <a href="mailto:hello@medibook.clinic">hello@medibook.clinic</a>
                    </li>
                </ul>
            </div>
        </div>

        <div class="footer-bottom">
            <span>&copy; <span data-year>2026</span> MediBook Clinic. All rights reserved.</span>
            <span>Privacy policy &middot; Terms of service</span>
        </div>
    </div>
</footer>

</body>
</html>

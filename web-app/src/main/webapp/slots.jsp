<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="Find an available doctor and book your clinic appointment.">
    <title>Book an appointment — MediBook</title>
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
                Need help? Mon–Sat, 8:00 – 20:00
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
                <li><a href="index.jsp">Home</a></li>
                <li><a class="is-active" href="slots.jsp">Book a visit</a></li>
                <li><a href="index.jsp#doctors">Doctors</a></li>
                <li><a href="index.jsp#specialties">Specialties</a></li>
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
    <section class="page-head">
        <div class="container">
            <nav class="breadcrumbs" aria-label="Breadcrumb">
                <a href="index.jsp">Home</a>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 18 6-6-6-6"/></svg>
                <span>Book an appointment</span>
            </nav>

            <h1>Find a time that works for you.</h1>
            <p>Pick a doctor, then choose an open slot. Available times are updated live and every booking is confirmed instantly.</p>
        </div>
    </section>

    <section class="booking-section">
        <div class="container booking-layout">
            <aside class="filter-card" aria-label="Filter doctors">
                <div class="filter-card__head">
                    <h2>Choose a doctor</h2>
                    <span><strong data-doctor-count>5</strong> available</span>
                </div>

                <div class="search-box">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.2-3.2"/></svg>
                    <label class="sr-only" for="doctor-search">Search doctors</label>
                    <input id="doctor-search" type="search" placeholder="Search by name or specialty" data-doctor-search autocomplete="off">
                </div>

                <div class="filter-chips" role="group" aria-label="Filter by specialty">
                    <button class="filter-chip is-active" type="button" data-doctor-filter="all" aria-pressed="true">All</button>
                    <button class="filter-chip" type="button" data-doctor-filter="Cardiology" aria-pressed="false">Cardiology</button>
                    <button class="filter-chip" type="button" data-doctor-filter="ENT" aria-pressed="false">ENT</button>
                    <button class="filter-chip" type="button" data-doctor-filter="Dermatology" aria-pressed="false">Dermatology</button>
                    <button class="filter-chip" type="button" data-doctor-filter="Pediatrics" aria-pressed="false">Pediatrics</button>
                    <button class="filter-chip" type="button" data-doctor-filter="Dentistry" aria-pressed="false">Dentistry</button>
                </div>

                <div class="doctor-list">
                    <button class="doctor-option is-active" type="button"
                            data-doctor-option
                            data-doctor-id="1"
                            data-name="Dr. Mona Khaled"
                            data-specialty="Cardiology"
                            data-fee="600"
                            data-room="A-101"
                            data-initials="MK"
                            data-availability="Available today"
                            aria-pressed="true">
                        <span class="avatar">MK</span>
                        <span class="doctor-option__body">
                            <strong>Dr. Mona Khaled</strong>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.6l-1-1a5.5 5.5 0 0 0-7.8 7.8l1 1L12 21l7.8-7.6 1-1a5.5 5.5 0 0 0 0-7.8Z"/></svg>
                                Cardiology · A-101
                            </span>
                        </span>
                        <span class="doctor-option__fee">EGP 600</span>
                    </button>

                    <button class="doctor-option" type="button"
                            data-doctor-option
                            data-doctor-id="2"
                            data-name="Dr. Hany Fawzy"
                            data-specialty="ENT"
                            data-fee="350"
                            data-room="A-102"
                            data-initials="HF"
                            data-availability="Available today"
                            aria-pressed="false">
                        <span class="avatar avatar--amber">HF</span>
                        <span class="doctor-option__body">
                            <strong>Dr. Hany Fawzy</strong>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M6 9a6 6 0 1 1 12 0c0 3-2 4-3.5 5.5S13 17 13 19a2 2 0 0 1-4 0"/><path d="M9 9a3 3 0 0 1 6 0c0 1.5-1 2-1.5 3"/></svg>
                                ENT · A-102
                            </span>
                        </span>
                        <span class="doctor-option__fee">EGP 350</span>
                    </button>

                    <button class="doctor-option" type="button"
                            data-doctor-option
                            data-doctor-id="3"
                            data-name="Dr. Salma Adel"
                            data-specialty="Dermatology"
                            data-fee="400"
                            data-room="B-201"
                            data-initials="SA"
                            data-availability="Available tomorrow"
                            aria-pressed="false">
                        <span class="avatar avatar--blue">SA</span>
                        <span class="doctor-option__body">
                            <strong>Dr. Salma Adel</strong>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m12 3 1.9 4.8L19 9.7l-5.1 1.9L12 16.5l-1.9-4.9L5 9.7l5.1-1.9L12 3Z"/><path d="m19 15 .9 2.1L22 18l-2.1.9L19 21l-.9-2.1L16 18l2.1-.9L19 15Z"/></svg>
                                Dermatology · B-201
                            </span>
                        </span>
                        <span class="doctor-option__fee">EGP 400</span>
                    </button>

                    <button class="doctor-option" type="button"
                            data-doctor-option
                            data-doctor-id="4"
                            data-name="Dr. Omar Nabil"
                            data-specialty="Pediatrics"
                            data-fee="300"
                            data-room="B-202"
                            data-initials="ON"
                            data-availability="Available this week"
                            aria-pressed="false">
                        <span class="avatar">ON</span>
                        <span class="doctor-option__body">
                            <strong>Dr. Omar Nabil</strong>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M9 10h.01M15 10h.01M8.5 14.5a4.5 4.5 0 0 0 7 0M12 3c1.5 1.5 1.5 3 0 4.5"/></svg>
                                Pediatrics · B-202
                            </span>
                        </span>
                        <span class="doctor-option__fee">EGP 300</span>
                    </button>

                    <button class="doctor-option" type="button"
                            data-doctor-option
                            data-doctor-id="5"
                            data-name="Dr. Laila Samir"
                            data-specialty="Dentistry"
                            data-fee="250"
                            data-room="C-301"
                            data-initials="LS"
                            data-availability="Available this week"
                            aria-pressed="false">
                        <span class="avatar avatar--amber">LS</span>
                        <span class="doctor-option__body">
                            <strong>Dr. Laila Samir</strong>
                            <span>
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 5.5c-2-1.8-6-1.3-6 2.5 0 3 2 4.5 2.5 7.5.3 1.7 1 3.5 1.7 3.5.8 0 .8-2 1.3-3.5.3-1 .7-1.5 1.5-1.5s1.2.5 1.5 1.5c.5 1.5.5 3.5 1.3 3.5.7 0 1.4-1.8 1.7-3.5.5-3 2.5-4.5 2.5-7.5 0-3.8-4-4.3-6-2.5Z"/></svg>
                                Dentistry · C-301
                            </span>
                        </span>
                        <span class="doctor-option__fee">EGP 250</span>
                    </button>
                </div>

                <div class="empty-state" data-doctor-empty hidden>
                    No doctors match your search. Try another specialty or name.
                </div>
            </aside>

            <div class="schedule-stack">
                <section class="panel" aria-labelledby="schedule-title">
                    <div class="panel__head">
                        <span class="avatar" data-schedule-avatar>MK</span>
                        <div>
                            <h2 id="schedule-title" data-schedule-name>Dr. Mona Khaled</h2>
                            <p>
                                <span data-schedule-specialty>Cardiology</span>
                                <span class="dot"></span>
                                <span data-schedule-room>Room A-101</span>
                                <span class="dot"></span>
                                <span>30 min visit</span>
                            </p>
                        </div>
                        <span class="badge"><span class="badge__dot"></span><span data-schedule-active>Available today</span></span>
                    </div>

                    <div class="panel__body">
                        <div class="panel__label">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 11h18"/></svg>
                            Select a date
                        </div>

                        <div class="date-tabs" role="tablist" aria-label="Available dates">
                            <button class="date-tab is-active" type="button" role="tab" aria-selected="true" data-date-tab="2026-12-27">
                                <small>Sun</small>
                                <strong>27 Dec</strong>
                            </button>
                            <button class="date-tab" type="button" role="tab" aria-selected="false" data-date-tab="2026-12-28">
                                <small>Mon</small>
                                <strong>28 Dec</strong>
                            </button>
                        </div>

                        <div class="panel__label">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                            Available times
                        </div>

                        <div class="slot-group" data-slot-group="2026-12-27">
                            <div class="slot-grid">
                                <button class="slot" type="button" data-slot data-slot-id="1"
                                        data-time="10:00 AM" data-end="10:30 AM"
                                        data-date-label="Sunday, 27 December 2026"
                                        aria-pressed="false">
                                    10:00 AM
                                    <small>30 min</small>
                                </button>
                                <button class="slot" type="button" data-slot data-slot-id="2"
                                        data-time="10:30 AM" data-end="11:00 AM"
                                        data-date-label="Sunday, 27 December 2026"
                                        aria-pressed="false">
                                    10:30 AM
                                    <small>30 min</small>
                                </button>
                                <button class="slot" type="button" data-slot data-slot-id="3"
                                        data-time="12:00 PM" data-end="12:30 PM"
                                        data-date-label="Sunday, 27 December 2026"
                                        aria-pressed="false">
                                    12:00 PM
                                    <small>30 min</small>
                                </button>
                                <button class="slot" type="button" disabled
                                        data-slot data-slot-id="4" title="This slot is already booked">
                                    12:30 PM
                                    <small>Booked</small>
                                </button>
                            </div>
                        </div>

                        <div class="slot-group" data-slot-group="2026-12-28" hidden>
                            <div class="slot-grid">
                                <button class="slot" type="button" data-slot data-slot-id="5"
                                        data-time="11:00 AM" data-end="11:30 AM"
                                        data-date-label="Monday, 28 December 2026"
                                        aria-pressed="false">
                                    11:00 AM
                                    <small>30 min</small>
                                </button>
                                <button class="slot" type="button" data-slot data-slot-id="6"
                                        data-time="11:30 AM" data-end="12:00 PM"
                                        data-date-label="Monday, 28 December 2026"
                                        aria-pressed="false">
                                    11:30 AM
                                    <small>30 min</small>
                                </button>
                                <button class="slot" type="button" disabled
                                        data-slot data-slot-id="7" title="This slot is already booked">
                                    01:00 PM
                                    <small>Booked</small>
                                </button>
                                <button class="slot" type="button" data-slot data-slot-id="8"
                                        data-time="01:30 PM" data-end="02:00 PM"
                                        data-date-label="Monday, 28 December 2026"
                                        aria-pressed="false">
                                    01:30 PM
                                    <small>30 min</small>
                                </button>
                            </div>
                        </div>

                        <div class="slot-legend">
                            <span><span class="legend-dot"></span>Available</span>
                            <span><span class="legend-dot legend-dot--selected"></span>Selected</span>
                            <span><span class="legend-dot legend-dot--booked"></span>Already booked</span>
                        </div>
                    </div>
                </section>

                <section class="booking-summary" aria-labelledby="summary-title">
                    <h2 id="summary-title">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 11l3 3 8-8"/><path d="M20 12v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h9"/></svg>
                        Booking summary
                    </h2>
                    <p>Review your visit before confirming.</p>

                    <div class="summary-empty" data-summary-empty>
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                        <span>Select an available time slot to see your booking details here.</span>
                    </div>

                    <div data-summary hidden>
                        <div class="summary-details">
                            <div class="summary-row">
                                <span>Doctor</span>
                                <strong data-summary-doctor>Dr. Mona Khaled</strong>
                            </div>
                            <div class="summary-row">
                                <span>Date</span>
                                <strong data-summary-date>&mdash;</strong>
                            </div>
                            <div class="summary-row">
                                <span>Time</span>
                                <strong data-summary-time>&mdash;</strong>
                            </div>
                            <div class="summary-row">
                                <span>Consultation fee</span>
                                <strong data-summary-fee>EGP 600</strong>
                            </div>
                            <div class="summary-row summary-row--total">
                                <span>Due after discounts</span>
                                <strong>Calculated at confirmation</strong>
                            </div>
                        </div>

                        <form class="summary-form" action="appointment" method="POST" data-booking-form>
                            <input type="hidden" name="slotId" value="" data-booking-slot>
                            <input type="hidden" name="doctorId" value="1" data-booking-doctor>

                            <div class="field">
                                <label for="visit-reason">Reason for visit <span class="text-muted">(optional)</span></label>
                                <textarea id="visit-reason" name="reason" maxlength="255" placeholder="Briefly describe your symptoms or reason for the visit"></textarea>
                            </div>

                            <button class="btn btn-primary btn-block" type="submit" data-booking-submit disabled>
                                Confirm booking
                                <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
                            </button>

                            <p class="summary-note">
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 22s8-4.5 8-11V5l-8-3-8 3v6c0 6.5 8 11 8 11Z"/><path d="M12 8v4M12 16h.01"/></svg>
                                The final price after loyalty and insurance discounts is shown on your confirmation. Free cancellation up to 24 hours before the visit.
                            </p>
                        </form>
                    </div>
                </section>
            </div>
        </div>
    </section>
</main>

<footer class="site-footer site-footer--compact">
    <div class="container">
        <div class="footer-bottom">
            <span>&copy; <span data-year>2026</span> MediBook Clinic. All rights reserved.</span>
            <span><a href="index.jsp">Back to home</a> &middot; <a href="login.jsp">Sign in</a></span>
        </div>
    </div>
</footer>

</body>
</html>

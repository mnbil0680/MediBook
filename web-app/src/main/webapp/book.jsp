<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<fmt:setLocale value="en_US" />
<%
    if (session == null || session.getAttribute("patient_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    if (request.getAttribute("quote") == null) {
        response.sendRedirect(request.getContextPath()
                + "/quote?doctorId=" + (request.getParameter("doctorId") == null ? "" : request.getParameter("doctorId"))
                + "&slotId=" + (request.getParameter("slotId") == null ? "" : request.getParameter("slotId")));
        return;
    }
    request.setAttribute("activeNav", "slots");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="Review your price breakdown and confirm your clinic appointment.">
    <title>Confirm booking — <c:out value="${clinicName}" /></title>
    <link rel="icon" href="assets/favicon.svg" type="image/svg+xml">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet">
    <link rel="stylesheet" href="css/style.css">
    <script src="js/app.js" defer></script>
</head>
<body>

<%@ include file="/WEB-INF/fragments/navbar.jspf" %>

<main>
    <section class="page-head">
        <div class="container">
            <nav class="breadcrumbs" aria-label="Breadcrumb">
                <a href="slots">Available slots</a>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 18 6-6-6-6"/></svg>
                <span>Confirm booking</span>
            </nav>
            <h1>Review the price, then confirm.</h1>
            <p>The Billing Service calculated this quote from your insurance plan and completed visits. The 44.00 EGP booking fee is added last and is never covered by insurance.</p>
        </div>
    </section>

    <section class="booking-section">
        <div class="container">
            <c:if test="${not empty errorMessage}">
                <div class="alert alert--error" role="alert">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 9v4m0 4h.01M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z"/></svg>
                    <span><c:out value="${errorMessage}" /></span>
                </div>
            </c:if>
        </div>

        <div class="container booking-layout">
            <section class="panel" aria-labelledby="appointment-title">
                <div class="panel__head">
                    <span class="avatar"><c:out value="${doctor.initials}" /></span>
                    <div>
                        <h2 id="appointment-title"><c:out value="${doctor.name}" /></h2>
                        <p>
                            <span><c:out value="${doctor.specialty}" /></span>
                            <span class="dot"></span>
                            <span>Room <c:out value="${doctor.room}" /></span>
                        </p>
                    </div>
                    <span class="badge"><span class="badge__dot"></span>Awaiting confirmation</span>
                </div>

                <div class="panel__body">
                    <div class="panel__label">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 11h18"/></svg>
                        Appointment details
                    </div>

                    <div class="summary-details">
                        <div class="summary-row">
                            <span>Date</span>
                            <strong><c:out value="${slot.slotDate}" /></strong>
                        </div>
                        <div class="summary-row">
                            <span>Start time</span>
                            <strong><c:out value="${slot.startTime}" /></strong>
                        </div>
                        <div class="summary-row">
                            <span>Consultation fee</span>
                            <strong><fmt:formatNumber value="${quote.consultationFee}" minFractionDigits="2" maxFractionDigits="2" /> EGP</strong>
                        </div>
                        <div class="summary-row">
                            <span>Loyalty discount</span>
                            <strong class="money-credit">- <fmt:formatNumber value="${quote.loyaltyDiscount}" minFractionDigits="2" maxFractionDigits="2" /> EGP</strong>
                        </div>
                        <div class="summary-row">
                            <span>Insurance covered</span>
                            <strong class="money-credit">- <fmt:formatNumber value="${quote.insuranceCovered}" minFractionDigits="2" maxFractionDigits="2" /> EGP</strong>
                        </div>
                        <div class="summary-row">
                            <span>Booking fee (never insured)</span>
                            <strong><fmt:formatNumber value="${quote.bookingFee}" minFractionDigits="2" maxFractionDigits="2" /> EGP</strong>
                        </div>
                        <div class="summary-row summary-row--total">
                            <span>Total to pay</span>
                            <strong><fmt:formatNumber value="${quote.total}" minFractionDigits="2" maxFractionDigits="2" /> EGP</strong>
                        </div>
                    </div>

                    <p class="summary-note">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/></svg>
                        The final invoice is issued by the Billing Service when the appointment is created.
                    </p>
                </div>
            </section>

            <section class="booking-summary" aria-labelledby="reason-title">
                <h2 id="reason-title">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 11l3 3 8-8"/><path d="M20 12v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h9"/></svg>
                    Confirm your appointment
                </h2>
                <p>Tell the clinic why you are visiting. This reason is stored with the appointment.</p>

                <form class="summary-form" action="book" method="POST" data-validate>
                    <input type="hidden" name="doctorId" value="${doctor.doctorId}">
                    <input type="hidden" name="slotId" value="${slot.slotId}">

                    <div class="field">
                        <label for="booking-reason">Reason for visit</label>
                        <textarea
                            id="booking-reason"
                            name="reason"
                            placeholder="e.g. Persistent chest pain for three days"
                            maxlength="255"
                            required
                        ><c:out value="${reason}" /></textarea>
                        <span class="field-error">Please tell us the reason for your visit.</span>
                    </div>

                    <button class="btn btn-primary btn-block" type="submit">
                        Confirm booking
                        <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
                    </button>
                    <a class="btn btn-ghost btn-block" href="slots?doctorId=${doctor.doctorId}">Choose another time</a>
                </form>
            </section>
        </div>
    </section>
</main>

<footer class="site-footer site-footer--compact">
    <div class="container">
        <div class="footer-bottom">
            <span>&copy; <span data-year>2026</span> <c:out value="${clinicName}" /> Clinic. All rights reserved.</span>
            <span><a href="doctors">Doctors</a> &middot; <a href="my-appointments">My visits</a></span>
        </div>
    </div>
</footer>

</body>
</html>

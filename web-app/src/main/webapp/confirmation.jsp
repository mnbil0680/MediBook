<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<fmt:setLocale value="en_US" />
<%
    if (session == null || session.getAttribute("patient_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    if (request.getAttribute("appointment") == null) {
        response.sendRedirect(request.getContextPath() + "/my-appointments");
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
    <meta name="description" content="Your MediBook appointment is confirmed.">
    <title>Booking confirmed — <c:out value="${clinicName}" /></title>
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
                <span>Confirmation</span>
            </nav>
            <span class="eyebrow">
                <span class="eyebrow__icon">
                    <svg class="icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m5 12 5 5L20 7"/></svg>
                </span>
                Appointment confirmed
            </span>
            <h1>You are booked, <c:out value="${sessionScope.patient_name}" />.</h1>
            <p>Keep your appointment number handy. The clinic has sent the confirmation through the Notification Service.</p>
        </div>
    </section>

    <section class="booking-section">
        <div class="container booking-layout">
            <section class="panel" aria-labelledby="confirmation-title">
                <div class="panel__head">
                    <span class="avatar"><c:out value="${appointment.doctor.initials}" /></span>
                    <div>
                        <h2 id="confirmation-title"><c:out value="${appointment.doctor.name}" /></h2>
                        <p>
                            <span><c:out value="${appointment.doctor.specialty}" /></span>
                            <span class="dot"></span>
                            <span>Room <c:out value="${appointment.doctor.room}" /></span>
                        </p>
                    </div>
                    <span class="badge"><span class="badge__dot"></span><c:out value="${appointment.status}" /></span>
                </div>

                <div class="panel__body">
                    <div class="confirmation-number">
                        <span>Appointment number</span>
                        <strong>#<c:out value="${appointment.appointmentId}" /></strong>
                    </div>

                    <div class="summary-details">
                        <div class="summary-row">
                            <span>Room</span>
                            <strong><c:out value="${appointment.doctor.room}" /></strong>
                        </div>
                        <div class="summary-row">
                            <span>Date</span>
                            <strong><c:out value="${appointment.slot.slotDate}" /></strong>
                        </div>
                        <div class="summary-row">
                            <span>Start time</span>
                            <strong><c:out value="${appointment.slot.startTime}" /></strong>
                        </div>
                        <div class="summary-row">
                            <span>Reason</span>
                            <strong><c:out value="${appointment.reason}" /></strong>
                        </div>
                        <div class="summary-row summary-row--total">
                            <span>Total to pay</span>
                            <strong><fmt:formatNumber value="${appointment.invoice.total}" minFractionDigits="2" maxFractionDigits="2" /> EGP</strong>
                        </div>
                    </div>

                    <p class="summary-note">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/></svg>
                        Payment is collected at the clinic. The invoice is stored against appointment #<c:out value="${appointment.appointmentId}" />.
                    </p>
                </div>
            </section>

            <section class="booking-summary" aria-labelledby="next-title">
                <h2 id="next-title">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 11l3 3 8-8"/><path d="M20 12v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h9"/></svg>
                    Notification status
                </h2>

                <div class="summary-details">
                    <div class="summary-row">
                        <span>Delivery</span>
                        <strong>
                            <c:choose>
                                <c:when test="${appointment.notification == 'SENT'}">
                                    <span class="badge"><span class="badge__dot"></span>EMAIL + SMS sent</span>
                                </c:when>
                                <c:otherwise>
                                    <span class="badge badge--muted">Recorded, delivery pending</span>
                                </c:otherwise>
                            </c:choose>
                        </strong>
                    </div>
                    <div class="summary-row">
                        <span>Price breakdown</span>
                        <strong>Saved as an invoice</strong>
                    </div>
                </div>

                <div class="summary-form">
                    <a class="btn btn-primary btn-block" href="my-appointments">View my appointments</a>
                    <a class="btn btn-outline btn-block" href="slots?doctorId=${appointment.doctorId}">Book another slot</a>
                </div>

                <p class="summary-note">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 22s8-4.5 8-11V5l-8-3-8 3v6c0 6.5 8 11 8 11Z"/><path d="m9 12 2 2 4-4"/></svg>
                    Cancelling before the visit releases the slot for another patient.
                </p>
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

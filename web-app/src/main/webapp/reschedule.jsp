<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%
    if (session == null || session.getAttribute("patient_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    if (request.getAttribute("appointment") == null) {
        response.sendRedirect(request.getContextPath() + "/my-appointments");
        return;
    }
    request.setAttribute("activeNav", "visits");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="Reschedule a confirmed MediBook appointment.">
    <title>Reschedule appointment — <c:out value="${clinicName}" /></title>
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
                <a href="my-appointments">My appointments</a>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 18 6-6-6-6"/></svg>
                <span>Reschedule</span>
            </nav>
            <h1>Choose a new time.</h1>
            <p>The doctor and price stay the same. The old slot is released and the invoice does not change.</p>
        </div>
    </section>

    <section class="booking-section">
        <div class="container booking-layout">
            <section class="panel" aria-labelledby="current-title">
                <div class="panel__head">
                    <span class="avatar"><c:out value="${doctor.initials}" /></span>
                    <div>
                        <h2 id="current-title"><c:out value="${doctor.name}" /></h2>
                        <p>
                            <span><c:out value="${doctor.specialty}" /></span>
                            <span class="dot"></span>
                            <span>Room <c:out value="${doctor.room}" /></span>
                        </p>
                    </div>
                    <span class="badge"><span class="badge__dot"></span>Confirmed</span>
                </div>

                <div class="panel__body">
                    <div class="confirmation-number">
                        <span>Appointment number</span>
                        <strong>#<c:out value="${appointment.appointmentId}" /></strong>
                    </div>

                    <div class="summary-details">
                        <div class="summary-row">
                            <span>Current date</span>
                            <strong><c:out value="${appointment.slotDate}" /></strong>
                        </div>
                        <div class="summary-row">
                            <span>Current time</span>
                            <strong><c:out value="${appointment.startTime}" /></strong>
                        </div>
                        <div class="summary-row">
                            <span>Reason</span>
                            <strong><c:out value="${appointment.reason}" /></strong>
                        </div>
                    </div>

                    <p class="summary-note">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/></svg>
                        The invoice keeps its original total because the doctor and consultation fee are unchanged.
                    </p>
                </div>
            </section>

            <section class="booking-summary" aria-labelledby="new-time-title">
                <h2 id="new-time-title">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                    Available times
                </h2>

                <c:choose>
                    <c:when test="${empty slotsByDate}">
                        <div class="empty-state">
                            <p>No other slots are open for this doctor right now.</p>
                            <a class="btn btn-outline btn-block" href="my-appointments">Back to my appointments</a>
                        </div>
                    </c:when>
                    <c:otherwise>
                        <form class="reschedule-form" action="reschedule" method="POST">
                            <input type="hidden" name="appointmentId" value="${appointment.appointmentId}">

                            <c:forEach var="entry" items="${slotsByDate}">
                                <div class="reschedule-date">
                                    <h3><c:out value="${entry.key}" /></h3>
                                    <div class="slot-grid">
                                        <c:forEach var="slot" items="${entry.value}">
                                            <label class="slot slot--selectable">
                                                <input type="radio" name="newSlotId" value="${slot.slotId}" required>
                                                <span><c:out value="${slot.startTime}" /></span>
                                                <small>Available</small>
                                            </label>
                                        </c:forEach>
                                    </div>
                                </div>
                            </c:forEach>

                            <button class="btn btn-primary btn-block" type="submit">
                                Confirm new time
                                <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
                            </button>
                            <a class="btn btn-ghost btn-block" href="my-appointments">Keep the current time</a>
                        </form>
                    </c:otherwise>
                </c:choose>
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

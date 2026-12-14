<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<fmt:setLocale value="en_US" />
<%
    if (session == null || session.getAttribute("patient_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    if (request.getAttribute("appointments") == null) {
        request.getRequestDispatcher("/doctor-dashboard").forward(request, response);
        return;
    }
    request.setAttribute("activeNav", "doctor");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="Doctor day view and visit completion for MediBook.">
    <title>Doctor dashboard — <c:out value="${clinicName}" /></title>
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
                <a href="doctors">Doctors</a>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 18 6-6-6-6"/></svg>
                <span>Doctor dashboard</span>
            </nav>
            <h1>Today&rsquo;s clinic list.</h1>
            <p>F1: filter by doctor and date, then mark a confirmed visit completed. Completion increments the patient&rsquo;s loyalty counter through the Patient Service.</p>
        </div>
    </section>

    <section class="booking-section">
        <div class="container">
            <c:if test="${not empty notice}">
                <div class="alert alert--success" role="status">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M22 11.1V12a10 10 0 1 1-5.9-9.1M22 4 12 14.01l-3-3"/></svg>
                    <span><c:out value="${notice}" /></span>
                </div>
            </c:if>

            <form class="date-filter-form" action="doctor-dashboard" method="GET">
                <label class="date-filter-form__label" for="doctor-select">Doctor</label>
                <select id="doctor-select" class="date-filter-form__input" name="doctorId">
                    <c:forEach var="doc" items="${doctors}">
                        <option value="${doc.doctorId}" ${selectedDoctor != null && selectedDoctor.doctorId == doc.doctorId ? 'selected' : ''}>
                            <c:out value="${doc.name}" /> &middot; <c:out value="${doc.specialty}" />
                        </option>
                    </c:forEach>
                </select>

                <label class="date-filter-form__label" for="doctor-date">Date</label>
                <input id="doctor-date" class="date-filter-form__input" type="date" name="date" value="${selectedDate}">
                <button class="btn btn-outline btn-sm" type="submit">Show appointments</button>
                <c:if test="${not empty selectedDate}">
                    <a class="btn btn-ghost btn-sm" href="doctor-dashboard?doctorId=${selectedDoctor.doctorId}">Show all dates</a>
                </c:if>
            </form>

            <c:if test="${selectedDoctor != null}">
                <div class="panel" style="margin-bottom: 22px;">
                    <div class="panel__head">
                        <span class="avatar"><c:out value="${selectedDoctor.initials}" /></span>
                        <div>
                            <h2><c:out value="${selectedDoctor.name}" /></h2>
                            <p>
                                <span><c:out value="${selectedDoctor.specialty}" /></span>
                                <span class="dot"></span>
                                <span>Room <c:out value="${selectedDoctor.room}" /></span>
                                <span class="dot"></span>
                                <span><fmt:formatNumber value="${selectedDoctor.consultationFee}" minFractionDigits="2" maxFractionDigits="2" /> EGP</span>
                            </p>
                        </div>
                        <span class="badge"><span class="badge__dot"></span>${appointments.size()} appointment(s)</span>
                    </div>
                </div>
            </c:if>

            <c:choose>
                <c:when test="${empty appointments}">
                    <div class="empty-state empty-state--lg">
                        <p>No appointments match this doctor and date.</p>
                        <a class="btn btn-outline" href="doctor-dashboard?doctorId=${selectedDoctor.doctorId}">Clear the date filter</a>
                    </div>
                </c:when>
                <c:otherwise>
                    <div class="visit-list">
                        <c:forEach var="row" items="${appointments}">
                            <article class="visit-card">
                                <div class="visit-card__main">
                                    <span class="avatar avatar--blue"><c:out value="${row.patient.initials}" /></span>
                                    <div class="visit-card__body">
                                        <div class="visit-card__head">
                                            <div>
                                                <h2><c:out value="${row.patient.name}" /></h2>
                                                <p>
                                                    <span><c:out value="${row.patient.phone}" /></span>
                                                    <span class="dot"></span>
                                                    <span><c:out value="${row.patient.email}" /></span>
                                                </p>
                                            </div>
                                            <c:choose>
                                                <c:when test="${row.appointment.status == 'CONFIRMED'}">
                                                    <span class="badge"><span class="badge__dot"></span>Confirmed</span>
                                                </c:when>
                                                <c:when test="${row.appointment.status == 'COMPLETED'}">
                                                    <span class="badge badge--amber">Completed</span>
                                                </c:when>
                                                <c:otherwise>
                                                    <span class="badge badge--muted">Cancelled</span>
                                                </c:otherwise>
                                            </c:choose>
                                        </div>

                                        <dl class="visit-meta">
                                            <div>
                                                <dt>Appointment</dt>
                                                <dd>#<c:out value="${row.appointment.appointmentId}" /></dd>
                                            </div>
                                            <div>
                                                <dt>Date</dt>
                                                <dd><c:out value="${row.slotDate}" /></dd>
                                            </div>
                                            <div>
                                                <dt>Time</dt>
                                                <dd><c:out value="${row.startTime}" /></dd>
                                            </div>
                                            <div>
                                                <dt>Reason</dt>
                                                <dd><c:out value="${row.appointment.reason}" /></dd>
                                            </div>
                                        </dl>
                                    </div>
                                </div>

                                <div class="visit-card__actions">
                                    <c:choose>
                                        <c:when test="${row.appointment.status == 'CONFIRMED'}">
                                            <form action="doctor/complete" method="POST">
                                                <input type="hidden" name="appointmentId" value="${row.appointment.appointmentId}">
                                                <input type="hidden" name="doctorId" value="${selectedDoctor.doctorId}">
                                                <input type="hidden" name="date" value="${selectedDate}">
                                                <button class="btn btn-primary btn-sm" type="submit">Mark completed</button>
                                            </form>
                                        </c:when>
                                        <c:when test="${row.appointment.status == 'COMPLETED'}">
                                            <span class="text-muted">Visit counted</span>
                                        </c:when>
                                        <c:otherwise>
                                            <span class="text-muted">Cancelled</span>
                                        </c:otherwise>
                                    </c:choose>
                                </div>
                            </article>
                        </c:forEach>
                    </div>
                </c:otherwise>
            </c:choose>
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

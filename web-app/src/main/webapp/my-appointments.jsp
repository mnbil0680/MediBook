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
        request.getRequestDispatcher("/my-appointments").forward(request, response);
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
    <meta name="description" content="Your MediBook appointment history.">
    <title>My appointments — <c:out value="${clinicName}" /></title>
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
                <span>My appointments</span>
            </nav>
            <h1>Your visits, all in one place.</h1>
            <p>Cancel a confirmed visit to release its slot, or review the invoice total for a completed one.</p>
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

            <c:choose>
                <c:when test="${empty appointments}">
                    <div class="empty-state empty-state--lg">
                        <p>You have no appointments yet.</p>
                        <a class="btn btn-primary" href="slots">Find an available slot</a>
                    </div>
                </c:when>
                <c:otherwise>
                    <div class="visit-list">
                        <c:forEach var="row" items="${appointments}">
                            <article class="visit-card">
                                <div class="visit-card__main">
                                    <span class="avatar"><c:out value="${row.doctor.initials}" /></span>
                                    <div class="visit-card__body">
                                        <div class="visit-card__head">
                                            <div>
                                                <h2><c:out value="${row.doctor.name}" /></h2>
                                                <p>
                                                    <span><c:out value="${row.doctor.specialty}" /></span>
                                                    <span class="dot"></span>
                                                    <span>Room <c:out value="${row.room}" /></span>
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
                                                <dt>Total</dt>
                                                <dd>
                                                    <c:choose>
                                                        <c:when test="${row.invoice != null}">
                                                            <fmt:formatNumber value="${row.invoice.total}" minFractionDigits="2" maxFractionDigits="2" /> EGP
                                                        </c:when>
                                                        <c:otherwise>&mdash;</c:otherwise>
                                                    </c:choose>
                                                </dd>
                                            </div>
                                        </dl>

                                        <p class="visit-reason"><strong>Reason:</strong> <c:out value="${row.appointment.reason}" /></p>
                                    </div>
                                </div>

                                <div class="visit-card__actions">
                                    <c:choose>
                                        <c:when test="${row.appointment.status == 'CONFIRMED'}">
                                            <a class="btn btn-ghost btn-sm" href="reschedule?appointmentId=${row.appointment.appointmentId}">Reschedule</a>
                                            <form action="cancel" method="POST" onsubmit="return confirm('Cancel this appointment and release the slot?');">
                                                <input type="hidden" name="appointmentId" value="${row.appointment.appointmentId}">
                                                <button class="btn btn-outline btn-sm" type="submit">Cancel appointment</button>
                                            </form>
                                        </c:when>
                                        <c:when test="${row.appointment.status == 'COMPLETED'}">
                                            <span class="text-muted">Loyalty visit counted</span>
                                        </c:when>
                                        <c:otherwise>
                                            <a class="btn btn-ghost btn-sm" href="slots?doctorId=${row.doctor.doctorId}">Book again</a>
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
            <span><a href="doctors">Doctors</a> &middot; <a href="slots">Available slots</a></span>
        </div>
    </div>
</footer>

</body>
</html>

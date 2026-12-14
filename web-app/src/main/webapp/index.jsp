<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<fmt:setLocale value="en_US" />
<%
    if (session == null || session.getAttribute("patient_id") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    if (request.getAttribute("doctors") == null) {
        request.getRequestDispatcher("/doctors").forward(request, response);
        return;
    }
    request.setAttribute("activeNav", "doctors");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#0E1A5C">
    <meta name="description" content="MediBook — browse doctors by specialty and view available slots.">
    <title><c:out value="${clinicName}" /> — Doctors</title>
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
    <section class="hero">
        <div class="container hero__grid">
            <div class="hero__copy">
                <span class="eyebrow">
                    <span class="eyebrow__icon">
                        <svg class="icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>
                    </span>
                    <c:out value="${clinicName}" /> &middot; Patient Portal
                </span>

                <h1>Find the right clinic specialist in <em>minutes</em>.</h1>

                <p class="hero__lead">
                    Welcome back, <strong><c:out value="${sessionScope.patient_name}" /></strong>.
                    Browse our specialists below, filter by specialty, and view open appointment slots.
                </p>

                <div class="hero__actions">
                    <a class="btn btn-primary" href="slots">
                        Browse available slots
                        <svg class="icon icon-sm" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>
                    </a>
                    <a class="btn btn-outline" href="#doctors">
                        Browse doctors
                    </a>
                </div>
            </div>

            <div class="hero__visual" aria-hidden="true">
                <div class="float-card float-card--top">
                    <span class="float-card__icon">
                        <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6 9 17l-5-5"/></svg>
                    </span>
                    <span>Live schedules<small>Doctor &amp; Schedule Service</small></span>
                </div>

                <div class="visual-card">
                    <div class="visual-card__head">
                        <div>
                            <h3>Clinic directory</h3>
                            <p><c:out value="${clinicName}" /></p>
                        </div>
                        <span class="badge"><span class="badge__dot"></span>Open</span>
                    </div>

                    <div class="visual-appointment">
                        <span class="avatar">01</span>
                        <div class="visual-appointment__body">
                            <strong>Browse specialists</strong>
                            <span>Filter doctors by specialty</span>
                        </div>
                    </div>

                    <div class="visual-appointment">
                        <span class="avatar avatar--amber">02</span>
                        <div class="visual-appointment__body">
                            <strong>Check open slots</strong>
                            <span>Sorted by date and time</span>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>

    <section class="section" id="doctors">
        <div class="container">
            <div class="section-head">
                <span class="badge badge--muted">Available specialists</span>
                <h2 class="section-title">Choose a doctor</h2>
                <p class="section-sub">Filter by specialty and pick a doctor to view their available time slots.</p>
            </div>

            <c:if test="${not empty errorMessage}">
                <div class="alert alert--error" role="alert">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 9v4m0 4h.01M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z"/></svg>
                    <span><c:out value="${errorMessage}" /></span>
                </div>
            </c:if>

            <div class="specialty-filter-bar" role="navigation" aria-label="Filter doctors by specialty">
                <a class="filter-chip ${empty selectedSpecialty ? 'is-active' : ''}" href="doctors#doctors">All specialties</a>
                <c:forEach var="spec" items="${specialties}">
                    <c:url var="specUrl" value="doctors">
                        <c:param name="specialty" value="${spec}" />
                    </c:url>
                    <a class="filter-chip ${selectedSpecialty == spec ? 'is-active' : ''}" href="${specUrl}#doctors">
                        <c:out value="${spec}" />
                    </a>
                </c:forEach>
            </div>

            <c:choose>
                <c:when test="${empty doctors}">
                    <div class="empty-state">
                        No doctors available to display.
                    </div>
                </c:when>
                <c:otherwise>
                    <div class="doctor-grid">
                        <c:forEach var="doc" items="${doctors}">
                            <article class="doctor-card">
                                <div class="doctor-card__body">
                                    <div class="doctor-card__top">
                                        <span class="avatar avatar--lg"><c:out value="${doc.initials}" /></span>
                                        <div>
                                            <h3><c:out value="${doc.name}" /></h3>
                                            <span class="doctor-card__specialty">
                                                <c:out value="${doc.specialty}" />
                                            </span>
                                        </div>
                                    </div>

                                    <span class="doctor-card__availability"><span class="badge__dot"></span>Accepting visits</span>

                                    <div class="doctor-card__meta">
                                        <span>
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg>
                                            Room <c:out value="${doc.room}" />
                                        </span>
                                        <span>
                                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                                            30 min visit
                                        </span>
                                    </div>
                                </div>

                                <div class="doctor-card__footer">
                                    <div class="doctor-card__fee">
                                        Consultation fee
                                        <strong><fmt:formatNumber value="${doc.consultationFee}" minFractionDigits="2" maxFractionDigits="2" /> EGP <small>/ visit</small></strong>
                                    </div>
                                    <a class="btn btn-outline btn-sm" href="slots?doctorId=${doc.doctorId}">View slots</a>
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

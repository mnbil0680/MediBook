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
        request.getRequestDispatcher("/slots").forward(request, response);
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
    <meta name="description" content="Find an available doctor and view open time slots.">
    <title>Available slots — <c:out value="${clinicName}" /></title>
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
                <span>Available slots</span>
            </nav>

            <h1>View available time slots.</h1>
            <p>Choose a specialist on the left and browse their open appointment times grouped by date.</p>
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
            <aside class="filter-card" aria-label="Choose a doctor">
                <div class="filter-card__head">
                    <h2>Choose a doctor</h2>
                    <span><strong data-doctor-count>${doctors.size()}</strong> listed</span>
                </div>

                <div class="search-box">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.2-3.2"/></svg>
                    <label class="sr-only" for="doctor-search">Search doctors</label>
                    <input id="doctor-search" type="search" placeholder="Search by name or specialty" data-doctor-search autocomplete="off">
                </div>

                <div class="filter-chips" role="group" aria-label="Filter by specialty">
                    <a class="filter-chip ${empty selectedSpecialty ? 'is-active' : ''}" href="slots">All</a>
                    <c:forEach var="spec" items="${specialties}">
                        <c:url var="specSlotsUrl" value="slots">
                            <c:param name="specialty" value="${spec}" />
                        </c:url>
                        <a class="filter-chip ${selectedSpecialty == spec ? 'is-active' : ''}" href="${specSlotsUrl}">
                            <c:out value="${spec}" />
                        </a>
                    </c:forEach>
                </div>

                <div class="doctor-list">
                    <c:forEach var="doc" items="${doctors}">
                        <c:url var="docSlotUrl" value="slots">
                            <c:param name="doctorId" value="${doc.doctorId}" />
                            <c:if test="${not empty selectedSpecialty}">
                                <c:param name="specialty" value="${selectedSpecialty}" />
                            </c:if>
                            <c:if test="${not empty selectedDate}">
                                <c:param name="date" value="${selectedDate}" />
                            </c:if>
                        </c:url>
                        <a class="doctor-option ${selectedDoctor != null && selectedDoctor.doctorId == doc.doctorId ? 'is-active' : ''}"
                           href="${docSlotUrl}"
                           data-doctor-option
                           data-name="${doc.name}"
                           data-specialty="${doc.specialty}"
                           data-room="${doc.room}">
                            <span class="avatar"><c:out value="${doc.initials}" /></span>
                            <span class="doctor-option__body">
                                <strong><c:out value="${doc.name}" /></strong>
                                <span><c:out value="${doc.specialty}" /> &middot; Room <c:out value="${doc.room}" /></span>
                            </span>
                            <span class="doctor-option__fee">
                                <fmt:formatNumber value="${doc.consultationFee}" minFractionDigits="2" maxFractionDigits="2" /> EGP
                            </span>
                        </a>
                    </c:forEach>
                </div>

                <div class="empty-state" data-doctor-empty hidden>
                    No doctors match your search.
                </div>
            </aside>

            <div class="schedule-stack">
                <c:if test="${selectedDoctor != null}">
                    <section class="panel" aria-labelledby="schedule-title">
                        <div class="panel__head">
                            <span class="avatar"><c:out value="${selectedDoctor.initials}" /></span>
                            <div>
                                <h2 id="schedule-title"><c:out value="${selectedDoctor.name}" /></h2>
                                <p>
                                    <span><c:out value="${selectedDoctor.specialty}" /></span>
                                    <span class="dot"></span>
                                    <span>Room <c:out value="${selectedDoctor.room}" /></span>
                                    <span class="dot"></span>
                                    <span><fmt:formatNumber value="${selectedDoctor.consultationFee}" minFractionDigits="2" maxFractionDigits="2" /> EGP</span>
                                </p>
                            </div>
                            <span class="badge"><span class="badge__dot"></span>Available slots</span>
                        </div>

                        <div class="panel__body">
                            <form class="date-filter-form" action="slots" method="GET">
                                <input type="hidden" name="doctorId" value="${selectedDoctor.doctorId}">
                                <c:if test="${not empty selectedSpecialty}">
                                    <input type="hidden" name="specialty" value="${selectedSpecialty}">
                                </c:if>
                                <label class="date-filter-form__label" for="slot-date-filter">Filter by date:</label>
                                <input id="slot-date-filter" class="date-filter-form__input" type="date" name="date" value="${selectedDate}">
                                <button class="btn btn-outline btn-sm" type="submit">Apply</button>
                                <c:if test="${not empty selectedDate}">
                                    <a class="btn btn-ghost btn-sm" href="slots?doctorId=${selectedDoctor.doctorId}">Show all dates</a>
                                </c:if>
                            </form>

                            <c:choose>
                                <c:when test="${empty slotsByDate}">
                                    <div class="empty-state">
                                        No available slots found for this doctor<c:if test="${not empty selectedDate}"> on <c:out value="${selectedDate}" /></c:if>.
                                    </div>
                                </c:when>
                                <c:otherwise>
                                    <div class="panel__label">
                                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 11h18"/></svg>
                                        Select a date
                                    </div>

                                    <div class="date-tabs" role="tablist" aria-label="Available dates">
                                        <c:forEach var="entry" items="${slotsByDate}" varStatus="st">
                                            <button class="date-tab ${st.first ? 'is-active' : ''}"
                                                    type="button"
                                                    role="tab"
                                                    aria-selected="${st.first ? 'true' : 'false'}"
                                                    data-date-tab="${entry.key}">
                                                <small>${entry.value.size()} open</small>
                                                <strong><c:out value="${entry.key}" /></strong>
                                            </button>
                                        </c:forEach>
                                    </div>

                                    <div class="panel__label">
                                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                                        Available times
                                    </div>

                                    <c:forEach var="entry" items="${slotsByDate}" varStatus="st">
                                        <div class="slot-group" data-slot-group="${entry.key}" ${st.first ? '' : 'hidden'}>
                                            <div class="slot-grid">
                                                <c:forEach var="slot" items="${entry.value}">
                                                    <button class="slot"
                                                            type="button"
                                                            data-slot
                                                            data-slot-id="${slot.slotId}"
                                                            data-time="${slot.startTime}"
                                                            data-date-label="${slot.slotDate}"
                                                            aria-pressed="false">
                                                        <c:out value="${slot.startTime}" />
                                                        <small>Available</small>
                                                    </button>
                                                </c:forEach>
                                            </div>
                                        </div>
                                    </c:forEach>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </section>

                    <section class="booking-summary" aria-labelledby="summary-title">
                        <h2 id="summary-title">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 11l3 3 8-8"/><path d="M20 12v7a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h9"/></svg>
                            Selected slot
                        </h2>
                        <p>Click any open time slot above to inspect its details.</p>

                        <div class="summary-empty" data-summary-empty>
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>
                            <span>No time slot selected yet.</span>
                        </div>

                        <div data-summary hidden>
                            <div class="summary-details">
                                <div class="summary-row">
                                    <span>Doctor</span>
                                    <strong><c:out value="${selectedDoctor.name}" /></strong>
                                </div>
                                <div class="summary-row">
                                    <span>Room</span>
                                    <strong><c:out value="${selectedDoctor.room}" /></strong>
                                </div>
                                <div class="summary-row">
                                    <span>Date</span>
                                    <strong data-summary-date>&mdash;</strong>
                                </div>
                                <div class="summary-row">
                                    <span>Start time</span>
                                    <strong data-summary-time>&mdash;</strong>
                                </div>
                                <div class="summary-row">
                                    <span>Consultation fee</span>
                                    <strong><fmt:formatNumber value="${selectedDoctor.consultationFee}" minFractionDigits="2" maxFractionDigits="2" /> EGP</strong>
                                </div>
                            </div>
                            <a class="btn btn-primary btn-block"
                               data-book-link
                               data-book-base="quote?doctorId=${selectedDoctor.doctorId}&amp;slotId="
                               href="#">Continue to booking</a>
                            <p class="summary-note">
                                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/></svg>
                                The next page shows the price breakdown before anything is confirmed.
                            </p>
                        </div>
                    </section>
                </c:if>
            </div>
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

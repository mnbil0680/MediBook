/* ==========================================================================
   MediBook — progressive enhancement
   Presentation-only behaviour: navigation, filters, slot selection and
   client-side form hints. Form actions, names and Java endpoints are left
   untouched; every enhancement degrades gracefully without JavaScript.
   ========================================================================== */

(function () {
    "use strict";

    document.addEventListener("DOMContentLoaded", function () {
        initMobileNavigation();
        initPasswordToggles();
        initFormHints();
        initFlashMessages();
        initDoctorFilters();
        initSlotPicker();
        initReveal();
        initYear();
    });

    /* ----------------------------------------------------------------------
       Navigation
       ---------------------------------------------------------------------- */
    function initMobileNavigation() {
        var toggle = document.querySelector("[data-nav-toggle]");
        var links = document.querySelector("[data-nav-links]");
        if (!toggle || !links) return;

        toggle.addEventListener("click", function () {
            var open = toggle.getAttribute("aria-expanded") === "true";
            toggle.setAttribute("aria-expanded", String(!open));
            links.classList.toggle("is-open", !open);
        });

        links.addEventListener("click", function (event) {
            if (event.target.closest("a")) {
                toggle.setAttribute("aria-expanded", "false");
                links.classList.remove("is-open");
            }
        });

        document.addEventListener("keydown", function (event) {
            if (event.key === "Escape") {
                toggle.setAttribute("aria-expanded", "false");
                links.classList.remove("is-open");
            }
        });
    }

    /* ----------------------------------------------------------------------
       Password visibility
       ---------------------------------------------------------------------- */
    function initPasswordToggles() {
        document.querySelectorAll("[data-password-toggle]").forEach(function (button) {
            button.addEventListener("click", function () {
                var shell = button.closest(".input-shell");
                var input = shell && shell.querySelector("input");
                if (!input) return;

                var reveal = input.type === "password";
                input.type = reveal ? "text" : "password";
                button.setAttribute("aria-pressed", String(reveal));
                button.setAttribute("aria-label", reveal ? "Hide password" : "Show password");
            });
        });
    }

    /* ----------------------------------------------------------------------
       Form hints — native validation stays in charge without JS. With JS we
       add friendly messages and a password-confirmation check.
       ---------------------------------------------------------------------- */
    function initFormHints() {
        document.querySelectorAll("form[data-validate]").forEach(function (form) {
            form.noValidate = true;

            var confirmInput = form.querySelector("[data-confirm-password]");
            var passwordInput = form.querySelector("[data-original-password]");

            form.addEventListener("submit", function (event) {
                var firstInvalid = null;

                form.querySelectorAll("input, select, textarea").forEach(function (input) {
                    if (!input.willValidate || input.disabled) return;

                    var field = input.closest(".field");
                    var message = "";

                    if (input.validity.valueMissing) {
                        message = "Please fill in this field.";
                    } else if (input.validity.typeMismatch) {
                        message = "Please enter a valid value.";
                    } else if (input.validity.patternMismatch) {
                        message = "Please match the requested format.";
                    } else if (input.validity.tooShort) {
                        message = "Please use at least " + input.minLength + " characters.";
                    }

                    if (message) {
                        markInvalid(input, message);
                        firstInvalid = firstInvalid || input;
                    } else if (field && !field.dataset.serverError) {
                        clearInvalid(field);
                    }
                });

                if (confirmInput && passwordInput && confirmInput.value && passwordInput.value &&
                    confirmInput.value !== passwordInput.value) {
                    markInvalid(confirmInput, "Passwords do not match.");
                    firstInvalid = firstInvalid || confirmInput;
                }

                if (firstInvalid) {
                    event.preventDefault();
                    firstInvalid.focus();
                }
            });

            form.querySelectorAll("input, select, textarea").forEach(function (input) {
                input.addEventListener("input", function () {
                    var field = input.closest(".field");
                    if (field) clearInvalid(field);
                });
            });
        });

        function markInvalid(input, message) {
            var field = input.closest(".field");
            if (!field) return;
            field.classList.add("is-invalid");
            var error = field.querySelector(".field-error");
            if (error) error.textContent = message;
            input.setAttribute("aria-invalid", "true");
        }

        function clearInvalid(field) {
            field.classList.remove("is-invalid");
            var input = field.querySelector("input, select, textarea");
            if (input) input.removeAttribute("aria-invalid");
        }
    }

    /* ----------------------------------------------------------------------
       Server-side flash messages, e.g. login.jsp?error=Invalid+credentials
       ---------------------------------------------------------------------- */
    function initFlashMessages() {
        var flash = document.querySelector("[data-flash]");
        if (!flash) return;

        var params = new URLSearchParams(window.location.search);
        var error = params.get("error");
        var success = params.get("success");
        var registered = params.get("registered");

        var message = error || success || (registered ? "Your account is ready. Please sign in." : "");
        if (!message) return;

        var type = error ? "error" : "success";
        flash.className = "alert alert--" + type;
        flash.hidden = false;

        var icon = document.createElementNS("http://www.w3.org/2000/svg", "svg");
        icon.setAttribute("viewBox", "0 0 24 24");
        icon.setAttribute("fill", "none");
        icon.setAttribute("stroke", "currentColor");
        icon.setAttribute("stroke-width", "2");
        icon.setAttribute("stroke-linecap", "round");
        icon.setAttribute("stroke-linejoin", "round");
        icon.setAttribute("aria-hidden", "true");

        var path = document.createElementNS("http://www.w3.org/2000/svg", "path");
        path.setAttribute(
            "d",
            type === "error"
                ? "M12 9v4m0 4h.01M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z"
                : "M22 11.1V12a10 10 0 1 1-5.9-9.1M22 4 12 14.01l-3-3"
        );
        icon.appendChild(path);

        var text = document.createElement("span");
        text.textContent = message; // textContent keeps the value safe
        flash.replaceChildren(icon, text);
    }

    /* ----------------------------------------------------------------------
       Doctor search / specialty filter on slots.jsp
       ---------------------------------------------------------------------- */
    function initDoctorFilters() {
        var chips = document.querySelectorAll("[data-doctor-filter]");
        var options = document.querySelectorAll("[data-doctor-option]");
        var search = document.querySelector("[data-doctor-search]");
        var empty = document.querySelector("[data-doctor-empty]");
        var count = document.querySelector("[data-doctor-count]");
        if (!options.length) return;

        var specialty = "all";

        function apply() {
            var query = search ? search.value.trim().toLowerCase() : "";
            var visible = 0;

            options.forEach(function (option) {
                var matchesSpecialty =
                    specialty === "all" || option.dataset.specialty === specialty;
                var haystack = (
                    option.dataset.name +
                    " " +
                    option.dataset.specialty +
                    " " +
                    (option.dataset.room || "")
                ).toLowerCase();
                var matchesQuery = !query || haystack.indexOf(query) !== -1;
                var show = matchesSpecialty && matchesQuery;

                option.hidden = !show;
                if (show) visible += 1;
            });

            if (empty) empty.hidden = visible !== 0;
            if (count) count.textContent = String(visible);
        }

        chips.forEach(function (chip) {
            chip.addEventListener("click", function () {
                specialty = chip.dataset.doctorFilter;
                chips.forEach(function (item) {
                    var active = item === chip;
                    item.classList.toggle("is-active", active);
                    item.setAttribute("aria-pressed", String(active));
                });
                apply();
            });
        });

        if (search) search.addEventListener("input", apply);
        apply();
    }

    /* ----------------------------------------------------------------------
       Slot selection + preview summary (Phase 1)
       ---------------------------------------------------------------------- */
    function initSlotPicker() {
        var slots = document.querySelectorAll("[data-slot]");
        var summary = document.querySelector("[data-summary]");
        var empty = document.querySelector("[data-summary-empty]");
        if (!slots.length) return;

        var els = {
            date: document.querySelector("[data-summary-date]"),
            time: document.querySelector("[data-summary-time]"),
            book: document.querySelector("[data-book-link]"),
            dateTabs: document.querySelectorAll("[data-date-tab]"),
            slotGroups: document.querySelectorAll("[data-slot-group]")
        };

        slots.forEach(function (slot) {
            slot.addEventListener("click", function () {
                if (slot.disabled) return;
                selectSlot(slot);
            });
        });

        function selectSlot(slot) {
            slots.forEach(function (item) {
                item.classList.remove("is-selected");
                item.setAttribute("aria-pressed", "false");
            });

            slot.classList.add("is-selected");
            slot.setAttribute("aria-pressed", "true");

            if (empty) empty.hidden = true;
            if (summary) summary.hidden = false;

            if (els.date) els.date.textContent = slot.dataset.dateLabel || "—";
            if (els.time) els.time.textContent = slot.dataset.time || "—";
            if (els.book) {
                els.book.href = els.book.dataset.bookBase + slot.dataset.slotId;
            }
        }

        function resetSlot() {
            slots.forEach(function (item) {
                item.classList.remove("is-selected");
                item.setAttribute("aria-pressed", "false");
            });
            if (empty) empty.hidden = false;
            if (summary) summary.hidden = true;
            if (els.date) els.date.textContent = "—";
            if (els.time) els.time.textContent = "—";
            if (els.book) els.book.href = "#";
        }

        els.dateTabs.forEach(function (tab) {
            tab.addEventListener("click", function () {
                var date = tab.dataset.dateTab;
                resetSlot();
                els.dateTabs.forEach(function (item) {
                    var active = item === tab;
                    item.classList.toggle("is-active", active);
                    item.setAttribute("aria-selected", String(active));
                });
                els.slotGroups.forEach(function (group) {
                    group.hidden = group.dataset.slotGroup !== date;
                });
            });
        });
    }

    function formatMoney(value) {
        var amount = Number(value);
        if (!isFinite(amount)) return value;
        return amount.toLocaleString("en-EG", { maximumFractionDigits: 0 });
    }

    /* ----------------------------------------------------------------------
       Scroll reveal (skipped when the user prefers reduced motion)
       ---------------------------------------------------------------------- */
    function initReveal() {
        var items = document.querySelectorAll(".reveal");
        if (!items.length) return;

        var reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
        if (reduceMotion || !("IntersectionObserver" in window)) {
            items.forEach(function (item) {
                item.classList.add("is-visible");
            });
            return;
        }

        var observer = new IntersectionObserver(
            function (entries) {
                entries.forEach(function (entry) {
                    if (!entry.isIntersecting) return;
                    entry.target.classList.add("is-visible");
                    observer.unobserve(entry.target);
                });
            },
            { threshold: 0.12, rootMargin: "0px 0px -30px 0px" }
        );

        items.forEach(function (item) {
            observer.observe(item);
        });
    }

    function initYear() {
        document.querySelectorAll("[data-year]").forEach(function (node) {
            node.textContent = String(new Date().getFullYear());
        });
    }
})();

package com.clinic.client;

import java.io.IOException;
import java.io.InputStream;
import java.util.Properties;

/**
 * Centralized configuration loader for Phase 1 microservice URLs, HTTP timeouts, and team constants.
 * Reads values from {@code config.properties} on the classpath, with optional environment variable overrides.
 */
public final class ServiceConfig {

    private static final String CONFIG_FILE = "config.properties";
    private static final Properties PROPERTIES = loadProperties();

    private ServiceConfig() {
    }

    private static Properties loadProperties() {
        Properties props = new Properties();
        try (InputStream in = ServiceConfig.class.getClassLoader().getResourceAsStream(CONFIG_FILE)) {
            if (in != null) {
                props.load(in);
            }
        } catch (IOException ex) {
            throw new IllegalStateException("Failed to load " + CONFIG_FILE, ex);
        }
        return props;
    }

    private static String getUrl(String propertyKey, String envKey, String defaultValue) {
        String env = System.getenv(envKey);
        String value = (env != null && !env.isBlank())
                ? env.trim()
                : PROPERTIES.getProperty(propertyKey, defaultValue).trim();
        return value.endsWith("/") ? value.substring(0, value.length() - 1) : value;
    }

    public static int getTeamNumber() {
        String env = System.getenv("TEAM_NUMBER");
        String raw = (env != null && !env.isBlank())
                ? env.trim()
                : PROPERTIES.getProperty("team.number", "24").trim();
        try {
            return Integer.parseInt(raw);
        } catch (NumberFormatException ex) {
            return 24;
        }
    }

    public static String getClinicName() {
        String env = System.getenv("CLINIC_NAME");
        if (env != null && !env.isBlank()) {
            return env.trim();
        }
        return PROPERTIES.getProperty("clinic.name", "MediBook-" + getTeamNumber()).trim();
    }

    private static int getPositiveIntProperty(String key, int defaultValue) {
        String raw = PROPERTIES.getProperty(key, String.valueOf(defaultValue)).trim();
        try {
            int parsed = Integer.parseInt(raw);
            return parsed > 0 ? parsed : defaultValue;
        } catch (NumberFormatException ex) {
            return defaultValue;
        }
    }

    /** Team-derived booking fee: 20 + T. */
    public static int getBookingFee() {
        return getPositiveIntProperty("booking.fee", 20 + getTeamNumber());
    }

    /** Team-derived loyalty threshold: 3 + (T mod 3). */
    public static int getLoyaltyVisitThreshold() {
        return getPositiveIntProperty(
                "loyalty.visit.threshold",
                3 + (getTeamNumber() % 3)
        );
    }

    /** Team-derived loyalty discount per threshold: 10%. */
    public static int getLoyaltyDiscountPercent() {
        return getPositiveIntProperty("loyalty.discount.percent", 10);
    }

    public static int getTimeoutSeconds() {
        String raw = PROPERTIES.getProperty("http.timeout.seconds", "3").trim();
        try {
            int parsed = Integer.parseInt(raw);
            return parsed > 0 ? parsed : 3;
        } catch (NumberFormatException ex) {
            return 3;
        }
    }

    public static String getDoctorServiceUrl() {
        return getUrl("service.doctor.url", "DOCTOR_SERVICE_URL", "http://localhost:5002");
    }

    public static String getPatientServiceUrl() {
        return getUrl("service.patient.url", "PATIENT_SERVICE_URL", "http://localhost:5004");
    }

    public static String getBillingServiceUrl() {
        return getUrl("service.billing.url", "BILLING_SERVICE_URL", "http://localhost:5003");
    }

    public static String getAppointmentServiceUrl() {
        return getUrl(
                "service.appointment.url",
                "APPOINTMENT_SERVICE_URL",
                "http://localhost:5001"
        );
    }

    public static String getNotificationServiceUrl() {
        return getUrl(
                "service.notification.url",
                "NOTIFICATION_SERVICE_URL",
                "http://localhost:5005"
        );
    }
}

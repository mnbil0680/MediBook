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
                : PROPERTIES.getProperty("team.number", "0").trim();
        try {
            return Integer.parseInt(raw);
        } catch (NumberFormatException ex) {
            return 0;
        }
    }

    public static String getClinicName() {
        String env = System.getenv("CLINIC_NAME");
        if (env != null && !env.isBlank()) {
            return env.trim();
        }
        return PROPERTIES.getProperty("clinic.name", "MediBook-" + getTeamNumber()).trim();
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
}

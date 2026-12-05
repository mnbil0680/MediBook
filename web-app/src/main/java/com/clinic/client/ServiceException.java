package com.clinic.client;

/**
 * Exception thrown when a backend microservice call fails due to a 4xx/5xx HTTP response
 * or a network/timeout failure (connection refused, 3-second timeout exceeded).
 */
public class ServiceException extends Exception {

    public static final String UNAVAILABLE_MESSAGE =
            "This service is temporarily unavailable, please try again";

    private final int statusCode;
    private final String errorCode;

    public ServiceException(int statusCode, String errorCode, String message) {
        super(message);
        this.statusCode = statusCode;
        this.errorCode = errorCode;
    }

    public ServiceException(int statusCode, String errorCode, String message, Throwable cause) {
        super(message, cause);
        this.statusCode = statusCode;
        this.errorCode = errorCode;
    }

    /**
     * Builds a standard 503 exception when a microservice is unreachable or times out.
     */
    public static ServiceException unavailable(Throwable cause) {
        return new ServiceException(503, "SERVICE_UNAVAILABLE", UNAVAILABLE_MESSAGE, cause);
    }

    public int getStatusCode() {
        return statusCode;
    }

    public String getErrorCode() {
        return errorCode;
    }
}

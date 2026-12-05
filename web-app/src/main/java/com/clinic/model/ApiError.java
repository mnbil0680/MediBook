package com.clinic.model;

/**
 * Represents the standard JSON error envelope returned by all Python microservices:
 * {"error": {"code": "...", "message": "..."}}.
 */
public class ApiError {

    private ErrorDetail error;

    public ApiError() {
    }

    public ErrorDetail getError() {
        return error;
    }

    public void setError(ErrorDetail error) {
        this.error = error;
    }

    /**
     * Nested error object containing the machine-readable code and user-friendly message.
     */
    public static class ErrorDetail {
        private String code;
        private String message;

        public ErrorDetail() {
        }

        public String getCode() {
            return code;
        }

        public void setCode(String code) {
            this.code = code;
        }

        public String getMessage() {
            return message;
        }

        public void setMessage(String message) {
            this.message = message;
        }
    }
}

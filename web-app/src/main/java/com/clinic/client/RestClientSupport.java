package com.clinic.client;

import com.clinic.model.ApiError;
import com.google.gson.Gson;
import com.google.gson.JsonSyntaxException;

import java.io.IOException;
import java.lang.reflect.Type;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

/**
 * Shared HTTP/JSON helper built on {@link java.net.http.HttpClient} and {@link Gson}.
 * Enforces the 3-second timeout and standard error-envelope parsing across all clients.
 */
final class RestClientSupport {

    private static final Gson GSON = new Gson();
    private static final HttpClient HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(ServiceConfig.getTimeoutSeconds()))
            .build();

    private RestClientSupport() {
    }

    static String encode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8);
    }

    static <T> T get(String url, Type responseType) throws ServiceException {
        HttpRequest request = baseRequest(url).GET().build();
        return sendAndParse(request, responseType);
    }

    static <T> T post(String url, Object body, Type responseType) throws ServiceException {
        String json = GSON.toJson(body);
        HttpRequest request = baseRequest(url)
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(json, StandardCharsets.UTF_8))
                .build();
        return sendAndParse(request, responseType);
    }

    static <T> T put(String url, Object body, Type responseType) throws ServiceException {
        HttpRequest.Builder builder = baseRequest(url);
        if (body == null) {
            builder.PUT(HttpRequest.BodyPublishers.noBody());
        } else {
            String json = GSON.toJson(body);
            builder.header("Content-Type", "application/json")
                    .PUT(HttpRequest.BodyPublishers.ofString(json, StandardCharsets.UTF_8));
        }
        return sendAndParse(builder.build(), responseType);
    }

    private static HttpRequest.Builder baseRequest(String url) {
        return HttpRequest.newBuilder()
                .uri(URI.create(url))
                .header("Accept", "application/json")
                .timeout(Duration.ofSeconds(ServiceConfig.getTimeoutSeconds()));
    }

    private static <T> T sendAndParse(HttpRequest request, Type responseType) throws ServiceException {
        HttpResponse<String> response;
        try {
            response = HTTP_CLIENT.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            throw ServiceException.unavailable(ex);
        } catch (IOException ex) {
            // Covers ConnectException (connection refused) and HttpTimeoutException (3s timeout)
            throw ServiceException.unavailable(ex);
        }

        int status = response.statusCode();
        String responseBody = response.body();

        if (status >= 200 && status < 300) {
            try {
                return GSON.fromJson(responseBody, responseType);
            } catch (JsonSyntaxException ex) {
                throw new ServiceException(502, "INVALID_RESPONSE", ServiceException.UNAVAILABLE_MESSAGE, ex);
            }
        }

        throw parseErrorResponse(status, responseBody);
    }

    private static ServiceException parseErrorResponse(int status, String body) {
        if (body != null && !body.isBlank()) {
            try {
                ApiError apiError = GSON.fromJson(body, ApiError.class);
                if (apiError != null && apiError.getError() != null
                        && apiError.getError().getMessage() != null
                        && !apiError.getError().getMessage().isBlank()) {
                    String code = apiError.getError().getCode() != null
                            ? apiError.getError().getCode()
                            : "HTTP_" + status;
                    return new ServiceException(status, code, apiError.getError().getMessage());
                }
            } catch (JsonSyntaxException ignored) {
                // Non-JSON error body falls back to friendly message below
            }
        }

        String fallback = (status >= 500)
                ? ServiceException.UNAVAILABLE_MESSAGE
                : "Request failed with status " + status;
        return new ServiceException(status, "HTTP_" + status, fallback);
    }
}

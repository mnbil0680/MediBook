package com.clinic.client;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;

public class PatientClient {

    private final HttpClient client = HttpClient.newHttpClient();

    public String getPatients() throws Exception {

        HttpRequest request = HttpRequest.newBuilder()
            .uri(URI.create("http://localhost:5000/api/patients"))
            .GET()
            .build();

        HttpResponse<String> response = client.send(
            request,
            HttpResponse.BodyHandlers.ofString()
        );

        return response.body();
    }
}
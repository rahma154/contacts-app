package com.example.contacts.exception;

import org.springframework.http.HttpStatus;

/** Erreur métier avec un code HTTP (400, 401, 404, 409...) et un message lisible. */
public class ApiException extends RuntimeException {

    private final HttpStatus status;

    public ApiException(HttpStatus status, String message) {
        super(message);
        this.status = status;
    }

    public HttpStatus getStatus() { return status; }
}

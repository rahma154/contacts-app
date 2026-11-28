package com.example.contacts.exception;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.util.Map;
import java.util.stream.Collectors;

/**
 * Transforme toutes les erreurs en JSON uniforme {"message": "..."}.
 * Flutter n'a qu'une seule clé à lire pour afficher l'erreur à l'utilisateur.
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    /** Erreurs métier lancées par nos services (doublon, introuvable, identifiants faux). */
    @ExceptionHandler(ApiException.class)
    public ResponseEntity<Map<String, String>> handleApi(ApiException e) {
        return ResponseEntity.status(e.getStatus()).body(Map.of("message", e.getMessage()));
    }

    /** Données invalides (@NotBlank, @Email...) : code 400 avec la liste des messages. */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Map<String, String>> handleValidation(MethodArgumentNotValidException e) {
        String message = e.getBindingResult().getFieldErrors().stream()
                .map(err -> err.getDefaultMessage())
                .distinct()
                .collect(Collectors.joining(" ; "));
        return ResponseEntity.badRequest().body(Map.of("message", message));
    }
}

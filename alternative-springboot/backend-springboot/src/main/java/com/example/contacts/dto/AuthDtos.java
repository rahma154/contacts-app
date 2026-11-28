package com.example.contacts.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * DTO = objets échangés en JSON avec Flutter (équivalent des schémas Pydantic du cours).
 * Ils évitent d'exposer directement les entités (surtout le hash du mot de passe).
 */
public final class AuthDtos {

    private AuthDtos() {}

    /** Corps de POST /api/auth/register. Mêmes règles que le formulaire. */
    public record RegisterRequest(
            @NotBlank(message = "Veuillez introduire votre nom")
            String nom,

            @NotBlank(message = "Veuillez introduire un email")
            @Email(message = "Veuillez introduire un email valide")
            String email,

            @NotBlank(message = "Veuillez introduire le mot de passe")
            @Size(min = 8, message = "Le mot de passe doit contenir au moins 8 caractères")
            @Pattern(regexp = ".*[A-Z].*", message = "Le mot de passe doit contenir une majuscule")
            @Pattern(regexp = ".*[0-9].*", message = "Le mot de passe doit contenir un chiffre")
            @Pattern(regexp = ".*[^A-Za-z0-9].*", message = "Le mot de passe doit contenir un caractère spécial")
            String password) {}

    /** Corps de POST /api/auth/login. */
    public record LoginRequest(
            @NotBlank(message = "Veuillez introduire un email") String email,
            @NotBlank(message = "Veuillez introduire le mot de passe") String password) {}

    /** Réponse de connexion/inscription : le jeton JWT + infos d'affichage. */
    public record AuthResponse(String token, String nom, String email) {}
}

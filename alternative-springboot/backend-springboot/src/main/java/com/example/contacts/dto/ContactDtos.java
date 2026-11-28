package com.example.contacts.dto;

import com.example.contacts.model.Contact;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/** DTO des contacts (entrée et sortie JSON). */
public final class ContactDtos {

    private ContactDtos() {}

    /** Corps de POST et PUT /api/contacts. */
    public record ContactRequest(
            @NotBlank(message = "Le nom est obligatoire") String nom,
            @NotBlank(message = "Le prénom est obligatoire") String prenom,
            @NotBlank(message = "Le téléphone est obligatoire")
            @Pattern(regexp = "^[0-9 +]{8,15}$", message = "Numéro de téléphone invalide")
            String telephone,
            // Facultatif : null ou vide accepté, sinon doit être un email valide
            @Email(message = "Email invalide") String email) {}

    /** Contact renvoyé au client (ajoute l'id attribué par la base). */
    public record ContactResponse(Long id, String nom, String prenom, String telephone, String email) {

        /** Convertit une entité en réponse JSON. */
        public static ContactResponse from(Contact c) {
            return new ContactResponse(c.getId(), c.getNom(), c.getPrenom(), c.getTelephone(), c.getEmail());
        }
    }
}

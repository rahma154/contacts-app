package com.example.contacts.controller;

import com.example.contacts.dto.ContactDtos.ContactRequest;
import com.example.contacts.dto.ContactDtos.ContactResponse;
import com.example.contacts.exception.ApiException;
import com.example.contacts.model.Contact;
import com.example.contacts.model.User;
import com.example.contacts.repository.ContactRepository;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD des contacts. Toutes les routes exigent un JWT valide.
 * @AuthenticationPrincipal injecte l'utilisateur identifié par le jeton :
 * chacun ne voit et ne modifie QUE ses propres contacts.
 */
@RestController
@RequestMapping("/api/contacts")
public class ContactController {

    private final ContactRepository contacts;

    public ContactController(ContactRepository contacts) {
        this.contacts = contacts;
    }

    /** GET /api/contacts?q=sami : liste (ou recherche) des contacts de l'utilisateur. */
    @GetMapping
    public List<ContactResponse> list(@AuthenticationPrincipal User me,
                                      @RequestParam(defaultValue = "") String q) {
        return contacts.search(me, q.trim()).stream().map(ContactResponse::from).toList();
    }

    /** POST /api/contacts : ajoute un contact. 409 si le numéro existe déjà chez cet utilisateur. */
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ContactResponse create(@AuthenticationPrincipal User me,
                                  @Valid @RequestBody ContactRequest req) {
        String tel = normalizeTel(req.telephone());
        if (contacts.existsByOwnerAndTelephone(me, tel)) {
            throw new ApiException(HttpStatus.CONFLICT, "Ce numéro de téléphone existe déjà");
        }
        Contact saved = contacts.save(new Contact(me, req.nom().trim(), req.prenom().trim(),
                tel, cleanEmail(req.email())));
        return ContactResponse.from(saved);
    }

    /** PUT /api/contacts/{id} : modifie un contact existant. 404 s'il n'existe pas ou n'est pas à lui. */
    @PutMapping("/{id}")
    public ContactResponse update(@AuthenticationPrincipal User me,
                                  @PathVariable Long id,
                                  @Valid @RequestBody ContactRequest req) {
        Contact c = findOwned(me, id);
        String tel = normalizeTel(req.telephone());
        if (contacts.existsByOwnerAndTelephoneAndIdNot(me, tel, id)) {
            throw new ApiException(HttpStatus.CONFLICT, "Ce numéro de téléphone existe déjà");
        }
        c.update(req.nom().trim(), req.prenom().trim(), tel, cleanEmail(req.email()));
        return ContactResponse.from(contacts.save(c));
    }

    /** DELETE /api/contacts/{id} : supprime un contact. Réponse 204 (succès sans contenu). */
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal User me, @PathVariable Long id) {
        contacts.delete(findOwned(me, id));
    }

    // ----------------- méthodes utilitaires -----------------

    /** Charge un contact en vérifiant qu'il appartient à l'utilisateur, sinon 404. */
    private Contact findOwned(User me, Long id) {
        return contacts.findByIdAndOwner(id, me)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Contact introuvable"));
    }

    /** Supprime les espaces du numéro pour comparer "98 123 456" et "98123456". */
    private String normalizeTel(String tel) {
        return tel.replaceAll("\\s+", "");
    }

    /** Email facultatif : une chaîne vide devient null. */
    private String cleanEmail(String email) {
        return (email == null || email.isBlank()) ? null : email.trim();
    }
}

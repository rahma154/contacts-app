package com.example.contacts.repository;

import com.example.contacts.model.Contact;
import com.example.contacts.model.User;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

/** Accès à la table contacts. Toutes les requêtes sont filtrées par propriétaire. */
public interface ContactRepository extends JpaRepository<Contact, Long> {

    /**
     * Liste (ou recherche) des contacts d'un utilisateur, triés par nom.
     * Une chaîne vide correspond à tout. Les paramètres nommés (:q) évitent l'injection SQL.
     */
    @Query("""
           select c from Contact c
           where c.owner = :owner
             and (lower(c.nom) like lower(concat('%', :q, '%'))
               or lower(c.prenom) like lower(concat('%', :q, '%'))
               or c.telephone like concat('%', :q, '%'))
           order by c.nom, c.prenom
           """)
    List<Contact> search(@Param("owner") User owner, @Param("q") String q);

    /** Retrouve un contact SEULEMENT s'il appartient à cet utilisateur. */
    Optional<Contact> findByIdAndOwner(Long id, User owner);

    /** Doublon de numéro à la création. */
    boolean existsByOwnerAndTelephone(User owner, String telephone);

    /** Doublon de numéro à la modification (on ignore le contact lui-même). */
    boolean existsByOwnerAndTelephoneAndIdNot(User owner, String telephone, Long id);
}

package com.example.contacts.repository;

import com.example.contacts.model.User;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

/** Accès à la table users : Spring génère le SQL à partir du nom des méthodes. */
public interface UserRepository extends JpaRepository<User, Long> {

    /** SELECT * FROM users WHERE email = ? */
    Optional<User> findByEmail(String email);

    /** Vrai si l'email est déjà pris (utilisé à l'inscription). */
    boolean existsByEmail(String email);
}

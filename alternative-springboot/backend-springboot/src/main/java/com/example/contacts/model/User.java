package com.example.contacts.model;

import jakarta.persistence.*;

/**
 * Entité UTILISATEUR : une ligne de la table "users".
 * Le mot de passe est stocké HACHÉ (BCrypt), jamais en clair.
 */
@Entity
@Table(name = "users") // "user" est un mot réservé en SQL, d'où "users"
public class User {

    /** Identifiant généré automatiquement par la base. */
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String nom;

    /** Email unique : sert d'identifiant de connexion. */
    @Column(nullable = false, unique = true)
    private String email;

    /** Hash BCrypt du mot de passe. */
    @Column(nullable = false)
    private String password;

    /** Constructeur vide exigé par JPA. */
    protected User() {}

    /** Constructeur utilisé à l'inscription. */
    public User(String nom, String email, String password) {
        this.nom = nom;
        this.email = email;
        this.password = password;
    }

    public Long getId() { return id; }
    public String getNom() { return nom; }
    public String getEmail() { return email; }
    public String getPassword() { return password; }
}

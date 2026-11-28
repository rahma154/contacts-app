package com.example.contacts.model;

import jakarta.persistence.*;

/**
 * Entité CONTACT : une ligne de la table "contacts".
 * Chaque contact appartient à UN utilisateur (relation plusieurs-à-un) :
 * c'est ce lien qui permet d'isoler les données de chaque compte.
 * Un même numéro ne peut pas apparaître deux fois chez le même utilisateur.
 */
@Entity
@Table(name = "contacts",
       uniqueConstraints = @UniqueConstraint(columnNames = {"owner_id", "telephone"}))
public class Contact {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String nom;

    @Column(nullable = false)
    private String prenom;

    @Column(nullable = false)
    private String telephone;

    /** Facultatif. */
    private String email;

    /** Propriétaire du contact (clé étrangère owner_id vers users.id). */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "owner_id")
    private User owner;

    /** Constructeur vide exigé par JPA. */
    protected Contact() {}

    /** Crée un contact appartenant à {@code owner}. */
    public Contact(User owner, String nom, String prenom, String telephone, String email) {
        this.owner = owner;
        update(nom, prenom, telephone, email);
    }

    /** Modifie les champs éditables (utilisé par la route PUT). */
    public void update(String nom, String prenom, String telephone, String email) {
        this.nom = nom;
        this.prenom = prenom;
        this.telephone = telephone;
        this.email = email;
    }

    public Long getId() { return id; }
    public String getNom() { return nom; }
    public String getPrenom() { return prenom; }
    public String getTelephone() { return telephone; }
    public String getEmail() { return email; }
    public User getOwner() { return owner; }
}

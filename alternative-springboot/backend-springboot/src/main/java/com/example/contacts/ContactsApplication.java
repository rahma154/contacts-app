package com.example.contacts;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/** Point d'entrée : démarre le serveur web, la base et la sécurité. */
@SpringBootApplication
public class ContactsApplication {

    /** Lance l'application Spring Boot (équivalent de uvicorn main:app en FastAPI). */
    public static void main(String[] args) {
        SpringApplication.run(ContactsApplication.class, args);
    }
}

package com.example.contacts.security;

import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.Optional;

/**
 * Crée et vérifie les jetons JWT (algorithme HS256).
 * Un JWT = identité (sub = email) + date d'expiration + signature avec le secret du serveur.
 * Toute modification du jeton par un tiers invalide la signature.
 */
@Service
public class JwtService {

    private final SecretKey key;
    private final long expirationMs;

    /** Lit le secret et la durée dans application.properties. */
    public JwtService(@Value("${jwt.secret}") String secret,
                      @Value("${jwt.expiration-ms}") long expirationMs) {
        this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.expirationMs = expirationMs;
    }

    /** Fabrique un jeton signé pour cet email. */
    public String generateToken(String email) {
        Date now = new Date();
        return Jwts.builder()
                .subject(email)
                .issuedAt(now)
                .expiration(new Date(now.getTime() + expirationMs))
                .signWith(key)
                .compact();
    }

    /**
     * Vérifie la signature et l'expiration.
     * @return l'email contenu dans le jeton, ou vide si le jeton est invalide/expiré.
     */
    public Optional<String> extractEmail(String token) {
        try {
            String subject = Jwts.parser().verifyWith(key).build()
                    .parseSignedClaims(token)
                    .getPayload()
                    .getSubject();
            return Optional.ofNullable(subject);
        } catch (Exception e) { // signature fausse, jeton expiré, format incorrect...
            return Optional.empty();
        }
    }
}

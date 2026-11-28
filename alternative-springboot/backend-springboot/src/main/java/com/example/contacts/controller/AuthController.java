package com.example.contacts.controller;

import com.example.contacts.dto.AuthDtos.AuthResponse;
import com.example.contacts.dto.AuthDtos.LoginRequest;
import com.example.contacts.dto.AuthDtos.RegisterRequest;
import com.example.contacts.exception.ApiException;
import com.example.contacts.model.User;
import com.example.contacts.repository.UserRepository;
import com.example.contacts.security.JwtService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

/** Routes publiques : création de compte et connexion. */
@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final UserRepository users;
    private final PasswordEncoder encoder;
    private final JwtService jwt;

    public AuthController(UserRepository users, PasswordEncoder encoder, JwtService jwt) {
        this.users = users;
        this.encoder = encoder;
        this.jwt = jwt;
    }

    /**
     * POST /api/auth/register : crée un compte puis renvoie directement un jeton
     * (l'utilisateur est connecté dès l'inscription).
     * @Valid déclenche les contrôles de RegisterRequest ; erreur -> 400.
     */
    @PostMapping("/register")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse register(@Valid @RequestBody RegisterRequest req) {
        String email = req.email().trim().toLowerCase();
        if (users.existsByEmail(email)) {
            throw new ApiException(HttpStatus.CONFLICT, "Cet email est déjà utilisé");
        }
        // on enregistre le HASH, jamais le mot de passe en clair
        User user = users.save(new User(req.nom().trim(), email, encoder.encode(req.password())));
        return new AuthResponse(jwt.generateToken(user.getEmail()), user.getNom(), user.getEmail());
    }

    /**
     * POST /api/auth/login : vérifie email + mot de passe puis renvoie un jeton JWT.
     * Le message d'erreur est volontairement identique si l'email OU le mot de passe est faux,
     * pour ne pas révéler quels emails existent.
     */
    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest req) {
        User user = users.findByEmail(req.email().trim().toLowerCase())
                .filter(u -> encoder.matches(req.password(), u.getPassword()))
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "Email ou mot de passe incorrect"));
        return new AuthResponse(jwt.generateToken(user.getEmail()), user.getNom(), user.getEmail());
    }
}

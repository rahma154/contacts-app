package com.example.contacts.security;

import com.example.contacts.repository.UserRepository;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

/**
 * Filtre exécuté AVANT chaque requête : lit l'en-tête "Authorization: Bearer <jeton>".
 * Si le jeton est valide, l'utilisateur est « connecté » pour cette requête uniquement
 * (pas de session côté serveur : l'API est « stateless »).
 * Sinon on ne fait rien et Spring Security répondra 401 sur les routes protégées.
 */
@Component
public class JwtAuthFilter extends OncePerRequestFilter {

    private final JwtService jwtService;
    private final UserRepository userRepository;

    public JwtAuthFilter(JwtService jwtService, UserRepository userRepository) {
        this.jwtService = jwtService;
        this.userRepository = userRepository;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain chain) throws ServletException, IOException {
        String header = request.getHeader("Authorization");

        if (header != null && header.startsWith("Bearer ")) {
            String token = header.substring(7);
            // jeton valide -> on charge l'utilisateur -> on l'enregistre comme "principal" de la requête
            jwtService.extractEmail(token)
                    .flatMap(userRepository::findByEmail)
                    .ifPresent(user -> {
                        var auth = new UsernamePasswordAuthenticationToken(user, null, List.of());
                        SecurityContextHolder.getContext().setAuthentication(auth);
                    });
        }
        chain.doFilter(request, response); // on passe au maillon suivant
    }
}

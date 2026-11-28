"""Schémas Pydantic : valident les données reçues et décrivent les réponses JSON
(équivalent de PersonCreate / PersonResponse du cours)."""
import re
from typing import Optional

from pydantic import BaseModel, ConfigDict, field_validator

EMAIL_RE = re.compile(r"^\S+@\S+\.\S+$")      # même règle que le formulaire
PHONE_RE = re.compile(r"^[0-9 +]{8,15}$")


def _email_valide(v: str) -> str:
    """Nettoie et vérifie un email (renvoie en minuscules)."""
    v = v.strip()
    if not v:
        raise ValueError("Veuillez introduire un email")
    if not EMAIL_RE.match(v):
        raise ValueError("Veuillez introduire un email valide")
    return v.lower()


class RegisterRequest(BaseModel):
    """Corps de POST /api/auth/register."""
    nom: str
    email: str
    password: str

    @field_validator("nom")
    @classmethod
    def nom_obligatoire(cls, v: str) -> str:
        if not v.strip():
            raise ValueError("Veuillez introduire votre nom")
        return v.strip()

    @field_validator("email")
    @classmethod
    def email_ok(cls, v: str) -> str:
        return _email_valide(v)

    @field_validator("password")
    @classmethod
    def password_fort(cls, v: str) -> str:
        """Mêmes règles que votre code React."""
        if len(v) < 8:
            raise ValueError("Le mot de passe doit contenir au moins 8 caractères")
        if not re.search(r"[A-Z]", v):
            raise ValueError("Le mot de passe doit contenir une majuscule")
        if not re.search(r"[0-9]", v):
            raise ValueError("Le mot de passe doit contenir un chiffre")
        if not re.search(r"[^A-Za-z0-9]", v):
            raise ValueError("Le mot de passe doit contenir un caractère spécial")
        return v


class LoginRequest(BaseModel):
    """Corps de POST /api/auth/login (on ne revérifie pas la force du mot de passe)."""
    email: str
    password: str

    @field_validator("email")
    @classmethod
    def email_ok(cls, v: str) -> str:
        return v.strip().lower()


class AuthResponse(BaseModel):
    """Réponse de connexion/inscription : le jeton JWT + infos d'affichage."""
    token: str
    nom: str
    email: str


class ContactRequest(BaseModel):
    """Corps de POST et PUT /api/contacts."""
    nom: str
    prenom: str
    telephone: str
    email: Optional[str] = None

    @field_validator("nom")
    @classmethod
    def nom_ok(cls, v: str) -> str:
        if not v.strip():
            raise ValueError("Le nom est obligatoire")
        return v.strip()

    @field_validator("prenom")
    @classmethod
    def prenom_ok(cls, v: str) -> str:
        if not v.strip():
            raise ValueError("Le prénom est obligatoire")
        return v.strip()

    @field_validator("telephone")
    @classmethod
    def tel_ok(cls, v: str) -> str:
        """Vérifie le format puis supprime les espaces (98 123 456 -> 98123456)."""
        if not PHONE_RE.match(v.strip()):
            raise ValueError("Numéro de téléphone invalide")
        return re.sub(r"\s+", "", v)

    @field_validator("email")
    @classmethod
    def email_facultatif(cls, v: Optional[str]) -> Optional[str]:
        """Vide -> None ; sinon doit être valide."""
        if v is None or not v.strip():
            return None
        if not EMAIL_RE.match(v.strip()):
            raise ValueError("Email invalide")
        return v.strip()


class ContactResponse(BaseModel):
    """Contact renvoyé au client (ajoute l'id attribué par la base)."""
    id: int
    nom: str
    prenom: str
    telephone: str
    email: Optional[str] = None

    # from_attributes : convertit directement un objet SQLAlchemy en JSON
    model_config = ConfigDict(from_attributes=True)

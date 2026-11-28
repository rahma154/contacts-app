"""Sécurité : hachage bcrypt des mots de passe et jetons JWT (étape 17 du cours)."""
import os
from datetime import datetime, timedelta, timezone

import bcrypt
import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from database import get_db
from models import User

# Le secret vient d'une variable d'environnement : il ne doit JAMAIS être publié sur Git.
# La valeur par défaut ne sert qu'au développement.
SECRET = os.environ.get("JWT_SECRET", "changez-moi-par-un-secret-long-d-au-moins-32-caracteres")
ALGORITHM = "HS256"
DUREE_HEURES = 24

# auto_error=False : si le jeton manque, c'est NOUS qui répondons 401 avec notre message.
bearer = HTTPBearer(auto_error=False)


def _octets(mot_de_passe: str) -> bytes:
    """bcrypt ne lit que les 72 premiers octets : on les tronque explicitement."""
    return mot_de_passe.encode("utf-8")[:72]


def hash_password(mot_de_passe: str) -> str:
    """Hache le mot de passe (lent et salé, donc résistant aux attaques)."""
    return bcrypt.hashpw(_octets(mot_de_passe), bcrypt.gensalt()).decode("utf-8")


def verify_password(mot_de_passe: str, hash_stocke: str) -> bool:
    """Compare un mot de passe saisi avec le hash enregistré."""
    return bcrypt.checkpw(_octets(mot_de_passe), hash_stocke.encode("utf-8"))


def create_token(email: str) -> str:
    """Fabrique un JWT signé : sub = email, exp = date d'expiration."""
    exp = datetime.now(timezone.utc) + timedelta(hours=DUREE_HEURES)
    return jwt.encode({"sub": email, "exp": exp}, SECRET, algorithm=ALGORITHM)


def get_current_user(
    cred: HTTPAuthorizationCredentials = Depends(bearer),
    db: Session = Depends(get_db),
) -> User:
    """Dépendance qui PROTÈGE une route : lit l'en-tête 'Authorization: Bearer <jeton>',
    vérifie signature et expiration, puis renvoie l'utilisateur correspondant.
    Jeton absent, expiré ou falsifié -> 401."""
    if cred is None:
        raise HTTPException(status_code=401, detail="Jeton manquant")
    try:
        data = jwt.decode(cred.credentials, SECRET, algorithms=[ALGORITHM])
    except jwt.PyJWTError:
        raise HTTPException(status_code=401, detail="Jeton invalide")

    user = db.query(User).filter(User.email == data.get("sub")).first()
    if user is None:
        raise HTTPException(status_code=401, detail="Utilisateur introuvable")
    return user

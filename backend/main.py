"""API REST de gestion de contacts : FastAPI + SQLAlchemy + SQLite + JWT.
Lancer :  uvicorn main:app --host 0.0.0.0 --port 8000 --reload
Documentation interactive (Swagger) : http://localhost:8000/docs
"""
from typing import List

from fastapi import Depends, FastAPI, HTTPException, Request, Response
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy import or_
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
from starlette.exceptions import HTTPException as StarletteHTTPException

from auth import create_token, get_current_user, hash_password, verify_password
from database import Base, engine, get_db
from models import Contact, User
from schemas import (AuthResponse, ContactRequest, ContactResponse,
                     LoginRequest, RegisterRequest)

# Crée les tables au démarrage si elles n'existent pas encore.
Base.metadata.create_all(bind=engine)

app = FastAPI(title="Contact API")

# CORS : autorise Flutter Web (autre port) à appeler l'API. Inutile sur mobile.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ----------------------- Gestion uniforme des erreurs -----------------------
# Toutes les erreurs sortent sous la forme {"message": "..."} : Flutter n'a qu'une clé à lire.

@app.exception_handler(StarletteHTTPException)
async def http_error_handler(request: Request, exc: StarletteHTTPException):
    """Erreurs levées avec HTTPException (401, 404, 409...)."""
    return JSONResponse(status_code=exc.status_code, content={"message": str(exc.detail)})


@app.exception_handler(RequestValidationError)
async def validation_error_handler(request: Request, exc: RequestValidationError):
    """Données invalides (échec des validators Pydantic) : code 400 avec les messages lisibles."""
    messages = []
    for err in exc.errors():
        msg = err.get("msg", "Donnée invalide")
        if err.get("type") == "missing":
            msg = f"Champ obligatoire : {err['loc'][-1]}"
        else:
            msg = msg.removeprefix("Value error, ")  # préfixe ajouté par Pydantic
        if msg not in messages:
            messages.append(msg)
    return JSONResponse(status_code=400, content={"message": " ; ".join(messages)})


# ----------------------------- Authentification -----------------------------

@app.post("/api/auth/register", response_model=AuthResponse, status_code=201)
def register(req: RegisterRequest, db: Session = Depends(get_db)):
    """Crée un compte puis renvoie directement un jeton (connexion automatique)."""
    if db.query(User).filter(User.email == req.email).first():
        raise HTTPException(status_code=409, detail="Cet email est déjà utilisé")
    user = User(nom=req.nom, email=req.email, password_hash=hash_password(req.password))
    db.add(user)
    db.commit()
    db.refresh(user)
    return AuthResponse(token=create_token(user.email), nom=user.nom, email=user.email)


@app.post("/api/auth/login", response_model=AuthResponse)
def login(req: LoginRequest, db: Session = Depends(get_db)):
    """Vérifie email + mot de passe puis renvoie un jeton JWT.
    Message identique si l'email OU le mot de passe est faux (ne révèle pas quels emails existent)."""
    user = db.query(User).filter(User.email == req.email).first()
    if user is None or not verify_password(req.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Email ou mot de passe incorrect")
    return AuthResponse(token=create_token(user.email), nom=user.nom, email=user.email)


# -------------------------------- Contacts ---------------------------------
# Toutes les routes ci-dessous dépendent de get_current_user : sans jeton valide -> 401.
# Chaque requête filtre sur owner_id : un utilisateur ne voit que SES contacts.

def _contact_du_user(db: Session, user: User, contact_id: int) -> Contact:
    """Charge un contact en vérifiant qu'il appartient à l'utilisateur, sinon 404."""
    contact = db.query(Contact).filter(
        Contact.id == contact_id, Contact.owner_id == user.id).first()
    if contact is None:
        raise HTTPException(status_code=404, detail="Contact introuvable")
    return contact


def _numero_existe(db: Session, user: User, telephone: str, sauf_id: int | None = None) -> bool:
    """Vrai si ce numéro existe déjà chez l'utilisateur (en ignorant le contact [sauf_id])."""
    q = db.query(Contact).filter(Contact.owner_id == user.id, Contact.telephone == telephone)
    if sauf_id is not None:
        q = q.filter(Contact.id != sauf_id)
    return q.first() is not None


@app.get("/api/contacts", response_model=List[ContactResponse])
def list_contacts(q: str = "", user: User = Depends(get_current_user),
                  db: Session = Depends(get_db)):
    """GET : liste (ou recherche ?q=) des contacts de l'utilisateur, triés par nom.
    Le texte de recherche est passé en paramètre SQL (pas d'injection possible)."""
    query = db.query(Contact).filter(Contact.owner_id == user.id)
    q = q.strip()
    if q:
        motif = f"%{q}%"
        query = query.filter(or_(Contact.nom.ilike(motif),
                                 Contact.prenom.ilike(motif),
                                 Contact.telephone.like(motif)))
    return query.order_by(Contact.nom, Contact.prenom).all()


@app.post("/api/contacts", response_model=ContactResponse, status_code=201)
def create_contact(req: ContactRequest, user: User = Depends(get_current_user),
                   db: Session = Depends(get_db)):
    """POST : ajoute un contact. 409 si le numéro existe déjà chez cet utilisateur."""
    if _numero_existe(db, user, req.telephone):
        raise HTTPException(status_code=409, detail="Ce numéro de téléphone existe déjà")
    contact = Contact(owner_id=user.id, **req.model_dump())
    db.add(contact)
    try:
        db.commit()
    except IntegrityError:  # deux requêtes simultanées avec le même numéro
        db.rollback()
        raise HTTPException(status_code=409, detail="Ce numéro de téléphone existe déjà")
    db.refresh(contact)
    return contact


@app.put("/api/contacts/{contact_id}", response_model=ContactResponse)
def update_contact(contact_id: int, req: ContactRequest,
                   user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """PUT : modifie un contact. 404 s'il n'existe pas ou n'est pas à cet utilisateur."""
    contact = _contact_du_user(db, user, contact_id)
    if _numero_existe(db, user, req.telephone, sauf_id=contact_id):
        raise HTTPException(status_code=409, detail="Ce numéro de téléphone existe déjà")
    for champ, valeur in req.model_dump().items():
        setattr(contact, champ, valeur)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=409, detail="Ce numéro de téléphone existe déjà")
    db.refresh(contact)
    return contact


@app.delete("/api/contacts/{contact_id}", status_code=204)
def delete_contact(contact_id: int, user: User = Depends(get_current_user),
                   db: Session = Depends(get_db)):
    """DELETE : supprime un contact. Réponse 204 (succès, sans contenu)."""
    contact = _contact_du_user(db, user, contact_id)
    db.delete(contact)
    db.commit()
    return Response(status_code=204)


if __name__ == "__main__":
    # Permet aussi de lancer avec : python main.py
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)

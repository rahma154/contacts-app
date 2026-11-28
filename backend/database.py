"""Connexion à la base SQLite (étape 12-13 du cours)."""
from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

# Fichier contacts.db créé automatiquement à côté de main.py.
# Pour MySQL/PostgreSQL : changer seulement cette URL (voir README).
DATABASE_URL = "sqlite:///./contacts.db"

# check_same_thread=False : FastAPI traite les requêtes dans plusieurs threads,
# SQLite l'interdit par défaut.
engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False})

# Une "session" = une conversation avec la base pour une requête.
SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False)

# Classe mère de toutes les tables (modèles SQLAlchemy).
Base = declarative_base()


def get_db():
    """Dépendance FastAPI : ouvre une session pour la requête puis la ferme toujours,
    même en cas d'erreur (bloc finally)."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

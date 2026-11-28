"""Tables de la base (modèles SQLAlchemy). Une classe = une table."""
from sqlalchemy import Column, ForeignKey, Integer, String, UniqueConstraint
from sqlalchemy.orm import relationship

from database import Base


class User(Base):
    """Table users : un compte. Le mot de passe est stocké HACHÉ (bcrypt), jamais en clair."""
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    nom = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)  # identifiant de connexion
    password_hash = Column(String, nullable=False)

    # Un utilisateur a plusieurs contacts ; si on supprime l'utilisateur, ses contacts partent aussi.
    contacts = relationship("Contact", back_populates="owner", cascade="all, delete-orphan")


class Contact(Base):
    """Table contacts : chaque contact appartient à UN utilisateur (clé étrangère owner_id).
    Le même numéro ne peut pas apparaître deux fois chez le même utilisateur."""
    __tablename__ = "contacts"
    __table_args__ = (UniqueConstraint("owner_id", "telephone", name="uq_owner_telephone"),)

    id = Column(Integer, primary_key=True, index=True)
    nom = Column(String, nullable=False)
    prenom = Column(String, nullable=False)
    telephone = Column(String, nullable=False)
    email = Column(String, nullable=True)  # facultatif
    owner_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)

    owner = relationship("User", back_populates="contacts")

// Lecture du code « PP:EXnn » dans la mémoire d'une pastille NTAG215 (pure).
#pragma once
#include <stddef.h>
#include <stdint.h>

namespace robot {

// mem : mémoire utilisateur à partir de la page 4 (TLV NDEF).
// Copie le premier texte NDEF (enregistrement « T ») dans texte et le renvoie
// (longueur, 0 si aucun).
size_t lireTexteNdef(const uint8_t* mem, size_t len, char* texte, size_t texteLen);

// Numéro d'exercice d'un texte « PP:EXnn » (1 à 3 chiffres), -1 sinon.
int numeroDepuisCode(const char* texte);

// Les deux à la suite ; si aucun NDEF valide, cherche « PP:EX » brut dans la mémoire.
int lireCodeExercice(const uint8_t* mem, size_t len);

}  // namespace robot

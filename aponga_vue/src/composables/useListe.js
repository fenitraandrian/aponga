import { ref, computed } from 'vue'

// Tri et filtres combinés (ET) sur une liste déjà chargée.
export function useListe(lignesSource, { filtresDefaut = {} } = {}) {
  const tri = ref({ cle: null, sens: 'asc' })
  const filtres = ref({ ...filtresDefaut })

  function trier(cle) {
    if (tri.value.cle === cle) {
      tri.value.sens = tri.value.sens === 'asc' ? 'desc' : 'asc'
    } else {
      tri.value = { cle, sens: 'asc' }
    }
  }

  function reinitialiser() {
    tri.value = { cle: null, sens: 'asc' }
    filtres.value = { ...filtresDefaut }
  }

  const resultat = computed(() => {
    let lignes = [...(lignesSource.value ?? [])]

    // Filtres : chaque filtre non vide doit être respecté
    for (const [cle, valeur] of Object.entries(filtres.value)) {
      if (valeur === '' || valeur === null || valeur === undefined) continue
      const recherche = String(valeur).toLowerCase()
      lignes = lignes.filter((l) => String(l[cle] ?? '').toLowerCase().includes(recherche))
    }

    // Tri : les valeurs vides sont placées en bas
    if (tri.value.cle) {
      const { cle, sens } = tri.value
      const k = sens === 'asc' ? 1 : -1
      lignes.sort((a, b) => {
        const x = a[cle]
        const y = b[cle]
        if (x == null) return 1
        if (y == null) return -1
        if (typeof x === 'number' && typeof y === 'number') return (x - y) * k
        if (x instanceof Date && y instanceof Date) return (x - y) * k
        return String(x).localeCompare(String(y), 'fr', { numeric: true, sensitivity: 'base' }) * k
      })
    }

    return lignes
  })

  return { resultat, tri, trier, filtres, reinitialiser }
}
